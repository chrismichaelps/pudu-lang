{-| @Type.Check.Module — checks declarations, statements, and expressions -}
module Pudu.Type.Check
  ( checkModule
  , checkModuleDetailed
  , checkDeriveDefinitions
  , checkDeriveDefinitionsWith
  , checkDeriveDefinitionTypes
  , checkModuleWith
  ) where

import Control.Monad (when)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import Data.List (partition)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Diagnostic (Diagnostic)
import Pudu.Frontend.Syntax.Located (Located (..))
import qualified Pudu.Frontend.Syntax.Tree as Tree
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , Declaration (..)
  , Derive (..)
  , Expression (..)
  , Function (..)
  , FunctionBody (..)
  , Impl (..)
  , Module (..)
  , Parameter
  , Trait (..)
  , TypeParam (..)
  , Visibility (Exported)
  )
import Pudu.Source (Span, spanOrigin)
import Pudu.Type.Env
  ( Checker
  , CheckerProducts (..)
  , SubscriptKey
  , recordMoves
  , warn
  , DeclaredTypes (..)
  , bindName
  , bindConstructorName
  , aliasName
  , finalizeIntegerLiterals
  , noteEntryResult
  , setEntryFunction
  , inTypeScope
  , enterUnsafe
  , leaveUnsafe
  , recordUnsafeFunction
  , recordComptimeFunction
  , withComptime
  , withDeriveChecking
  , lookupName
  , recordExpression
  , report
  , withRigidBounds
  , runChecker
  , setWritableNames
  , setProviderNames
  , withDeclared
  , installNames
  )
import Pudu.Type.Check.Place
  ( checkAnswer
  , checkBindingType
  , checkParameterTypes
  , checkTypeDeclaration
  , requireWrittenExclusive
  )
import Pudu.Type.Check.Safety
  ( requireComptimePurity
  )
import Pudu.Type.Check.Coherence (checkCoherence)
import Pudu.Type.Check.Attribute (checkAttributes)
import Pudu.Lifecycle.Collect (Exports, collectWith, exportedNames)
import Pudu.Lifecycle.Use (Judgement (..), judgeUses, missingSince)
import Pudu.Frontend.Syntax.Name (ModuleName, moduleNameText)
import Pudu.Type.Interface (interfaceDeclarations, interfaceExportedValues, interfaceLifecycle, interfaceModule)
import Pudu.Type.Check.Bound (checkDeclarationBounds)
import Pudu.Type.Check.Derive (checkDeriveContracts)
import Pudu.Type.Check.Collection (requireConcreteSetLiteral)
import Pudu.Type.Check.Expression (CheckSurroundings (..))
import qualified Pudu.Type.Check.Expression as Expression
import Pudu.Type.Check.Statement (FunctionRole (..), StatementNeeds (..))
import qualified Pudu.Type.Check.Statement as Statement
import Pudu.Type.Check.Signature
  ( adoptDeclaredSignature
  , requireFunctionAnnotations
  , requireInterfaceAnnotations
  , selfBoundAsBound
  , selfRigid
  , traitAliases
  )
import Pudu.Type.Check.Propagation (markBodyResult)
import Pudu.Type.Check.Rule
  ( selfName
  )
import Pudu.Type.Check.Deferred (finishWaits, settleWaits)
import Pudu.Type.Check.Method
  ( declareBounds
  , declareBoundsWith
  , declareMethods
  , declareTraitMembers
  , dischargeObligations
  , functionRigid
  , implAliases
  , implBounds
  , implRigid
  , traitBounds
  , traitRigid
  , traitTable
  )
import Pudu.Type.Formation
  ( collectUnit
  , declaredParameterType
  , formOptionalType
  , formType
  )
import Pudu.Type.Unify (expect, zonk)
import Pudu.Type.Value
  ( ProviderSelection
  , OwnerSelection
  , NominalId (..)
  , Required (..)
  , nominalKey
  , Scheme (..)
  , monotype
  , polytype
  , restrictedBy
  , Type (..)
  )
import Pudu.Type.Interface.Graph (ImportTypes (..), consumerDefaults, consumerTraits, emptyImportTypes, graphDerived, graphInstalled)
import Pudu.Foreign.Crossing (RecordLayouts, recordLayouts)
import Pudu.Type.Check.Foreign (checkForeign, declareForeign)
import Pudu.Type.Check.Import (collectImportedDeclared, declareImplementationsOfOwn, declareImportedTypes)
import Pudu.Type.Ownership (checkOwnership)

{-| Check one module. Signatures are collected before any body is checked, so a
    function may call one declared later without a forward declaration. -}
checkModule :: Set Span -> Module -> ([(Span, Type)], [Diagnostic])
checkModule = checkModuleWith emptyImportTypes

{-| The set is the spans of every use of a `var` binding, which resolution
    already knows; see [[Check Place]]. -}
checkModuleWith :: ImportTypes -> Set Span -> Module -> ([(Span, Type)], [Diagnostic])
checkModuleWith imported writable moduleValue =
  let (types, schemes, kinds, _, _, _, _, _, _, _, diagnostics) = checkModuleDetailed imported writable moduleValue
   in schemes `seq` kinds `seq` (types, diagnostics)

{-| Everything one check produced: the type of each expression, the scheme the
    module frame ended with for each declared name, and the diagnostics.

    Tooling that documents or searches a module needs the schemes, and asking
    it to re-derive them from the written syntax would let its answers drift
    from the compiler's. -}
checkModuleDetailed
  :: ImportTypes
  -> Set Span
  -> Module
  -> ( [(Span, Type)], [(Text, Scheme)], [(Span, Text)], [(NominalId, Text, Scheme, Span)], [(Span, [Type])]
     , [(Span, OwnerSelection)], [(Span, ProviderSelection)], [(Span, NominalId, Type)], [(Span, SubscriptKey)]
     , (Set Span, Set Span), [Diagnostic] )
checkModuleDetailed imported writable moduleValue =
  let products = runChecker (setWritableNames writable >> checkUnit WholeModule imported moduleValue)
   in ( producedTypes products
      , producedSchemes products
      , producedIntegerKinds products
      , producedMethods products
      , producedSelections products
      , producedOwners products
      , producedProviders products
      , producedDynamicWidenings products
      , producedSubscripts products
      , (producedMoves products, producedOwned products)
      , producedDiagnostics products
      )

data CheckingScope = WholeModule | DeriveDefinitions !(Set Span)
  deriving stock (Eq)

{-| Admit templates in their defining environment before requests supply any
    concrete fields. Ordinary bodies wait for the generated interface graph. -}
checkDeriveDefinitions :: ImportTypes -> Set Span -> Module -> [Diagnostic]
checkDeriveDefinitions = checkDeriveDefinitionsWith Set.empty

checkDeriveDefinitionsWith :: Set Span -> ImportTypes -> Set Span -> Module -> [Diagnostic]
checkDeriveDefinitionsWith inferred imported writable moduleValue =
  producedDiagnostics (runChecker
    (setWritableNames writable >> checkUnit (DeriveDefinitions inferred) imported moduleValue))

{-| What checking the templates gave each of their expressions, for tooling: a
    template is checked once, generically, and its generated copies hold
    request-specific types under the same text. -}
checkDeriveDefinitionTypes :: ImportTypes -> Set Span -> Module -> [(Span, Type)]
checkDeriveDefinitionTypes imported writable moduleValue =
  producedTypes (runChecker
    (setWritableNames writable >> checkUnit (DeriveDefinitions Set.empty) imported moduleValue))

{-| Exported names of this module and every loaded interface. -}
lifecycleExports :: ModuleName -> ImportTypes -> [Located Declaration] -> Exports
lifecycleExports home imported declarations = Map.fromList
  ( (moduleNameText home, exportedNames home declarations)
  : [ (moduleNameText owner, exportedNames owner (interfaceDeclarations interface)
        <> Set.fromList (interfaceExportedValues interface))
    | interface <- importedInterfaces imported
    , let owner = interfaceModule interface
    ]
  )

checkUnit :: CheckingScope -> ImportTypes -> Module -> Checker ()
checkUnit scope imported moduleValue = do
  setEntryFunction (importedEntry imported)
  dependencyDeclared <- collectImportedDeclared imported
  declared <- collectUnit dependencyDeclared
    (locatedValue (moduleName moduleValue))
    (moduleDeclarations moduleValue)
  withDeclared declared
  let localProviders = Map.fromList
        [ (name, owner)
        | Located _ (TraitDeclaration trait) <- moduleDeclarations moduleValue
        , let name = locatedValue (traitName trait)
        , Just owner <- [Map.lookup name (declaredNames declared)]
        ]
  setProviderNames (localProviders <> importedNames imported)
  {-| The language's constructors and every interface's shared declarations
      were installed once for the whole graph; this module starts from them. -}
  installNames (graphInstalled (importedGraph imported))
  declareImportedTypes declared imported
  let traits = traitTable declared (moduleDeclarations moduleValue) <> consumerTraits imported
      defaults = consumerDefaults imported
  let layouts = recordLayouts (moduleDeclarations moduleValue)
  {-| Trait members first: an implementation inherits a default by taking the
      scheme its member was declared with, wherever the two are written. -}
  mapM_ (declareSignature declared layouts traits defaults) (traitsFirst (moduleDeclarations moduleValue))
  when (any generatedImplementation (moduleDeclarations moduleValue)) $
    declareImplementationsOfOwn declared traits (Set.fromList (Map.elems localProviders)) imported
  when (scope == WholeModule) (checkCoherence (moduleDeclarations moduleValue))
  checkDeriveContracts declared imported moduleValue
  checkAttributes declared (graphDerived (importedGraph imported)) (moduleAttributes moduleValue) (moduleDeclarations moduleValue)
  let home = locatedValue (moduleName moduleValue)
  own <- collectWith report home (lifecycleExports home imported (moduleDeclarations moduleValue))
    (moduleAttributes moduleValue) (moduleDeclarations moduleValue)
  mapM_ (\judged -> (if judgementFatal judged then report else warn) (judgementCode judged) (judgementSpan judged) (judgementMessage judged) (Just (judgementHelp judged)))
    (judgeUses home (importedLifecycle imported)
      (Map.fromList [(moduleNameText (interfaceModule interface), interfaceLifecycle interface) | interface <- importedInterfaces imported])
      own (moduleImports moduleValue) (moduleDeclarations moduleValue)
      <> missingSince (importedLifecycle imported) own (moduleDeclarations moduleValue))
  mapM_
    (\declaration -> do
      admitted <- checkDeclarationBounds declared declaration
      when admitted (checkDeclaration declared layouts declaration >> settleWaits))
    (selectedDeclarations (moduleDeclarations moduleValue))
  {-| A later declaration may settle an unwritten type of an earlier one, so
      what is still open is judged once all of them are checked. -}
  finishWaits
  requireWrittenExclusive
  dischargeObligations
  when (scope == WholeModule) (checkOwnership moduleValue >>= recordMoves)
 where
  selectedDeclarations values = case scope of
    WholeModule -> values
    DeriveDefinitions inferred -> filter (inferenceNeeded inferred) values <>
      [value | value@(Located _ (DeriveDeclaration _)) <- values]
  inferenceNeeded inferred (Located _ declaration) = case declaration of
    FunctionDeclaration value -> Set.member (locatedSpan (functionName value)) inferred
    BindingDeclaration _ _ name _ _ _ -> Set.member (locatedSpan name) inferred
    _ -> False

{-| An implementation a derive wrote. -}
generatedImplementation :: Located Declaration -> Bool
generatedImplementation (Located at declaration) = case declaration of
  ImplDeclaration _ -> spanOrigin at /= Nothing
  _ -> False

traitsFirst :: [Located Declaration] -> [Located Declaration]
traitsFirst declarations = traits <> others
 where
  (traits, others) = partition isTrait declarations
  isTrait (Located _ declaration) = case declaration of
    TraitDeclaration _ -> True
    _ -> False

{-| Give every module-scope declaration a type before bodies are checked. -}
declareSignature
  :: DeclaredTypes
  -> RecordLayouts
  -> Map.Map NominalId Trait
  -> Set.Set (NominalId, Text)
  -> Located Declaration
  -> Checker ()
declareSignature declared layouts traits defaults (Located _ declaration) = case declaration of
  BindingDeclaration _ _ name annotation _ _ -> do
    formed <- formOptionalType declared [] annotation
    bindName (locatedValue name) (monotype formed)
  FunctionDeclaration value -> declareFunction declared value
  TypeDeclaration value -> declareConstructors declared value
  ImplDeclaration value -> declareMethods declared traits defaults value
  TraitDeclaration value -> declareTraitMembers declared value
  ForeignDeclaration value -> declareForeign declared layouts value
  _ -> pure ()
declareFunction :: DeclaredTypes -> Function -> Checker ()
declareFunction declared value = do
  let rigid = functionRigid value
  inputs <- mapM (declaredParameterType declared rigid) (functionParameters value)
  result <- formOptionalType declared rigid (functionReturn value)
  bindName (locatedValue (functionName value))
    ( polytype rigid (declareBounds declared value)
        ( restrictedBy (map locatedValue <$> functionUnsafe value)
            ( FunctionTypeRequiring (functionAsync value) inputs
                (Required (Tree.requiredParameterCount value))
                result
            )
        )
    )
  case functionUnsafe value of
    Nothing -> pure ()
    Just capabilities ->
      recordUnsafeFunction (locatedValue (functionName value)) (map locatedValue capabilities)
  recordComptimeFunction (locatedValue (functionName value)) (functionComptime value)

{-| A sum's variants become constructors: a payload-carrying variant is a
    function to its own type, a unit variant is a value of it. -}
declareConstructors :: DeclaredTypes -> Tree.TypeDeclarationValue -> Checker ()
declareConstructors declared value = case locatedValue (Tree.typeDefinition value) of
  Tree.SumDefinition variants -> mapM_ declareVariant variants
  _ -> pure ()
 where
  ownerName = locatedValue (Tree.typeName value)
  owner = Map.findWithDefault (NominalId Nothing ownerName) ownerName (declaredNames declared)
  rigid = map rigidEntry (Tree.typeTypeParams value)
  rigidEntry (Located _ param) =
    (locatedValue (typeParamName param), typeParamArity param)
  ownerType = NominalType owner (map (RigidType . fst) rigid)
  declareVariant (Located _ variant) = do
    payload <- variantPayload declared rigid variant
    let name = locatedValue (Tree.variantName variant)
        scheme
          | null payload = polytype rigid [] ownerType
          | otherwise = polytype rigid [] (FunctionTypeValue False payload ownerType)
    bindConstructorName owner name scheme
    -- The canonical key is what `Shape.Circle` is looked up by.
    aliasName name (nominalKey owner <> "." <> name)

variantPayload :: DeclaredTypes -> [(Text, Int)] -> Tree.Variant -> Checker [Type]
variantPayload declared rigid variant = case Tree.variantPayload variant of
  Tree.UnitPayload -> pure []
  Tree.TuplePayload members -> mapM (formType declared rigid) members
  Tree.RecordPayload fields ->
    mapM (\(Located _ field) -> formType declared rigid (Tree.fieldType field)) fields

checkDeclaration :: DeclaredTypes -> RecordLayouts -> Located Declaration -> Checker ()
checkDeclaration declared layouts (Located _ declaration) = case declaration of
  BindingDeclaration visibility _ name annotation value _ -> do
    when (visibility == Exported && annotation == Nothing) $
      report "E3010" (locatedSpan name)
        ("exported binding " <> locatedValue name <> " needs a type annotation")
        (Just "annotate the exported binding so importers can check it without its body")
    {-| An earlier declaration may already have read the name, so an unwritten
        type is the one its signature was given. -}
    signature <- lookupName (locatedValue name)
    expected <- case (annotation, signature) of
      (Nothing, Just scheme) -> pure (schemeType scheme)
      _ -> formOptionalType declared [] annotation
    actual <- checkExpression declared [] value
    unified <- expect (locatedSpan value) expected actual
    requireConcreteSetLiteral (locatedSpan value) (locatedValue value) unified
    zonk unified >>= checkBindingType annotation name
    bindName (locatedValue name) (monotype expected)
  FunctionDeclaration value -> checkFunctionWith ModuleScopeFunction declared [] [] Nothing value
  TypeDeclaration value -> checkTypeDeclaration value
  TraitDeclaration value ->
    let name = locatedValue (traitName value)
        identity = Map.findWithDefault (NominalId Nothing name) name (declaredNames declared)
     in do
       when (traitVisibility value == Exported) $
         mapM_ (requireInterfaceAnnotations "exported trait member" . locatedValue) (traitMembers value)
       mapM_
         (checkMember (traitAliases declared) (traitRigid value) (traitBounds declared value) (Just identity))
         (traitMembers value)
  ImplDeclaration value ->
    do
      mapM_ (requireInterfaceAnnotations "implementation method" . locatedValue) (implFunctions value)
      mapM_
        (checkMember (implAliases declared value) (implRigid value) (implBounds declared value) Nothing)
        (implFunctions value)
  DeriveDeclaration value -> checkDerive declared value
  DeriveImplDeclaration _ -> pure ()
  ForeignDeclaration value -> checkForeign layouts value
  _ -> pure ()

{-| Check each derive member once, generically: the derived type parameter is
    rigid with no bounds of its own, and members are checked like impl methods
    without a Self type, since `self` arrives as an explicit parameter. The
    flag scopes compile-time loops to rigid checking for the members alone; a
    request carries no members. Interface annotations are required for the same
    reason implementations require them: the generated impl must show the
    signature the definition proved. -}
checkDerive :: DeclaredTypes -> Derive -> Checker ()
checkDerive declared value = do
  let rigid = [(locatedValue (deriveParameter value), 0)]
  mapM_ (requireInterfaceAnnotations "derive member" . locatedValue) (deriveFunctions value)
  withDeriveChecking True $
    mapM_
      (checkMember declared rigid [] Nothing)
      (deriveFunctions value)

checkFunctionWith
  :: FunctionRole
  -> DeclaredTypes
  -> [(Text, Int)]
  -> [(Text, [Type])]
  -> Maybe NominalId
  -> Function
  -> Checker ()
checkFunctionWith role declared enclosing enclosingBounds selfBound value = do
  {-| The declaration a member belongs to contributes its own type parameters.
      An implementation's `T` is rigid inside its methods for the same reason a
      function's is inside its body, and without it the annotation `-> T` was
      formed as a nominal type named `T` while `self.value` gave the real one,
      so the two disagreed while printing identically. -}
  let rigid = enclosing <> functionRigid value <> foldMap selfRigid selfBound
      bounds = enclosingBounds <> declareBoundsWith declared enclosing value <> foldMap (selfBoundAsBound enclosing) selfBound
  requireFunctionAnnotations value
  requireComptimePurity value
  declaredScheme <- case role of
    ModuleScopeFunction -> lookupName (locatedValue (functionName value))
    MemberFunction -> pure Nothing
  withRigidBounds bounds $ withComptime (functionComptime value) $ inTypeScope $ do
    inputs <- mapM (bindParameter declared rigid) (functionParameters value)
    checkParameterTypes value
    result <- formOptionalType declared rigid (functionReturn value)
    noteEntryResult (locatedValue (functionName value)) result
    bindName selfName (monotype (FunctionTypeValue (functionAsync value) inputs result))
    {-| Tie the signature the module was given to the one this body is checked
        against. Without this the two hold separate variables for every
        position the declaration did not annotate, and whatever the body proves
        never reaches the name a caller — or a reader asking what the function
        is — actually sees.

        This unifies rather than replaces: the declared signature is still the
        one that was announced to the rest of the module, and a body that
        contradicts it must still fail against it. -}
    mapM_ (adoptDeclaredSignature value inputs result) declaredScheme
    case functionBody value of
      Nothing -> pure ()
      Just (Located bodySpan body) -> do
        {-| An unsafe function's body is itself an unsafe region granting what
            the declaration named, so the body may use those abilities without
            opening a region of its own. -}
        mapM_ (enterUnsafe . map locatedValue) (functionUnsafe value)
        markBodyResult body
        actual <- case body of
          BlockBody block -> checkBlockAgainst declared rigid result block
          ExpressionBody expression -> checkAgainst declared rigid result expression
        {-| A function's unsafety is a contract its callers uphold, not a use
            its body has to justify, so leaving the body's region reports
            nothing. Only an explicit `unsafe { ... }` earns that warning. -}
        mapM_ (const (leaveUnsafe >> pure ())) (functionUnsafe value)
        _ <- expect bodySpan result actual
        pure ()
    checkAnswer value result
    settleWaits
    finalizeIntegerLiterals
    settleWaits
    dischargeObligations

bindParameter :: DeclaredTypes -> [(Text, Int)] -> Located Parameter -> Checker Type
bindParameter declared rigid (Located _ parameter) = do
  formed <- formOptionalType declared rigid (Tree.parameterType parameter)
  case Tree.parameterDefault parameter of
    Nothing -> pure ()
    Just expression -> do
      actual <- checkExpression declared rigid expression
      _ <- expect (locatedSpan expression) formed actual
      pure ()
  {-| A parameter's name carries its declared type, for the reason a binding's
      does: an editor asked about `shape` should answer about `shape` rather
      than about the function it belongs to. -}
  recordExpression (locatedSpan (Tree.parameterName parameter)) formed
  bindName (locatedValue (Tree.parameterName parameter)) (monotype formed)
  pure formed

{-| A block's type is its trailing expression, or unit when it has none. -}
{-| What an expression needs of the constructs around it, tied once here.

    Checking is one recursion written across four modules, and this is the knot:
    an expression reaches a block, a pushed-down type, and a parameter binding,
    each of which reaches expressions again. -}
{-| What a statement needs of what it contains, tied here with the other half.

    Checking is one recursion written across several modules, and these two
    records are the knot: an expression reaches a block, a block reaches
    expressions and declarations, and a declaration reaches blocks again. -}
statementNeeds :: StatementNeeds
statementNeeds =
  StatementNeeds
    { statementExpression = checkExpression
    {-| A declaration inside a block has no module records to consult, and a
        foreign block is not one of the forms that may appear there. -}
    , statementDeclaration = \declared -> checkDeclaration declared Map.empty
    , statementFunction = checkFunctionWith
    }

checkBlock :: DeclaredTypes -> [(Text, Int)] -> Located Block -> Checker Type
checkBlock = Statement.checkBlock statementNeeds

checkDiscardedBlock :: DeclaredTypes -> [(Text, Int)] -> Located Block -> Checker Type
checkDiscardedBlock = Statement.checkDiscardedBlock statementNeeds

checkMember
  :: DeclaredTypes
  -> [(Text, Int)]
  -> [(Text, [Type])]
  -> Maybe NominalId
  -> Located Function
  -> Checker ()
checkMember = Statement.checkMember statementNeeds

checkAgainst :: DeclaredTypes -> [(Text, Int)] -> Type -> Located Expression -> Checker Type
checkAgainst = Statement.checkAgainst statementNeeds

checkBlockAgainst :: DeclaredTypes -> [(Text, Int)] -> Type -> Located Block -> Checker Type
checkBlockAgainst = Statement.checkBlockAgainst statementNeeds

surroundings :: CheckSurroundings
surroundings =
  CheckSurroundings
    { aroundBlock = checkBlock
    , aroundDiscardedBlock = checkDiscardedBlock
    , aroundAgainst = checkAgainst
    , aroundParameter = bindParameter
    }

{-| The type of an expression, with the surrounding constructs supplied. Every
    caller here reaches expressions through this rather than through the
    module, so the knot is tied in exactly one place. -}
checkExpression :: DeclaredTypes -> [(Text, Int)] -> Located Expression -> Checker Type
checkExpression = Expression.checkExpression surroundings
