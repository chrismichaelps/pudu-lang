{-| @Program.Eval.Install — puts a module's declarations into the environment -}
module Pudu.Eval.Install
  ( Evaluate
  , loadDeclarations
  , loadModuleDeclarations
  , loadModuleDeclarationsWith
  , loadNamedModuleDeclarationsWith
  , installBuiltinConstructors
  , lastSegmentOf
  , targetNameOf
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe)
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.IntMap.Strict as IntMap
import Pudu.Eval.Capture (callsItself, reachableNames)
import Pudu.Eval.ConstantOrder (initializationOrder)
import Pudu.Eval.ImplementationHead (HeadSelection (..), ImplementationHead (..))
import Pudu.FloatKernel (floatKernelName, floatKernels)
import Pudu.LaneKernel (laneKernelName, laneKernels)
import Pudu.Foreign.Callback
  ( CallbackGroupMember (..), CallbackGroups, CallbackPair (..), CallbackParameter (..), CallbackPlacement (..)
  , CallbackSignature (..), callbackPairs, checkCallbackDeclarations, checkCallbackGroups )
import Pudu.Eval.Foreign.Binding (DelegateBinding (..), ForeignCallbackSlot (..))
import Pudu.Foreign.Crossing
  ( Crossing (HandleCrossing, NothingCrossing, RecordCrossing), ObjectiveCMethod (..), RecordLayouts, ReturnedRun (..)
  , crossingFor, foreignBounds, loanFor, objectiveCMethod, optionalHandleFor, parameterCrossingFor
  , recordLayouts, resolveReturnedRun, runLoanFor )
import Pudu.Eval.Builtin
  ( effectBuiltins
  )
import Pudu.Eval.Env
  ( Evaluator (..)
  , bind
  , recordCarriedSum
  , recordVariantOwner
  , recordFieldOrder
  , bindMethod
  , currentMethods
  , markModuleScope
  )
import Pudu.Eval.Operator (declaredOwner)
import Pudu.Eval.TypeWitness (withTarget)
import Pudu.Eval.Value
  ( Builtin (..)
  , builtinName
  , Closure (..)
  , CallbackValue (..)
  , ForeignBinding (..)
  , ForeignRelease (..)
  , ForeignSlot (..)
  , Value (..)
  )
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), scalarKindNamed, sumShape)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText)
import Pudu.Frontend.Syntax.Tree
  ( Declaration (..)
  , Expression (..)
  , Foreign (..)
  , foreignCallbackNames
  , ForeignDelegate (..)
  , ForeignDelegateMethod (..)
  , ForeignFunction (..)
  , ForeignParameter (..)
  , Function (..)
  , Impl (..)
  , Parameter (..)
  , Trait (..)
  , TypeDeclarationValue (..)
  , TypeParam (..)
  , TypeSyntax (..)
  , TypeDefinition (..)
  , FieldDeclaration (..)
  , Variant (..)
  , VariantPayload (..)
  )

{-| @Eval.Install.Evaluate — evaluating an expression.

    A module constant's value is an expression, and evaluating one needs the
    environment this module installs. One direction has to be an argument
    rather than an import, and this is that direction. -}
type Evaluate = Located Expression -> Evaluator Value

{-| Functions and variant constructors are installed before any constant runs,
    so mutual recursion and forward references work exactly as resolution
    promised they would. -}
loadDeclarations :: Evaluate -> [Located Declaration] -> Evaluator ()
loadDeclarations evaluateWith declarations = do
  installBuiltinConstructors
  loadModuleDeclarations evaluateWith declarations

loadModuleDeclarations :: Evaluate -> [Located Declaration] -> Evaluator ()
loadModuleDeclarations evaluateWith = loadModuleDeclarationsWith evaluateWith Map.empty

{-| Load a module's declarations, binding each constant folding already
    computed rather than evaluating its initializer again. A constant without a
    folded value is evaluated after those it depends on. -}
loadModuleDeclarationsWith :: Evaluate -> Map Text Value -> [Located Declaration] -> Evaluator ()
loadModuleDeclarationsWith = loadNamedModuleDeclarationsWith ""

{-| The defining module qualifies record identity after foreign admission. -}
loadNamedModuleDeclarationsWith :: Text -> Evaluate -> Map Text Value -> [Located Declaration] -> Evaluator ()
loadNamedModuleDeclarationsWith namespace evaluateWith folded declarations = do
  let traits = traitTable declarations
      layouts = recordLayouts declarations
      declared = Set.fromList [locatedValue (typeName value) | Located _ (TypeDeclaration value) <- declarations]
  mapM_ (installDeclaration namespace traits layouts declared) declarations
  mapM_ publishDefault
    [ (traitText, member)
    | (traitText, members) <- Map.toList traits
    , member@(Located _ method) <- members
    , functionBody method /= Nothing
    ]
  mapM_ publishTraitMember
    [ (traitText, locatedValue (functionName method))
    | (traitText, members) <- Map.toList traits
    , Located _ method <- members
    , Located _ first : _ <- [functionParameters method]
    , locatedValue (parameterName first) == "self"
    ]
  markModuleScope
  Map.foldrWithKey (\name known rest -> bind name known >> rest) (pure ()) (Map.restrictKeys folded constants)
  mapM_ initialize (initializationOrder (Map.keysSet folded) declarations)
 where
  constants = Set.fromList [locatedValue name | Located _ (BindingDeclaration _ _ name _ _ _) <- declarations]
  initialize (name, value) = evaluateWith value >>= bind name

{-| A trait's default, kept where an implementation in a module that imports the
    trait can inherit it. Bound while its own module loads, so it is scoped to
    that module like every method the module adds, and its body resolves names
    in the trait's module rather than the importer's. -}
publishDefault :: (Text, Located Function) -> Evaluator ()
publishDefault (traitText, member@(Located _ method)) =
  bindMethod (defaultKey traitText (locatedValue (functionName method))) (FunctionValue (declaredClosure member))

{-| `Named.label`: a member taking `self`, selecting the implementation for its
    first argument's type when called, as `Named.label(bot)` does. -}
publishTraitMember :: (Text, Text) -> Evaluator ()
publishTraitMember (traitText, member) = bindMethod (traitText <> "." <> member) (TraitMethodValue traitText member Nothing)

{-| `#` cannot begin a written name, so a published default never meets a
    method key. -}
defaultKey :: Text -> Text -> Text
defaultKey traitText member = "#" <> traitText <> "." <> member

declaredClosure :: Located Function -> Closure
declaredClosure (Located _ method) =
  Closure (locatedValue (functionName method)) method Nothing Nothing Nothing [] Nothing (callsItself method)

{-| Trait members by trait name, so an implementation inherits the defaults it
    does not override. -}
traitTable :: [Located Declaration] -> Map Text [Located Function]
traitTable declarations =
  Map.fromList
    [ (locatedValue (traitName value), traitMembers value)
    | Located _ (TraitDeclaration value) <- declarations
    ]

{-| The wired-in sums' constructors and the prelude's builtin functions exist
    without a declaration. A module that declares its own is installed
    afterwards and therefore wins. -}
installBuiltinConstructors :: Evaluator ()
installBuiltinConstructors = do
  mapM_ (\name -> bind name (VariantValue name []))
    ["Some", "None", "Ok", "Err"]
  {-| The wired-in sums own their variants the way a declared sum does. Without
      this an implementation written for `Option` is looked for under `Some`,
      and the reader is told a type they never wrote has no such member. -}
  mapM_ (uncurry recordVariantOwner)
    [("Some", "Option"), ("None", "Option"), ("Ok", "Result"), ("Err", "Result")]
  bind "panic" (BuiltinValue PanicBuiltin)
  bind "charFromCode" (BuiltinValue CharFromCodeBuiltin)
  bind "mapOf" (BuiltinValue MapOfBuiltin)
  bind "setOf" (BuiltinValue SetOfBuiltin)
  bind "bytesOf" (BuiltinValue BytesOfBuiltin)
  bind "bucketsOf" (BuiltinValue BucketsOfBuiltin)
  bind "sha256Of" (BuiltinValue Sha256Builtin)
  bind "sha512Of" (BuiltinValue Sha512Builtin)
  bind "sha3_256Of" (BuiltinValue Sha3_256Builtin)
  bind "sha3_512Of" (BuiltinValue Sha3_512Builtin)
  bind "blake2b256Of" (BuiltinValue Blake2b256Builtin)
  bind "blake2b512Of" (BuiltinValue Blake2b512Builtin)
  bind "checksumOf" (BuiltinValue ChecksumBuiltin)
  bind "hmacSha512Of" (BuiltinValue HmacSha512Builtin)
  bind "constantTimeEqual" (BuiltinValue ConstantTimeEqualBuiltin)
  bind "verifyRsaSha256" (BuiltinValue VerifyRsaBuiltin)
  bind "verifyEcdsaSha256" (BuiltinValue VerifyEcdsaBuiltin)
  bind "x25519PublicKeyRaw" (BuiltinValue X25519PublicBuiltin)
  bind "x25519SharedSecretRaw" (BuiltinValue X25519SharedBuiltin)
  bind "ed25519PublicKeyRaw" (BuiltinValue Ed25519PublicBuiltin)
  bind "ed25519SignRaw" (BuiltinValue Ed25519SignBuiltin)
  bind "ed25519VerifyRaw" (BuiltinValue Ed25519VerifyBuiltin)
  bind "sealBytes" (BuiltinValue SealBuiltin)
  bind "openSealedBytes" (BuiltinValue OpenSealedBuiltin)
  bind "hmacSha256Of" (BuiltinValue HmacBuiltin)
  bind "deriveKey" (BuiltinValue DeriveKeyBuiltin)
  bind "audioToneBytes" (BuiltinValue AudioToneBytesBuiltin)
  bind "audioRampBytes" (BuiltinValue AudioRampBytesBuiltin)
  bind "multiMapAdd" (BuiltinValue MultiMapAddBuiltin)
  bind "multiMapContains" (BuiltinValue MultiMapContainsBuiltin)
  bind "wordMapUnion" (BuiltinValue WordMapUnionBuiltin)
  bind "wordMapIntersection" (BuiltinValue WordMapIntersectionBuiltin)
  bind "wordMapDifference" (BuiltinValue WordMapDifferenceBuiltin)
  bind "wordMapSymmetricDifference" (BuiltinValue WordMapSymmetricDifferenceBuiltin)
  bind "wordMapIsSubsetOf" (BuiltinValue WordMapIsSubsetOfBuiltin)
  bind "wordMapIsDisjointFrom" (BuiltinValue WordMapIsDisjointFromBuiltin)
  bind "wordMapPopCount" (BuiltinValue WordMapPopCountBuiltin)
  bind "wordMapMembers" (BuiltinValue WordMapMembersBuiltin)
  bind "bufferAlloc" (BuiltinValue BufferAllocBuiltin)
  bind "bufferReadU64" (BuiltinValue BufferReadU64Builtin)
  bind "bufferWriteU64" (BuiltinValue BufferWriteU64Builtin)
  bind "bufferScanU64" (BuiltinValue BufferScanU64Builtin)
  bind "bufferCopy" (BuiltinValue BufferCopyBuiltin)
  bind "bytesXor" (BuiltinValue BytesXorBuiltin)
  bind "bytesJoin" (BuiltinValue BytesJoinBuiltin)
  bind "bufferSize" (BuiltinValue BufferSizeBuiltin)
  bind "textByteAt" (BuiltinValue TextByteAtBuiltin)
  bind "textByteSize" (BuiltinValue TextByteSizeBuiltin)
  bind "textByteSlice" (BuiltinValue TextByteSliceBuiltin)
  bind "textByteFind" (BuiltinValue TextByteFindBuiltin)
  bind "textByteFindLast" (BuiltinValue TextByteFindLastBuiltin)
  bind "textScalarAt" (BuiltinValue TextScalarAtBuiltin)
  bind "#index" (BuiltinValue IndexOperatorBuiltin)
  bind "#setIndex" (BuiltinValue SetIndexOperatorBuiltin)
  bind "swissTableEmpty" (BuiltinValue SwissTableEmptyBuiltin)
  bind "swissTableLookup" (BuiltinValue SwissTableLookupBuiltin)
  bind "swissTableInsert" (BuiltinValue SwissTableInsertBuiltin)
  bind "swissTableDelete" (BuiltinValue SwissTableDeleteBuiltin)
  bind "swissTableEntries" (BuiltinValue SwissTableEntriesBuiltin)
  bind "swissTableSize" (BuiltinValue SwissTableSizeBuiltin)
  bind "csvRecords" (BuiltinValue CsvRecordsBuiltin)
  bind "jsonDecode" (BuiltinValue JsonDecodeBuiltin)
  bind "jsonEncode" (BuiltinValue JsonEncodeBuiltin)
  bind "htmlRender" (BuiltinValue HtmlRenderBuiltin)
  bind "httpHeaderPairs" (BuiltinValue HttpHeadersBuiltin)
  bind "urlEncodeComponent" (BuiltinValue UrlEncodeBuiltin)
  bind "regexIsMatch" (BuiltinValue RegexIsMatchBuiltin)
  bind "regexFindSlots" (BuiltinValue RegexFindSlotsBuiltin)
  bind "regexFindAllSlots" (BuiltinValue RegexFindAllSlotsBuiltin)
  bind "binaryEncode" (BuiltinValue BinaryEncodeBuiltin)
  bind "binaryDecode" (BuiltinValue BinaryDecodeBuiltin)
  bind "xmlDecode" (BuiltinValue XmlDecodeBuiltin)
  bind "bufferReadI64" (BuiltinValue BufferReadI64Builtin)
  bind "bufferWriteI64" (BuiltinValue BufferWriteI64Builtin)
  bind "bufferReadF64" (BuiltinValue BufferReadF64Builtin)
  bind "bufferWriteF64" (BuiltinValue BufferWriteF64Builtin)
  bind "bufferReadU32" (BuiltinValue BufferReadU32Builtin)
  bind "bufferWriteU32" (BuiltinValue BufferWriteU32Builtin)
  bind "bufferFill" (BuiltinValue BufferFillBuiltin)
  bind "bufferCompare" (BuiltinValue BufferCompareBuiltin)
  bind "columnSumU64" (BuiltinValue ColumnSumU64Builtin)
  bind "columnMinU64" (BuiltinValue ColumnMinU64Builtin)
  bind "columnMaxU64" (BuiltinValue ColumnMaxU64Builtin)
  bind "columnFilterGtU64" (BuiltinValue ColumnFilterGtU64Builtin)
  bind "columnProjectU64" (BuiltinValue ColumnProjectU64Builtin)
  bind "columnSumF64" (BuiltinValue ColumnSumF64Builtin)
  bind "columnMinF64" (BuiltinValue ColumnMinF64Builtin)
  bind "columnMaxF64" (BuiltinValue ColumnMaxF64Builtin)
  bind "columnFilterGtF64" (BuiltinValue ColumnFilterGtF64Builtin)
  bind "columnFilterLtF64" (BuiltinValue ColumnFilterLtF64Builtin)
  bind "columnProjectF64" (BuiltinValue ColumnProjectF64Builtin)
  bind "columnAddF64" (BuiltinValue ColumnAddF64Builtin)
  bind "columnBitmapAnd" (BuiltinValue ColumnBitmapAndBuiltin)
  bind "columnBitmapOr" (BuiltinValue ColumnBitmapOrBuiltin)
  bind "columnBitmapNot" (BuiltinValue ColumnBitmapNotBuiltin)
  bind "columnBitmapCount" (BuiltinValue ColumnBitmapCountBuiltin)
  bind "columnSortIndicesU64" (BuiltinValue ColumnSortIndicesU64Builtin)
  bind "columnSortIndicesF64" (BuiltinValue ColumnSortIndicesF64Builtin)
  bind "columnBinarySearchU64" (BuiltinValue ColumnBinarySearchU64Builtin)
  bind "columnBinarySearchF64" (BuiltinValue ColumnBinarySearchF64Builtin)
  bind "columnGatherU64" (BuiltinValue ColumnGatherU64Builtin)
  bind "columnGatherF64" (BuiltinValue ColumnGatherF64Builtin)
  bind "hashOf" (BuiltinValue HashOfBuiltin)

  bind "mixHash" (BuiltinValue MixHashBuiltin)
  bind "show" (BuiltinValue ShowBuiltin)
  bind "display" (BuiltinValue DisplayBuiltin)
  bind "convertInteger" (BuiltinValue ConvertIntegerBuiltin)
  bind "decimalOf" (BuiltinValue DecimalOfBuiltin)
  bind "decimalFromInt" (BuiltinValue DecimalFromIntBuiltin)
  bind "decimalScale" (BuiltinValue DecimalScaleBuiltin)
  bind "decimalToInt" (BuiltinValue DecimalToIntBuiltin)
  bind "decimalToFloat" (BuiltinValue DecimalToFloatBuiltin)
  bind "decimalDivide" (BuiltinValue DecimalDivideBuiltin)
  bind "decimalRound" (BuiltinValue DecimalRoundBuiltin)
  mapM_ (\kernel -> bind (floatKernelName kernel) (BuiltinValue (FloatKernelBuiltin kernel))) floatKernels
  mapM_ (\kernel -> bind (laneKernelName kernel) (BuiltinValue (LaneKernelBuiltin kernel))) laneKernels
  mapM_ (\builtin -> bind (builtinName builtin) (BuiltinValue builtin)) effectBuiltins

installDeclaration
  :: Text -> Map Text [Located Function] -> RecordLayouts -> Set Text -> Located Declaration -> Evaluator ()
installDeclaration namespace traits layouts declared (Located _ declaration) = case declaration of
  FunctionDeclaration value ->
    bind (locatedValue (functionName value))
      (FunctionValue (Closure (locatedValue (functionName value)) value Nothing Nothing Nothing [] Nothing (callsItself value)))
  TypeDeclaration value ->
    installVariants namespace (locatedValue (typeName value)) (typeDefinition value)
  ImplDeclaration value -> installMethods traits declared value
  ForeignDeclaration value -> do
    mapM_ (installCallback namespace . locatedValue) (foreignCallbackNames value)
    let handles = Set.fromList (map locatedValue (foreignTypes value))
        callbacks = either (const Map.empty) id (checkCallbackDeclarations handles layouts (foreignCallbacks value))
        groups = either (const Map.empty) id (checkCallbackGroups handles callbacks (foreignCallbackGroups value))
    mapM_ (installForeign namespace layouts value handles callbacks groups) (foreignFunctions value)
    mapM_ (installDelegate namespace groups . locatedValue) (foreignDelegates value)
  _ -> pure ()

installCallback :: Text -> Text -> Evaluator ()
installCallback namespace name = do
  let owner = qualifiedForeignOwner namespace name
  bind name (ForeignCallbackValue (CallbackConstructor owner))
  bind (name <> ".unregister") (ForeignCallbackValue (CallbackUnregister owner Nothing))

{-| One foreign function becomes a value under its own name.

    Everything the call needs is settled here rather than looked up when it
    runs: the library, the symbol, and how each value crosses. A call is then a
    call, and a declaration that could not be resolved into one has already been
    reported by the checker. -}
installForeign
  :: Text -> RecordLayouts -> Foreign -> Set Text
  -> Map Text (Located CallbackSignature) -> CallbackGroups -> Located ForeignFunction -> Evaluator ()
installForeign namespace layouts library handles callbacks groups declaration@(Located _ function) =
  bind name
    ( ForeignValue
        ForeignBinding
          { foreignBindingLibrary = locatedValue (foreignLibrary library)
          , foreignBindingBorrowedResult = foreignResultBorrowed function
          , foreignBindingCountedResult = foreignResultCounted function
          , foreignBindingVersion = locatedValue <$> foreignVersion library
          , foreignBindingObjectiveC = objectiveCMethod (foreignClasses library) function
          , foreignBindingSymbol = case objectiveCMethod (foreignClasses library) function of
              Just method -> objectiveCSelector method
              Nothing -> maybe name locatedValue (foreignSymbol function)
          , foreignBindingArguments =
              [ crossingOf parameter
              | Located _ parameter <- foreignParameters function
              ]
          , foreignBindingLoans = Map.fromList
              [ (index, exclusive)
              | (index, Located _ parameter) <- zip [0 ..] (foreignParameters function)
              , Just (exclusive, _) <- [loanOf parameter]
              ]
          , foreignBindingRuns = Map.fromList
              [ (index, exclusive)
              | (index, Located _ parameter) <- zip [0 ..] (foreignParameters function)
              , Just (exclusive, _) <- [runOf parameter]
              ]
          , foreignBindingNullableLoans = Set.fromList
              [ index
              | (index, Located _ parameter) <- zip [0 ..] (foreignParameters function)
              , Just _ <- [foreignParameterNullable parameter]
              , loanOf parameter /= Nothing || runOf parameter /= Nothing
              ]
          , foreignBindingBounds = either (const []) id (foreignBounds handles layouts (foreignParameters function))
          , foreignBindingSlots =
              [ if foreignParameterOut parameter
                  then
                    Just
                      ForeignSlot
                        { foreignSlotCrossing = crossingOf parameter
                        , foreignSlotReleasedBy = do
                            named <- locatedValue <$> foreignParameterReleasedBy parameter
                            symbol <- Map.lookup named (releaseSymbolsOf library)
                            pure
                              ForeignRelease
                                { foreignReleaseLibrary = locatedValue (foreignLibrary library)
                                , foreignReleaseVersion = locatedValue <$> foreignVersion library
                                , foreignReleaseSymbol = symbol
                                }
                        }
                  else Nothing
              | Located _ parameter <- foreignParameters function
              ]
          , foreignBindingCallbacks =
              [ ForeignCallbackSlot owner adapterOwner pair (qualifySignature (callbackSlotSignature pair))
                  (IntMap.fromDistinctAscList (zip [0 ..] members))
              | pair <- either (const []) id (callbackPairs callbacks groups declaration)
              , let callbackName = callbackTypeName pair
                    owner = qualifiedForeignOwner namespace callbackName
                    members = groupMembers callbackName
                    adapterOwner = if null members then owner else owner <> " " <> Text.pack (show members)
              ]
          , foreignBindingResult = case returnedRun of
              Just run -> HandleCrossing (returnedRunHandle run)
              Nothing -> qualify (fromMaybe (fromMaybe NothingCrossing optionalResult)
                (crossingFor handles layouts (foreignResult function)))
          , foreignBindingOptionalResult = optionalResult /= Nothing
          , foreignBindingReturnedRun = returnedRun
          , foreignBindingReleasedBy = do
              named <- locatedValue <$> foreignReleasedBy function
              symbol <- Map.lookup named (releaseSymbolsOf library)
              pure
                ForeignRelease
                  { foreignReleaseLibrary = locatedValue (foreignLibrary library)
                  , foreignReleaseVersion = locatedValue <$> foreignVersion library
                  , foreignReleaseSymbol = symbol
                  }
          , foreignBindingReleases = Map.lookup name (releasesOf layouts library)
          }
    )
 where
  name = locatedValue (foreignName function)
  optionalResult = optionalHandleFor handles (foreignResult function)
  returnedRun = fmap (\run -> run{returnedRunElement = qualify (returnedRunElement run)})
    (either (const Nothing) id (resolveReturnedRun handles layouts functions function))
  functions = Map.fromList
    [(locatedValue (foreignName candidate), candidate) | Located _ candidate <- foreignFunctions library]
  groupMembers = qualifiedGroupMembers namespace groups
  qualifySignature = qualifyCallbackSignature namespace
  crossingOf parameter = qualify $ case (loanOf parameter, runOf parameter) of
    (Just (_, pointee), _) -> pointee
    (_, Just (_, element)) -> element
    _ -> fromMaybe NothingCrossing (foreignParameterType parameter >>= parameterCrossingFor handles layouts)
  loanOf parameter
    | foreignParameterOut parameter = Nothing
    | otherwise = foreignParameterType parameter >>= loanFor handles layouts
  runOf parameter
    | foreignParameterOut parameter = Nothing
    | otherwise = foreignParameterType parameter >>= runLoanFor handles layouts
  qualify = qualifyCrossing namespace

qualifyCrossing :: Text -> Crossing -> Crossing
qualifyCrossing namespace crossing = case crossing of
  RecordCrossing owner fields -> RecordCrossing
    (qualifiedForeignOwner namespace owner)
    [(label, qualifyCrossing namespace held) | (label, held) <- fields]
  other -> other

qualifyCallbackSignature :: Text -> CallbackSignature -> CallbackSignature
qualifyCallbackSignature namespace signature =
  signature{callbackParameters = map qualified (callbackParameters signature)}
 where
  qualified parameter = case parameter of
    CallbackContext -> CallbackContext
    CallbackValue crossing -> CallbackValue (qualifyCrossing namespace crossing)

{-| A group's members in declaration order, as the adapters key them. -}
qualifiedGroupMembers :: Text -> CallbackGroups -> Text -> [(Text, CallbackSignature)]
qualifiedGroupMembers namespace groups owner = case Map.lookup owner groups of
  Nothing -> []
  Just (Located _ members) ->
    [ (callbackMemberField member, qualifyCallbackSignature namespace (locatedValue (callbackMemberSignature member)))
    | member <- NonEmpty.toList members ]

{-| A delegate binds a constructor from its group's token. The slot is the one
    a foreign call crossing that group's context would use, so the methods and
    those calls share one native registration per token. -}
installDelegate :: Text -> CallbackGroups -> ForeignDelegate -> Evaluator ()
installDelegate namespace groups delegate = case qualifiedGroupMembers namespace groups group of
  [] -> pure ()
  members@((_, representative) : _) ->
    bind name
      ( ForeignCallbackValue
          ( DelegateConstructor
              DelegateBinding
                { delegateHandle = name
                , delegateClass = locatedValue (foreignDelegateSymbol delegate)
                , delegateSlot = ForeignCallbackSlot owner (owner <> " " <> Text.pack (show members))
                    (CallbackPair (RegistrationContext 0) group Nothing representative) representative
                    (IntMap.fromDistinctAscList (zip [0 ..] members))
                , delegateMethods =
                    [ (locatedValue (foreignDelegateSelector method), ordinal)
                    | method <- foreignDelegateMethods delegate
                    , Just ordinal <- [lookup (locatedValue (foreignDelegateMember method)) (zip (map fst members) [0 ..])] ]
                }
          )
      )
 where
  name = locatedValue (foreignDelegateName delegate)
  group = locatedValue (foreignDelegateGroup delegate)
  owner = qualifiedForeignOwner namespace group

qualifiedForeignOwner :: Text -> Text -> Text
qualifiedForeignOwner namespace name
  | namespace == "" = name
  | otherwise = namespace <> "." <> name

{-| The functions of a block that release something.

    Read from the declarations rather than from a name, so a release is
    whatever some function in the same block named after `by` — which is the
    only place that fact is written. -}
releasesOf :: RecordLayouts -> Foreign -> Map Text Text
releasesOf layouts library =
  Map.fromList (concatMap named (foreignFunctions library))
 where
  {-| A release is named by whatever it frees, and a resource arrives either as
      the result or through a slot. Reading only the result left a slot's
      release unrecognised: the program's explicit call went straight to the
      library while the claim stayed in the store, and teardown freed what the
      library had already destroyed. -}
  named (Located _ function) =
    [ (locatedValue name, returnedRunHandle run)
    | Just name <- [foreignReleasedBy function]
    , Right (Just run) <- [resolveReturnedRun known layouts functions function] ]
    <> [ (locatedValue name, handle)
    | (Just name, written) <- releasing function
    , Just (HandleCrossing handle) <- [crossingFor known Map.empty written]
        <> [optionalHandleFor known written]
    ]
  {-| Each place this function may name a release, beside what that release
      would free. -}
  releasing function =
    (foreignReleasedBy function, foreignResult function)
      : [ (foreignParameterReleasedBy parameter, held)
        | Located _ parameter <- foreignParameters function
        , foreignParameterOut parameter
        , Just held <- [foreignParameterType parameter]
        ]
  known = Set.fromList (map locatedValue (foreignTypes library))
  functions = Map.fromList
    [(locatedValue (foreignName candidate), candidate) | Located _ candidate <- foreignFunctions library]

{-| Local release name to exact loader symbol. The `by` clause is local Pudu
    syntax, while teardown must invoke the same mapped symbol as an explicit
    call to that release declaration. -}
releaseSymbolsOf :: Foreign -> Map Text Text
releaseSymbolsOf library =
  Map.fromList
    [ (name, maybe name locatedValue (foreignSymbol function))
    | Located _ function <- foreignFunctions library
    , let name = locatedValue (foreignName function)
    ]

{-| An implementation's functions are installed under a key naming the type they
    implement for, so a member access on a value of that type finds them. A
    type this module declares is keyed by `declaredOwner`, which keeps a
    declared `Range` apart from the built-in one. -}
installMethods :: Map Text [Located Function] -> Set Text -> Impl -> Evaluator ()
installMethods traits declared value = case ownerKey <$> traitNameOf (implTarget value) of
  Nothing -> pure ()
  Just owner -> do
    mapM_ (installMethod owner . declaredClosure) (implFunctions value)
    inheritedDefaults traits value >>= mapM_ (installMethod owner . naming)
 where
  ownerKey name
    | Set.member name declared = declaredOwner name
    | otherwise = name
  target = ImplementationHead
    (map (locatedValue . typeParamName . locatedValue) (implTypeParams value))
    (implTarget value) PendingHead
  metadata = Just target
  -- A default is written before its `Self` is known. One that names it is told
  -- here, since a call by the type's name brings no receiver to read it from.
  naming closure
    | Set.member "Self" (reachableNames (closureFunction closure)) = withTarget Map.empty target closure
    | otherwise = closure
  -- The implementation's own parameters lead the method's, the order a
  -- static selection lists the types it chose for them.
  installMethod owner closure = do
    let name = closureName closure
        method = closureFunction closure
        selected = method{functionTypeParams = implTypeParams value <> functionTypeParams method}
        implementation = FunctionValue closure{closureFunction = selected, closureImplementation = metadata}
    bindMethod (owner <> "." <> name) implementation
    case ownerKey <$> targetNameOf (implTarget value) of
      Just alias -> do
        bind (alias <> "." <> name) implementation
        bindMethod (alias <> "." <> name) implementation
      Nothing -> pure ()
    case traitNameOf (implTrait value) of
      Nothing -> pure ()
      Just traitText -> do
        bindMethod (traitText <> "." <> owner <> "." <> name) implementation
        case targetNameOf (implTrait value) of
          Just alias -> do
            bindMethod (alias <> "." <> owner <> "." <> name) implementation
            case ownerKey <$> targetNameOf (implTarget value) of
              Just legacy -> do
                bindMethod (alias <> "." <> legacy <> "." <> name) implementation
                bindMethod (traitText <> "." <> legacy <> "." <> name) implementation
              Nothing -> pure ()
          Nothing -> pure ()

{-| A trait member with a body is a default the implementation inherits when it
    does not provide its own. A trait this module declares supplies its members
    directly; an imported one supplies the defaults its module published, each
    still scoped to that module. -}
inheritedDefaults :: Map Text [Located Function] -> Impl -> Evaluator [Closure]
inheritedDefaults traits value = case targetNameOf (implTrait value) of
  Nothing -> pure []
  Just traitText -> case Map.lookup traitText traits of
    Just members ->
      pure
        [ declaredClosure member
        | member@(Located _ method) <- members
        , functionBody method /= Nothing
        , locatedValue (functionName method) `notElem` provided
        ]
    Nothing -> do
      methods <- currentMethods
      let prefix = defaultKey traitText ""
          published = Map.takeWhileAntitone (Text.isPrefixOf prefix) (Map.dropWhileAntitone (< prefix) methods)
      pure
        [ closure
        | (key, FunctionValue closure) <- Map.toAscList published
        , Text.drop (Text.length prefix) key `notElem` provided
        ]
 where
  provided = map (locatedValue . functionName . locatedValue) (implFunctions value)

traitNameOf :: Located TypeSyntax -> Maybe Text
traitNameOf (Located _ syntax) = case syntax of
  NamedType path _ -> Just (moduleNameText path)
  _ -> Nothing

targetNameOf :: Located TypeSyntax -> Maybe Text
targetNameOf (Located _ syntax) = case syntax of
  NamedType (ModuleName segments) _ -> Just (lastSegmentOf segments)
  _ -> Nothing

{-| Each variant is bound unqualified and, together with its siblings, under its
    type's name. A variant with a payload starts life as an empty constructor
    that a call fills in, so `Circle` and `Shape.Circle(3)` reach the same
    value. -}
installVariants :: Text -> Text -> Located TypeDefinition -> Evaluator ()
installVariants namespace typeText (Located _ definition) = case definition of
  SumDefinition variants -> do
    let entries = map variantEntry variants
    mapM_ (uncurry bind) entries
    mapM_ (\(name, _) -> recordVariantOwner name owner) entries
    recordCarriedSum owner (traverse carriedVariant variants >>= sumShape)
    bind typeText (RecordValue owner entries)
    bind owner (RecordValue owner entries)
  -- A record's fields are stored in declaration order, whichever name the
  -- construction reached it by.
  RecordDefinition fields -> do
    recordFieldOrder typeText (fieldNames fields)
    recordFieldOrder owner (fieldNames fields)
  _ -> pure ()
 where
  owner = if namespace == "" then typeText else namespace <> "." <> typeText
  fieldNames fields = [locatedValue (fieldName field) | Located _ field <- fields]
  variantEntry (Located _ variant) =
    let name = locatedValue (variantName variant)
     in (name, SumValue owner name [])

{-| A variant as the register VM carries it: its name with the kinds of what it
    holds, those the declaration does not write as a scalar left pending. -}
carriedVariant :: Located Variant -> Maybe (Text, [TaggedKind])
carriedVariant (Located _ variant) = (locatedValue (variantName variant),) <$> case variantPayload variant of
  UnitPayload -> Just []
  TuplePayload parts -> Just (map partKind parts)
  RecordPayload _ -> Nothing
 where
  partKind (Located _ syntax) = case syntax of
    NamedType (ModuleName (name :| [])) [] | Just kind <- scalarKindNamed name -> kind
    _ -> KindPending

lastSegmentOf :: NonEmpty Text -> Text
lastSegmentOf (first :| rest) = last (first : rest)
