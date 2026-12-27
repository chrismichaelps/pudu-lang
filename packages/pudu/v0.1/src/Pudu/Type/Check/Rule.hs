{-| @Type.Check.Rule.Module — types the closed operator and access rules -}
module Pudu.Type.Check.Rule
  ( callType
  , countText
  , binaryType
  , awaitType
  , elementType
  , rangeType
  , sliceType
  , joinedElement
  , enclosingFunctionType
  , enclosingReturnType
  , instantiate
  , instantiateWith
  , literalType
  , memberType
  , calledMemberType
  , nameType
  , namedVariantAsValue
  , qualifiedMemberType
  , qualifiedTraitValueType
  , localValueHead
  , selfName
  , openedForEntry
  , tryType
  , typesNamingModules
  , typeMemberHelp
  , namesType
  , declaresVariant
  , unaryType
  ) where

import Control.Monad (foldM, unless, when)
import qualified Data.List.NonEmpty as NonEmpty
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Pudu.Frontend.Syntax.Tree as Tree
import Pudu.FloatLiteral
  ( ParsedFloat (..), floatWidthType, parseFloatLiteral )
import Pudu.Source (Span)
import Pudu.Frontend.Syntax.Located (Located, locatedValue)
import Pudu.Semantic.Prelude (preludeTypeNames, preludeValueNames)
import Pudu.IntegerLiteral
  ( ParsedInteger (..), integerKindName, integerSuffixType, parseIntegerLiteral )
import Pudu.NumericMethod (NumericMethod, NumericReceiver (..), Operand (..), numericMethod, numericMethodNames, numericMethodSignature)
import Pudu.Frontend.Syntax.Tree (Capability (..), Expression)
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Pudu.TuplePart (tuplePart)
import Pudu.Type.Check.Qualified (qualifiedScheme, concreteOwner, traitOwner)
import Pudu.Type.Formation (builtinTypeNames)
import Pudu.Type.Substitute (substituteRigid)
import Pudu.Type.Check.Receiver (bindReceiver)
import Pudu.Type.Check.Operand (requireOperand)
import Pudu.Type.Check.Hint (knownType)
import Pudu.Type.Check.Method (methodScheme)
import Pudu.Type.Env
  ( Checker
  , isEntryResult
  , DeclaredTypes (..)
  , NameBinding (..)
  , lookupBinding
  , recordVariantOwner
  , recordTraitMethodOwner
  , isStaticTrait
  , recordSelection
  , recordInstantiation
  , useCapability
  , insideUnsafe
  , useUnsafeRegion
  , addObligation
  , WaitKind (..)
  , addWait
  , constrainIntegerLiteral
  , freshVariable
  , ambiguousProviders
  , lookupField
  , isMethodKey
  , lookupName
  , lookupLocalName
  , lookupVariantFields
  , qualifiesSomething
  , lookupTypeParams
  , negateIntegerLiteral
  , report
  , settleIntegerLiteral
  , methodProvider
  , recordProvider
  )
import Pudu.Type.Unify (expect, readableOwner, unify, zonk)
import Pudu.Type.Value
  ( Scheme (..)
  , NominalId (..)
  , Type (..)
  , requiredCount
  , boolType
  , charType
  , bytesType
  , integerType
  , nominalKey
  , nominalName
  , renderType
  , capabilityList
  , capabilityName
  , decimalType
  , floatType
  , stringType
  )
import Pudu.DecimalLiteral (parseDecimalLiteral)

literalType :: Span -> Tree.Literal -> Checker Type
literalType spanValue literal = case literal of
  Tree.IntegerValue text -> case parseIntegerLiteral text of
    Just ParsedInteger{parsedIntegerValue, parsedIntegerSuffix} ->
      constrainIntegerLiteral spanValue parsedIntegerValue (integerSuffixType <$> parsedIntegerSuffix)
    Nothing -> pure ErrorType
  Tree.ResolvedInteger kind _ -> pure (NominalType (NominalId Nothing (integerKindName kind)) [])
  Tree.FloatValue text -> case parseFloatLiteral text of
    Just ParsedFloat{parsedFloatFits = True, parsedFloatWidth} ->
      pure (NominalType (NominalId Nothing (floatWidthType parsedFloatWidth)) [])
    Just ParsedFloat{parsedFloatWidth} -> do
      report "E3019" spanValue
        ( "floating literal " <> text <> " does not fit "
            <> floatWidthType parsedFloatWidth
        )
        (Just "choose Float64 or reduce the literal magnitude")
      pure ErrorType
    Nothing -> pure ErrorType
  {-| A decimal literal is exact, so unlike a floating one it has nothing to
      not fit: any number of digits is representable, and malformed text was
      already rejected by the lexer. -}
  Tree.DecimalValue text -> case parseDecimalLiteral text of
    Just _ -> pure decimalType
    Nothing -> pure ErrorType
  Tree.StringValue _ -> pure stringType
  Tree.CharValue _ -> pure charType
  Tree.BoolValue _ -> pure boolType
  Tree.NullValue -> nullLiteralType spanValue

{-| A name's type comes from its declaration. A declared generic is
    instantiated with fresh variables at every use, which is what makes one
    generic function usable at several types. -}
{-| The type a name refers to.

    A dotted name that resolves but has no type is a member the module does not
    export. Resolution admitted it because the module alias is in scope, and
    returning `ErrorType` silently let `Std.Text.length` — which is a built-in
    method, not a `Std.Text` export — type-check and then fail at run time with
    `undefined name T`, naming the alias rather than the member and pointing at
    the wrong thing entirely.

    An undotted miss stays silent: resolution reports those as `E2010`, and
    saying it twice would be two diagnostics for one mistake. -}
nameType :: Span -> NonEmpty.NonEmpty Text -> Checker Type
nameType spanValue names@(_ NonEmpty.:| []) = namespaceNameType spanValue names
nameType spanValue names@(first NonEmpty.:| remaining) = do
  local <- lookupLocalName first
  case (local, remaining) of
    (Just scheme, _ : _) -> instantiate spanValue scheme >>= \value ->
      foldM (memberType spanValue) value remaining
    _ -> namespaceNameType spanValue names

bindingType :: Span -> NameBinding -> Checker Type
bindingType spanValue binding = case binding of
  ValueBinding scheme -> instantiate spanValue scheme
  ConstructorBinding owner label scheme -> do
    refused <- namedVariantAsValue spanValue label (schemeType scheme)
    case refused of
      Just value -> pure value
      Nothing -> do
        recordVariantOwner spanValue owner label []
        instantiateAs False spanValue scheme

namespaceNameType :: Span -> NonEmpty.NonEmpty Text -> Checker Type
namespaceNameType spanValue names = do
  let written = Text.intercalate "." (NonEmpty.toList names)
  found <- lookupBinding written
  case found of
    Just binding -> bindingType spanValue binding
    Nothing -> do
      case NonEmpty.nonEmpty (NonEmpty.init names) of
        Nothing -> pure ()
        Just qualifier -> do
          let owner = Text.intercalate "." (NonEmpty.toList qualifier)
              member = NonEmpty.last names
          report "E3033" spanValue (owner <> " exports no " <> member)
            ( Just
                ( "check the spelling against " <> owner
                    <> ", or reach it another way; a built-in method is called on the "
                    <> "value rather than through the module"
                )
            )
      pure ErrorType

{-| The type of `Qualifier.member`, when the qualifier names something that has
    members rather than a value with fields.

    A module can export only types, so its qualifier is known even when no
    value binding shares its prefix. Diagnose a missing export before
    checking the qualifier as a receiver. -}
qualifiedMemberType :: DeclaredTypes -> Span -> Tree.Expression -> Text -> Checker (Maybe Type)
qualifiedMemberType declared spanValue target member = do
  local <- localValueHead target
  if local then pure Nothing else do
    selected <- qualifiedScheme declared spanValue target member
    case selected of
      Just (owner, scheme) | not (Set.member owner (declaredTraitNames declared)) ->
        Just <$> instantiate spanValue scheme
      _ -> do
        concrete <- concreteOwner declared target
        let namespace = maybe target (\(path, _) -> Tree.NameExpression (path NonEmpty.:| [])) concrete
        namespaceMemberType declared spanValue namespace member

{-| A trait receiver method used as a value retains its first input. The
    receiver's inferred implementation is an obligation of that value. -}
qualifiedTraitValueType :: DeclaredTypes -> Span -> Tree.Expression -> Text -> Checker (Maybe Type)
qualifiedTraitValueType declared at target member = do
  local <- localValueHead target
  selected <- if local then pure Nothing else traitOwner declared target
  case selected of
    Just owner -> do
      exported <- case target of
        Tree.NameExpression (name NonEmpty.:| []) | Set.member name (declaredQualifiers declared) ->
          lookupName (name <> "." <> member)
        _ -> pure Nothing
      found <- lookupName (nominalKey owner <> "." <> member)
      case (exported, found) of
        (Nothing, Just scheme@Scheme{schemeType = FunctionTypeValue _ (first : _) _})
          | takesSelf first -> do
              parameters <- maybe [] id <$> lookupTypeParams owner
              self <- freshVariable
              recordTraitMethodOwner at owner
              recordSelection at [self]
              let bound = NominalType owner (map RigidType parameters)
              Just <$> instantiateWith at scheme{schemeBounds = ("Self", [bound]) : schemeBounds scheme} [self]
        _ -> pure Nothing
    Nothing -> pure Nothing
 where
  takesSelf (ReferenceTypeValue _ targetType) = takesSelf targetType
  takesSelf (RigidType "Self") = True
  takesSelf _ = False

{-| Only nested frames establish value shadowing; shared bare exports do not. -}
localValueHead :: Tree.Expression -> Checker Bool
localValueHead expression = case expression of
  Tree.NameExpression (first NonEmpty.:| _) -> (/= Nothing) <$> lookupLocalName first
  Tree.MemberExpression target _ -> localValueHead (locatedValue target)
  _ -> pure False

namespaceMemberType :: DeclaredTypes -> Span -> Tree.Expression -> Text -> Checker (Maybe Type)
namespaceMemberType declared spanValue target member = case target of
  Tree.NameExpression names -> do
    let owner = Text.intercalate "." (NonEmpty.toList names)
    written <- lookupBinding (owner <> "." <> member)
    -- A variant is bound under its type's canonical key; the qualifier is
    -- only how this module spells that type.
    found <- case (written, Map.lookup owner (declaredNames declared)) of
      (Nothing, Just identity) -> lookupBinding (nominalKey identity <> "." <> member)
      _ -> pure written
    case found of
      Just binding -> Just <$> bindingType spanValue binding
      Nothing -> do
        ownsMembers <- qualifiesSomething owner
        selfIsValue <- lookupName owner
        if (Set.member owner (declaredQualifiers declared) || ownsMembers)
            && selfIsValue == Nothing
          then do
            unqualified <- lookupName member
            {-| The checker's environment also holds other modules' declarations
                by their bare names, which a program cannot write unqualified;
                only a prelude value is one the program can reach that way. -}
            let reachable = unqualified /= Nothing && member `elem` preludeValueNames
            report "E3033" spanValue (owner <> " exports no " <> member)
              (Just (missingMemberHelp owner member reachable))
            pure (Just ErrorType)
          else
            {-| A qualifier that names a type, and a member the type does not
                have.

                A type is reached through for one thing only: a variant it
                declares. It has no members of its own, so anything else
                written after the dot is a mistake — and one that stayed silent
                here, because nothing binds beneath a type that declares no
                variants, so the check above had nothing to go on. A built-in
                method reads as this shape too, which is why the help says
                where it actually lives. -}
            if selfIsValue == Nothing && namesType declared owner
                 && not (declaresVariant declared owner member)
              then do
                report "E3034" spanValue (owner <> " has no " <> member) (Just (typeMemberHelp owner))
                pure (Just ErrorType)
              else pure Nothing
  _ -> pure Nothing

{-| What to do about a member written after a type.

    A type that shares its name with a standard-library module is almost
    always that module left unimported: `Result.unwrapOr` is a call into
    `Std.Result` once `import Std.Result as Result` is written, and without it
    `Result` names the type. The help says so rather than explaining variants
    to somebody who never meant one. -}
typeMemberHelp :: Text -> Text
typeMemberHelp owner
  | owner `elem` typesNamingModules =
      "Std." <> owner <> " is a module; to call its functions, import it under this name: import Std."
        <> owner <> " as " <> owner
  | otherwise =
      "a type is written before a dot only to name a variant it declares; "
        <> "a method is called on the value rather than through its type"

{-| The types the language provides whose names are also standard-library
    modules. -}
typesNamingModules :: [Text]
typesNamingModules = ["Bool", "Bytes", "Char", "Decimal", "Map", "Option", "Result", "Set"]

{-| Whether this name is a type this program knows.

    The declared ones and the ones the language provides, which are written
    without a qualifier and belong to no module. -}
namesType :: DeclaredTypes -> Text -> Bool
namesType declared owner =
  Map.member owner (declaredNames declared)
    || Map.member owner (declaredAliases declared)
    || owner `elem` builtinTypeNames
    || owner `elem` preludeTypeNames

{-| Whether the type this name gives declares that variant.

    The one thing a type may be written before a dot for. A variant of a type
    the program declared is reached this way on purpose, so it is the case the
    refusal above has to let through. -}
declaresVariant :: DeclaredTypes -> Text -> Text -> Bool
declaresVariant declared owner member = case Map.lookup owner (declaredNames declared) of
  Nothing -> False
  Just identity -> case Map.lookup identity (declaredOwners declared) of
    Nothing -> False
    Just variants -> member `elem` variants

{-| Refuse a variant that named its payload where a value was wanted.

    Such a variant is built by naming its payload and never reaches a program
    as a value. Its constructor stays bound so the name still resolves — the
    reader gets this message rather than `undefined name` — but every use of it
    as a value is the mistake, whether written bare, qualified, or stored in a
    binding and called later. Were it callable, `Circle(2)` and
    `Circle{radius: 2}` would build two things that no one pattern could match,
    and a program mixing them would type check and then find no arm at run
    time. One spelling reaches the value, so the other cannot be allowed to
    start. -}
namedVariantAsValue :: Span -> Text -> Type -> Checker (Maybe Type)
namedVariantAsValue spanValue name resolved = do
  fieldNames <- case resolved of
    NominalType owner _ -> lookupVariantFields owner name
    FunctionTypeValue _ _ (NominalType owner _) -> lookupVariantFields owner name
    _ -> pure Nothing
  case fieldNames of
    Nothing -> pure Nothing
    Just names -> do
      report "E3034" spanValue (name <> " names its payload")
        ( Just
            ( "write " <> name <> "{" <> Text.intercalate ", " names
                <> ": ...} to build one"
            )
        )
      pure (Just ErrorType)

{-| What to suggest for a member a module does not export.

    Three cases, and guessing between them is what made the first version of
    this message confidently wrong.

    A name already in scope unqualified is a prelude binding the reader reached
    for through a module — `Io.writeFile` for the `writeFile` every program can
    call. A name that is a built-in method is one written as a module function,
    which is what `Text.length(value)` is. Anything else is a spelling the
    module does not have, and the only honest advice is to look at what it
    does. -}
missingMemberHelp :: Text -> Text -> Bool -> Text
missingMemberHelp owner member inScopeUnqualified
  | inScopeUnqualified =
      member <> " is available unqualified; write " <> member
        <> "(...) without " <> owner <> "."
  | member `elem` builtinMethodNames =
      member <> " is a built-in method; call it on the value itself, as in value."
        <> member <> "()"
  | otherwise = "check the spelling against what " <> owner <> " exports"

{-| The built-in method names, so the help can tell a member written the wrong
    way from one that does not exist at all. Kept beside the tables that define
    them, because a method added to either without a line here would quietly
    make the message worse. -}
builtinMethodNames :: [Text]
builtinMethodNames =
  [ "length", "isEmpty", "charAt", "indexOf", "contains", "startsWith", "endsWith"
  , "drop", "take", "spanOf", "spanNotOf", "escapeHtml"
  , "slice", "trim", "toUpper", "toLower", "replace", "repeat", "split", "chars"
  , "lines", "reverse", "get", "push", "pop", "insert", "remove", "concat"
  , "map", "filter", "reduce", "sortBy", "at", "first", "last", "toArray", "toText", "toBytes", "join"
  , "toInt", "toIntRadix", "toFloat", "toDecimal"
  ]
    <> numericMethodNames IntReceiver
    <> numericMethodNames FloatReceiver

{-| The key the enclosing function's return type is filed under.

    Not a name a program can write, which is what keeps a reader's own binding
    from being mistaken for the return of the function around it. -}
selfName :: Text
selfName = "__return"

enclosingReturnType :: Text -> Checker Type
enclosingReturnType binding = snd <$> enclosingFunctionType binding

{-| The result `?` answers to. A prompt's entries are statements of one
    function whose result no caller sees, and each entry stands alone, so a
    failure in one says nothing about the carrier another may use. -}
openedForEntry :: Type -> Checker Type
openedForEntry result = do
  entry <- isEntryResult result
  if entry then freshVariable else pure result

enclosingFunctionType :: Text -> Checker (Bool, Type)
enclosingFunctionType binding = do
  found <- lookupName binding
  case found of
    Just (Scheme _ _ (FunctionTypeValue asynchronous _ result)) -> pure (asynchronous, result)
    _ -> (,) False <$> freshVariable

{-| Replace a declaration's rigid parameters with a use's arguments. -}
substituteRigidType :: [(Text, Type)] -> Type -> Type
substituteRigidType = substituteRigid

{-| `?` yields a carrier's payload and returns that carrier's failure from the
    enclosing function. Which carrier is meant is read from the function's own
    declared result, never from the target: that is what lets one operator serve
    both `Result` and `Option` without a token to tell them apart, and it is why
    a mismatched target is an ordinary unification failure rather than a rule of
    its own. A result not yet known, as in a function literal whose expected
    type is unified only after its body, takes the carrier the operand already
    names when that is `Option`; otherwise it is inferred as `Result`, because
    the `Ok` and `Err` in such a body are what will decide it. -}
tryType :: Span -> Type -> Type -> Checker Type
tryType spanValue targetType declaredResult = do
  resolvedResult <- zonk declaredResult
  case resolvedResult of
    NominalType "Option" [_] -> do
      success <- freshVariable
      _ <- unify spanValue (NominalType "Option" [success]) targetType
      pure success
    NominalType "Result" [_, declaredFailure] -> do
      success <- freshVariable
      failure <- freshVariable
      _ <- unify spanValue (NominalType "Result" [success, failure]) targetType
      _ <- unify spanValue declaredFailure failure
      pure success
    VariableType _ -> case targetType of
      NominalType "Option" [payload] -> do
        resultPayload <- freshVariable
        _ <- unify spanValue resolvedResult (NominalType "Option" [resultPayload])
        pure payload
      _ -> do
        success <- freshVariable
        failure <- freshVariable
        _ <- unify spanValue (NominalType "Result" [success, failure]) targetType
        resultSuccess <- freshVariable
        _ <- unify spanValue resolvedResult (NominalType "Result" [resultSuccess, failure])
        pure success
    ErrorType -> pure ErrorType
    _ -> do
      success <- freshVariable
      report "E3011" spanValue
        ("? needs a function returning Result or Option, found " <> renderType resolvedResult)
        (Just "declare the function's result as Result or Option, or match the value instead")
      pure success

{-| Instantiate a scheme with fresh variables and register the trait
    obligations its bounds impose, so a call proves what the declaration
    demanded once the argument types are known. -}
instantiate :: Span -> Scheme -> Checker Type
instantiate = instantiateAs True

{-| Instantiation, recorded for ownership checking unless it is a
    constructor's: a constructor keeps what it is given whole, and its
    instantiated type drops it. -}
instantiateAs :: Bool -> Span -> Scheme -> Checker Type
instantiateAs recorded spanValue scheme
  | null (schemeParams scheme) = pure (schemeType scheme)
  | otherwise = do
      replacements <- mapM (\(name, _) -> (,) name <$> freshVariable) (schemeParams scheme)
      mapM_ (obligationsFor spanValue replacements) (schemeBounds scheme)
      recordStaticSelection spanValue scheme replacements
      when recorded (recordInstantiation spanValue (map snd replacements))
      pure (substitute replacements (schemeType scheme))

{-| Instantiate a scheme with the types the caller wrote.

    The same substitution inference performs, with the caller's types in place
    of fresh variables — and the same obligations, so writing a type argument
    never skips a bound the inferred version would have proved.

    A count that does not match is reported rather than padded: a caller who
    wrote one type for a function with two parameters meant something, and
    inventing the second would answer a question they did not ask. -}
instantiateWith :: Span -> Scheme -> [Type] -> Checker Type
instantiateWith spanValue scheme arguments
  | length arguments > length (schemeParams scheme) = do
      report "E3028" spanValue
        ( "this takes at most "
            <> Text.pack (show (length (schemeParams scheme)))
            <> " type arguments, and "
            <> Text.pack (show (length arguments))
            <> " were written"
        )
        (Just "write one type for each parameter, or fewer and let inference settle the rest")
      pure ErrorType
  | otherwise = do
      {-| Fewer type arguments than parameters is admitted, and the rest are
          inferred. A caller writes one because inference could not settle that
          one; making them write the others too would mean writing down what the
          compiler already knows, which is the opposite of why they wrote any. -}
      inferred <- mapM (const freshVariable) (drop (length arguments) (schemeParams scheme))
      let replacements = zip (map fst (schemeParams scheme)) (arguments <> inferred)
      mapM_ (obligationsFor spanValue replacements) (schemeBounds scheme)
      recordStaticSelection spanValue scheme replacements
      recordInstantiation spanValue (map snd replacements)
      pure (substitute replacements (schemeType scheme))

obligationsFor :: Span -> [(Text, Type)] -> (Text, [Type]) -> Checker ()
obligationsFor spanValue replacements (name, bounds) =
  case lookup name replacements of
    Nothing -> pure ()
    Just assigned -> mapM_ (addObligation spanValue assigned . substituteRigid replacements) bounds

substitute :: [(Text, Type)] -> Type -> Type
substitute = substituteRigid

unaryType :: Span -> Text -> Type -> Checker Type
unaryType spanValue operator operand = case operator of
  "!" -> unify spanValue boolType operand
  "-" -> do
    _ <- negateIntegerLiteral operand
    requireOperand spanValue operator operand
  "&" -> pure (ReferenceTypeValue False operand)
  "&mut" -> pure (ReferenceTypeValue True operand)
  "*" -> dereferenceType spanValue operand
  _ -> requireOperand spanValue operator operand

{-| `*r` reads through a borrow. There is no implicit conversion in either
    direction, so dereferencing anything that is not a reference is a mistake
    the reader must fix rather than one the checker quietly absorbs. -}
dereferenceType :: Span -> Type -> Checker Type
dereferenceType spanValue operand = do
  resolved <- zonk operand
  case resolved of
    ReferenceTypeValue _ target -> pure target
    ErrorType -> pure ErrorType
    VariableType _ -> do
      target <- freshVariable
      _ <- unify spanValue (ReferenceTypeValue False target) resolved
      pure target
    _ -> do
      report "E3020" spanValue ("cannot dereference " <> renderType resolved)
        (Just "dereference a value of reference type, such as one bound by &")
      pure ErrorType

{-| Operator typing follows [[grammar/pudu]]'s bands: arithmetic keeps its
    operand type, and its operands belong to the operator's class; comparison and equality produce `Bool`, boolean operators
    require `Bool`, a range produces a range over its endpoints, and assignment
    produces unit. -}
binaryType :: Span -> Text -> Type -> Type -> Checker Type
binaryType spanValue operator left right
  | operator == "=" = do
      _ <- expect spanValue left right
      pure UnitTypeValue
  | operator `elem` ["&&", "||"] = do
      _ <- unify spanValue boolType left
      _ <- unify spanValue boolType right
      pure boolType
  | operator `elem` ["==", "!="] = do
      _ <- unify spanValue left right
      pure boolType
  | operator `elem` ["<", "<=", ">", ">="] = do
      _ <- unify spanValue left right >>= requireOperand spanValue operator
      pure boolType
  | operator == "in" = do
      _ <- unify spanValue (NominalType "Set" [left]) right
      pure boolType
  {-| A shift's count is a position, not a second operand of the same type. It
      answers "how far", which is a plain count whatever the value's width is,
      and requiring the two to match would mean writing `1u8 << 3u8` and make a
      generic shift over the integer family impossible to write at all. -}
  | operator `elem` ["<<", ">>"] = do
      _ <- unify spanValue integerType right
      requireOperand spanValue operator left
  | otherwise = unify spanValue left right >>= requireOperand spanValue operator

{-| Each argument is given with where it is written, which is where a mismatch
    against its parameter is reported. -}
callType :: Span -> Type -> [(Span, Type)] -> Checker Type
callType spanValue calleeType argumentTypes = case calleeType of
  ErrorType -> pure ErrorType
  {-| Every call arrives here, whatever spelling reached it — a name, a module
      qualifier, an alias, a variable holding the function, a parameter it was
      passed as. So this is where a requirement is answered, once, and a
      function cannot shed what it requires by being stored or handed on. -}
  RestrictedType capabilities inner -> do
    case capabilityList capabilities of
      {-| A declaration that said `unsafe` and named nothing asks only that some
          region be open. Naming none is the blanket form, and it is the empty
          set rather than the absence of one — an ordinary function has no set
          at all. -}
      [] -> do
        open <- insideUnsafe
        if open
          then useUnsafeRegion
          else
            report "E3023" spanValue
              "this call needs an unsafe region here"
              (Just "wrap the call in unsafe { ... }, or declare the caller unsafe")
      required -> mapM_ (requireCallCapability spanValue) required
    callType spanValue inner argumentTypes
  FunctionTypeRequiring asynchronous inputs required result
    | length inputs == length argumentTypes -> do
        _ <- sequence (zipWith expectArgument inputs argumentTypes)
        callResult asynchronous result
    {-| Fewer arguments than parameters is only a call that leaned on defaults,
        and only the trailing run of them may be left out. The count came from
        the declaration and travels in the type, so this holds for a call
        through a function value as much as for one written against the name. -}
    | length argumentTypes < length inputs
    , length argumentTypes >= requiredCount required -> do
        _ <- sequence (zipWith expectArgument inputs argumentTypes)
        callResult asynchronous result
    | length argumentTypes < requiredCount required -> do
        _ <- sequence (zipWith expectArgument inputs argumentTypes)
        report "E3003" spanValue
          ( "expected " <> countText (requiredCount required)
              <> ", found " <> countText (length argumentTypes)
          )
          (Just "pass one argument per parameter, or give the parameter a default")
        callResult asynchronous result
    | otherwise -> do
        report "E3003" spanValue
          ( "expected " <> countText (length inputs)
              <> ", found " <> countText (length argumentTypes)
          )
          (Just "pass one argument per parameter, or give the parameter a default")
        callResult asynchronous result
  VariableType _ -> do
    result <- freshVariable
    _ <- unify spanValue calleeType (FunctionTypeValue False (map snd argumentTypes) result)
    pure result
  _ -> do
    rendered <- zonk calleeType
    report "E3004" spanValue ("this is not callable: " <> renderCallee rendered)
      (Just "call a function, a variant constructor, or a value of function type")
    pure ErrorType

expectArgument :: Type -> (Span, Type) -> Checker Type
expectArgument input (writtenAt, actual) = expect writtenAt input actual

callResult :: Bool -> Type -> Checker Type
callResult asynchronous result
  | not asynchronous = pure result
  | otherwise = do
      resolved <- zonk result
      pure $ case resolved of
        NominalType "Result" [success, failure] -> NominalType "Task" [success, failure]
        other -> NominalType "Task" [other, NeverType]

awaitType :: Span -> Bool -> Type -> Type -> Checker Type
awaitType spanValue asynchronous targetType declaredResult
  | not asynchronous = do
      report "E3016" spanValue ".await is only legal inside async fn"
        (Just "move the await into an async function, or return the task")
      pure ErrorType
  | otherwise = do
      resolved <- zonk targetType
      case resolved of
        NominalType "Task" [success, failure] -> do
          propagateFailure ".await" spanValue failure declaredResult
          pure success
        ErrorType -> pure ErrorType
        _ -> do
          report "E3017" spanValue (".await needs a Task, found " <> renderType resolved)
            (Just "await an async function call or another Task value")
          pure ErrorType

propagateFailure :: Text -> Span -> Type -> Type -> Checker ()
propagateFailure syntax spanValue failure declaredResult = do
  resolvedFailure <- zonk failure
  case resolvedFailure of
    NeverType -> pure ()
    ErrorType -> pure ()
    _ -> do
      resolvedResult <- zonk declaredResult
      case resolvedResult of
        NominalType "Result" [_, declaredFailure] -> do
          _ <- unify spanValue declaredFailure resolvedFailure
          pure ()
        VariableType _ -> do
          resultSuccess <- freshVariable
          _ <- unify spanValue resolvedResult (NominalType "Result" [resultSuccess, resolvedFailure])
          pure ()
        ErrorType -> pure ()
        _ ->
          report "E3011" spanValue
            (syntax <> " needs a function returning Result, found " <> renderType resolvedResult)
            (Just "declare the function's result as Result, or handle the failure explicitly")

renderCallee :: Type -> Text
renderCallee = renderType

{-| A call needs what the function it names asks for.

    Reported here rather than at the declaration because this is the only place
    that knows both what was required and what the surrounding region granted. -}
requireCallCapability :: Span -> Capability -> Checker ()
requireCallCapability spanValue capability = do
  granted <- useCapability capability
  unless granted $
    report "E3023" spanValue
      ("this call needs the " <> capabilityName capability <> " capability here")
      ( Just
          ( "wrap the call in unsafe(" <> capabilityName capability
              <> ") { ... }, or declare the caller with that capability"
          )
      )

countText :: Int -> Text
countText total = case total of
  1 -> "1 argument"
  _ -> tshow total <> " arguments"

tshow :: Int -> Text
tshow = Text.pack . show

memberType :: Span -> Type -> Text -> Checker Type
memberType = calledMemberType Nothing

{-| The type of a member of a value, with the expression of that value when the
    member is called: a queued method needs it to say how it takes the value. -}
calledMemberType :: Maybe (Located Expression) -> Span -> Type -> Text -> Checker Type
calledMemberType receiver spanValue targetType member = do
  resolved <- knownType spanValue targetType
  declared <- declaredOnBuiltin resolved member
  case resolved of
    ErrorType -> pure ErrorType
    {-| A method declared for a built-in type is the one read, under a built-in
        name as under any other. -}
    NominalType owner _ | declared -> methodType spanValue resolved owner member
    {-| An integer literal is settled before its member is looked up, so the
        member is checked against `Int` rather than accepted unseen. Every
        value answers `toText` with `Str`, whatever its type turns out to be. -}
    VariableType variable -> do
      settled <- settleIntegerLiteral variable
      if settled
        then memberType spanValue integerType member
        else if member == textMember then pure textMethodType else
          addWait (MemberWait member receiver) spanValue resolved
    {-| Every value answers `toText`. The built-in collections and text have
        closed method tables with no such entry, so it is answered here, before
        them; `Char` and `Bytes` keep their own, and `Bytes` answers `Option`
        because not every byte sequence is text. -}
    NominalType owner _
      | member == textMember, owner `elem` ["Array", "Str", "Map", "Set", "Range", "Buckets"] ->
          pure textMethodType
    NominalType "Int" [] | Just method <- numericMethod IntReceiver member -> pure (numericMethodType method)
    NominalType "Float64" [] | Just method <- numericMethod FloatReceiver member -> pure (numericMethodType method)
    NominalType "Array" [element] -> arrayMethodType spanValue member element
    NominalType "Str" [] -> stringMethodType spanValue member
    NominalType "Bytes" [] -> bytesMethodType spanValue member
    NominalType "Buckets" [held] -> bucketsMethodType spanValue member held
    NominalType "Char" [] -> charMethodType spanValue member
    NominalType "Map" [key, held] -> mapMethodType spanValue member key held
    NominalType "Set" [element] -> setMethodType spanValue member element
    NominalType "Range" [element] -> rangeMethodType spanValue member element
    {-| A field of a generic record carries the arguments the value was built
        with, not the declaration's rigid parameters: reading `value` from a
        `Boxed[Int]` gives `Int`. -}
    NominalType name arguments -> do
      fields <- lookupField name
      case fields >>= lookup member of
        Just found -> do
          parameters <- maybe [] id <$> lookupTypeParams name
          pure $
            if length parameters == length arguments
              then substituteRigidType (zip parameters arguments) found
              else found
        Nothing -> methodType spanValue (NominalType name arguments) name member
    RigidType name -> do
      rigidMethod spanValue resolved name member
    {-| A parameter of higher kind carries its bounds on the parameter, so a
        receiver of type `F[A]` finds its members where a receiver of type `F`
        would. The arguments say what the container holds, never which trait
        provides a member. -}
    AppliedType (RigidType name) _ -> do
      rigidMethod spanValue resolved name member
    ReferenceTypeValue _ inner -> calledMemberType receiver spanValue inner member
    TupleTypeValue members | Just position <- tuplePart (length members) member -> pure (members !! position)
    _ | member == textMember -> pure textMethodType
    _ -> do
      let (missing, help) = case resolved of
            TupleTypeValue (_ : _) ->
              ( " has no part " <> member
              , "a tuple's parts are first and second, and any part by position, as in value[0]" )
            _ -> (" has no fields", "read a field from a record value")
      report "E3005" spanValue ("a " <> renderType resolved <> missing) (Just help)
      pure ErrorType

declaredOnBuiltin :: Type -> Text -> Checker Bool
declaredOnBuiltin receiver member = case receiver of
  NominalType owner _ | nominalModule owner == Nothing -> do
    let key = nominalKey owner <> "." <> member
    providers <- ambiguousProviders key
    if null providers then isMethodKey key else pure True
  _ -> pure False

{-| Built-in map methods, typed exactly.

    A map answers with a new map rather than changing the one it was given, so
    `insert` and `remove` return maps and `W3002` catches a discarded one. `get`
    answers with `Option` because a missing key is an ordinary outcome, not a
    failure — which is why there is no form that fails. -}
mapMethodType :: Span -> Text -> Type -> Type -> Checker Type
mapMethodType spanValue member key held = case member of
  "size" -> pure (FunctionTypeValue False [] integerType)
  "isEmpty" -> pure (FunctionTypeValue False [] boolType)
  "get" -> pure (FunctionTypeValue False [key] (NominalType "Option" [held]))
  "containsKey" -> pure (FunctionTypeValue False [key] boolType)
  "insert" -> pure (FunctionTypeValue False [key, held] mapType)
  "remove" -> pure (FunctionTypeValue False [key] mapType)
  "keys" -> pure (FunctionTypeValue False [] (arrayOf key))
  "values" -> pure (FunctionTypeValue False [] (arrayOf held))
  "entries" -> pure (FunctionTypeValue False [] (arrayOf (TupleTypeValue [key, held])))
  "merge" -> pure (FunctionTypeValue False [mapType] mapType)
  _ -> do
    report "E3005" spanValue ("Map has no method " <> member)
      (Just "check the method name against the documented map methods")
    pure ErrorType
 where
  mapType = NominalType "Map" [key, held]
  arrayOf element = NominalType "Array" [element]

{-| The type of a range, from the ends that were written.

    Each end is a platform integer, which is the type an index is and therefore
    the type a range is useful at. Both ends may be absent: `..` is the whole of
    whatever it is applied to, and it is still a `Range[Int]` so that one rule
    types every spelling. -}
rangeType :: Span -> Maybe Type -> Maybe Type -> Checker Type
rangeType spanValue lower upper = do
  {-| The two ends meet each other before either meets `Int`, so a range written
      between two values of one wrong type is one mistake and one diagnostic
      rather than the same complaint about each end. Once they have met, holding
      one of them to `Int` holds both. -}
  case (lower, upper) of
    (Just low, Just high) -> do
      unified <- unify spanValue low high
      _ <- unify spanValue integerType unified
      pure ()
    (Just low, Nothing) -> unify spanValue integerType low >> pure ()
    (Nothing, Just high) -> unify spanValue integerType high >> pure ()
    (Nothing, Nothing) -> pure ()
  pure (NominalType "Range" [integerType])

{-| The type of a slice: the value that was sliced.

    A stretch of an array is an array, a stretch of text is text, and a stretch
    of bytes is bytes. A tuple is refused, because its members may differ and
    the type of a stretch of one depends on which stretch — which is a number
    the checker does not have. -}
sliceType :: Span -> Type -> Checker Type
sliceType spanValue targetType = do
  resolved <- zonk targetType
  case resolved of
    ErrorType -> pure ErrorType
    VariableType _ -> freshVariable
    ReferenceTypeValue _ referent -> sliceType spanValue referent
    NominalType "Array" [element] -> pure (NominalType "Array" [element])
    NominalType "Str" [] -> pure stringType
    NominalType "Bytes" [] -> pure bytesType
    _ -> do
      report "E3006" spanValue ("a " <> renderType resolved <> " cannot be sliced")
        (Just "slice an array, a string, or a byte sequence")
      pure ErrorType

{-| Built-in range methods, typed exactly.

    A range is two numbers and a rule for reading them, so most of these are
    arithmetic and answer without walking anything. The ones that hand back the
    values themselves answer with an array, because that is what they are: a
    range counts upward by one, and nothing that skips or reverses is one. -}
rangeMethodType :: Span -> Text -> Type -> Checker Type
rangeMethodType spanValue member element = case member of
  "length" -> pure (FunctionTypeValue False [] integerType)
  "isEmpty" -> pure (FunctionTypeValue False [] boolType)
  "isBounded" -> pure (FunctionTypeValue False [] boolType)
  "isInclusive" -> pure (FunctionTypeValue False [] boolType)
  "contains" -> pure (FunctionTypeValue False [element] boolType)
  "start" -> pure (FunctionTypeValue False [] (optionOf element))
  "end" -> pure (FunctionTypeValue False [] (optionOf element))
  "toArray" -> pure (FunctionTypeValue False [] (arrayOf element))
  "reverse" -> pure (FunctionTypeValue False [] (arrayOf element))
  "step" -> pure (FunctionTypeValue False [integerType] (arrayOf element))
  "sum" -> pure (FunctionTypeValue False [] element)
  "map" -> do
    result <- freshVariable
    pure (FunctionTypeValue False [FunctionTypeValue False [element] result] (arrayOf result))
  "filter" ->
    pure
      ( FunctionTypeValue False
          [FunctionTypeValue False [element] boolType]
          (arrayOf element)
      )
  "reduce" -> do
    carried <- freshVariable
    pure
      ( FunctionTypeValue False
          [FunctionTypeValue False [carried, element] carried, carried]
          carried
      )
  _ -> do
    report "E3005" spanValue ("Range has no method " <> member)
      (Just "check the method name against the documented range methods")
    pure ErrorType
 where
  arrayOf held = NominalType "Array" [held]
  optionOf held = NominalType "Option" [held]

{-| Built-in set methods, typed exactly. -}
setMethodType :: Span -> Text -> Type -> Checker Type
setMethodType spanValue member element = case member of
  "size" -> pure (FunctionTypeValue False [] integerType)
  "isEmpty" -> pure (FunctionTypeValue False [] boolType)
  "contains" -> pure (FunctionTypeValue False [element] boolType)
  "insert" -> pure (FunctionTypeValue False [element] setType)
  "remove" -> pure (FunctionTypeValue False [element] setType)
  "toArray" -> pure (FunctionTypeValue False [] (NominalType "Array" [element]))
  "union" -> pure (FunctionTypeValue False [setType] setType)
  "intersect" -> pure (FunctionTypeValue False [setType] setType)
  "difference" -> pure (FunctionTypeValue False [setType] setType)
  _ -> do
    report "E3005" spanValue ("Set has no method " <> member)
      (Just "check the method name against the documented set methods")
    pure ErrorType
 where
  setType = NominalType "Set" [element]

{-| The one built-in character method.

    A character answers for its scalar value and for itself as text. Both are
    conversions nothing in the language can express: a character is not a
    one-element string, and no operator relates them. Every *classification*
    question — digit, letter, whitespace — belongs to `Std.Char`, where the
    answer is written in the language and can be read. -}
charMethodType :: Span -> Text -> Checker Type
charMethodType spanValue member = case member of
  "code" -> pure (FunctionTypeValue False [] integerType)
  "toText" -> pure (FunctionTypeValue False [] stringType)
  _ -> do
    report "E3005" spanValue ("Char has no method " <> member)
      (Just "a character answers for its code; ask Std.Char about its kind")
    pure ErrorType

{-| A built-in `Int` or `Float64` method, typed from the shared table. -}
numericMethodType :: NumericMethod -> Type
numericMethodType method = FunctionTypeValue False (map operandType arguments) (operandType answer)
 where
  (arguments, answer) = numericMethodSignature method
  operandType operand = case operand of
    OperandInt -> integerType
    OperandFloat -> floatType
    OperandBool -> boolType
    OperandText -> stringType
    OperandOptionInt -> NominalType "Option" [integerType]

{-| Built-in text methods, typed exactly.

    Every one answers with a new value rather than changing its receiver, which
    is why `Str` needs no mutable form and why the same `W3002` that catches a
    discarded array result catches a discarded text one.

    `indexOf` answers `-1` for absent rather than `Option[Int]`, matching the
    array method of the same name. One vocabulary answering two ways would be
    worse than either answer. -}
stringMethodType :: Span -> Text -> Checker Type
stringMethodType spanValue member = case member of
  "length" -> pure (FunctionTypeValue False [] integerType)
  "isEmpty" -> pure (FunctionTypeValue False [] boolType)
  "charAt" -> pure (FunctionTypeValue False [integerType] charType)
  "indexOf" -> pure (FunctionTypeValue False [stringType] integerType)
  "contains" -> pure (FunctionTypeValue False [stringType] boolType)
  "startsWith" -> pure (FunctionTypeValue False [stringType] boolType)
  "endsWith" -> pure (FunctionTypeValue False [stringType] boolType)
  "drop" -> pure (FunctionTypeValue False [integerType] stringType)
  "take" -> pure (FunctionTypeValue False [integerType] stringType)
  "spanOf" -> pure (FunctionTypeValue False [stringType] integerType)
  "spanNotOf" -> pure (FunctionTypeValue False [stringType] integerType)
  "escapeHtml" -> pure (FunctionTypeValue False [] stringType)
  "slice" -> pure (FunctionTypeValue False [integerType, integerType] stringType)
  "trim" -> pure (FunctionTypeValue False [] stringType)
  "toUpper" -> pure (FunctionTypeValue False [] stringType)
  "toLower" -> pure (FunctionTypeValue False [] stringType)
  "replace" -> pure (FunctionTypeValue False [stringType, stringType] stringType)
  "repeat" -> pure (FunctionTypeValue False [integerType] stringType)
  "split" -> pure (FunctionTypeValue False [stringType] (arrayOf stringType))
  "chars" -> pure (FunctionTypeValue False [] (arrayOf charType))
  "lines" -> pure (FunctionTypeValue False [] (arrayOf stringType))
  "toBytes" -> pure (FunctionTypeValue False [] bytesType)
  "reverse" -> pure (FunctionTypeValue False [] stringType)
  "toInt" -> pure (FunctionTypeValue False [] (NominalType "Option" [integerType]))
  "toIntRadix" -> pure (FunctionTypeValue False [integerType] (NominalType "Option" [integerType]))
  "toFloat" -> pure (FunctionTypeValue False [] (NominalType "Option" [floatType]))
  "toDecimal" -> pure (FunctionTypeValue False [] (NominalType "Option" [decimalType]))
  _ -> do
    report "E3005" spanValue ("Str has no method " <> member)
      (Just "check the method name against the documented text methods")
    pure ErrorType
 where
  arrayOf element = NominalType "Array" [element]

{-| Built-in byte methods, typed exactly.

    `at` answers `Option[UInt8]` where the text and array methods report an
    index outside the value. The two are answering different questions: a
    reader indexing text wrote the position down, while a decoder indexing a
    byte stream computed it from a length the input supplied, and a truncated
    frame is an outcome it handles rather than a mistake it made.

    `indexOf` answers `-1` for absent, matching the text and array methods of
    the same name. One vocabulary answering `Option` in one place and a
    sentinel in another would be worse than either answer used everywhere.

    `toText` answers `Option[Str]` because not every sequence of bytes is a
    valid encoding. It does not name the cause: a wired-in signature cannot
    mention a type a library module declares, so `Std.Bytes` turns the absence
    into an error that says what was wrong with the input. -}
bytesMethodType :: Span -> Text -> Checker Type
bytesMethodType spanValue member = case member of
  "length" -> pure (FunctionTypeValue False [] integerType)
  "isEmpty" -> pure (FunctionTypeValue False [] boolType)
  "at" -> pure (FunctionTypeValue False [integerType] (optionOf byteType))
  "slice" -> pure (FunctionTypeValue False [integerType, integerType] bytesType)
  "take" -> pure (FunctionTypeValue False [integerType] bytesType)
  "drop" -> pure (FunctionTypeValue False [integerType] bytesType)
  "concat" -> pure (FunctionTypeValue False [bytesType] bytesType)
  "indexOf" -> pure (FunctionTypeValue False [bytesType] integerType)
  "contains" -> pure (FunctionTypeValue False [bytesType] boolType)
  "startsWith" -> pure (FunctionTypeValue False [bytesType] boolType)
  "endsWith" -> pure (FunctionTypeValue False [bytesType] boolType)
  "reverse" -> pure (FunctionTypeValue False [] bytesType)
  "strided" -> pure (FunctionTypeValue False [integerType, integerType, integerType] (optionOf bytesType))
  "toArray" -> pure (FunctionTypeValue False [] (NominalType "Array" [byteType]))
  "toText" -> pure (FunctionTypeValue False [] (optionOf stringType))
  _ -> do
    report "E3005" spanValue ("Bytes has no method " <> member)
      (Just "check the method name against the documented byte methods")
    pure ErrorType
 where
  byteType = NominalType "UInt8" []
  optionOf held = NominalType "Option" [held]

{-| Built-in methods of the indexed store.

    Keyed by a plain number, because the store is the layer beneath a hash map
    rather than one a program keys directly: the library computes the key's
    hash, mixes it, and hands the number here. -}
bucketsMethodType :: Span -> Text -> Type -> Checker Type
bucketsMethodType spanValue member held = case member of
  "size" -> pure (FunctionTypeValue False [] integerType)
  "isEmpty" -> pure (FunctionTypeValue False [] boolType)
  "get" -> pure (FunctionTypeValue False [integerType] (NominalType "Option" [held]))
  "insert" -> pure (FunctionTypeValue False [integerType, held] storeType)
  "remove" -> pure (FunctionTypeValue False [integerType] storeType)
  "keys" -> pure (FunctionTypeValue False [] (NominalType "Array" [integerType]))
  "values" -> pure (FunctionTypeValue False [] (NominalType "Array" [held]))
  _ -> do
    report "E3005" spanValue ("Buckets has no method " <> member)
      (Just "check the method name against the documented store methods")
    pure ErrorType
 where
  storeType = NominalType "Buckets" [held]

{-| Built-in array methods. Each returns a function type with the receiver
    already bound, matching the evaluator's `ArrayMethodValue` semantics. The
    element type is threaded through so `map` and `filter` type-check. -}
arrayMethodType :: Span -> Text -> Type -> Checker Type
arrayMethodType spanValue member element = case member of
  "length" -> pure (FunctionTypeValue False [] integerType)
  "isEmpty" -> pure (FunctionTypeValue False [] boolType)
  "get" -> pure (FunctionTypeValue False [integerType] element)
  "at" -> pure (FunctionTypeValue False [integerType] (optionOf element))
  "first" -> pure (FunctionTypeValue False [] (optionOf element))
  "last" -> pure (FunctionTypeValue False [] (optionOf element))
  "indexOf" -> pure (FunctionTypeValue False [element] integerType)
  "contains" -> pure (FunctionTypeValue False [element] boolType)
  "push" -> pure (FunctionTypeValue False [element] arrayType)
  "pop" -> pure (FunctionTypeValue False [] arrayType)
  "insert" -> pure (FunctionTypeValue False [integerType, element] arrayType)
  "remove" -> pure (FunctionTypeValue False [integerType] arrayType)
  "slice" -> pure (FunctionTypeValue False [integerType, integerType] arrayType)
  "concat" -> pure (FunctionTypeValue False [arrayType] arrayType)
  "join" -> do
    joinedElement spanValue element
    pure (FunctionTypeValue False [stringType] stringType)
  "reverse" -> pure (FunctionTypeValue False [] arrayType)
  "map" -> do
    result <- freshVariable
    pure (FunctionTypeValue False [FunctionTypeValue False [element] result] (arrayOf result))
  "filter" -> pure (FunctionTypeValue False [FunctionTypeValue False [element] boolType] arrayType)
  "sortBy" ->
    pure (FunctionTypeValue False [FunctionTypeValue False [element, element] boolType] arrayType)
  "reduce" -> do
    acc <- freshVariable
    pure (FunctionTypeValue False [FunctionTypeValue False [acc, element] acc, acc] acc)
  _ -> do
    report "E3005" spanValue ("Array has no method " <> member)
      (Just "check the method name against the documented array methods")
    pure ErrorType
 where
  arrayType = NominalType "Array" [element]
  arrayOf t = NominalType "Array" [t]
  optionOf t = NominalType "Option" [t]

{-| `join` reads its elements as text. An open element type is judged once it
    settles, and is `Str` when nothing settles it. A `dynamic` element may hold text, which only
    the running program knows, so `join` itself decides there. -}
joinedElement :: Span -> Type -> Checker ()
joinedElement spanValue element = do
  resolved <- zonk element
  case resolved of
    NominalType "Str" [] -> pure ()
    NeverType -> pure ()
    ErrorType -> pure ()
    DynamicTypeValue _ -> pure ()
    ReferenceTypeValue _ inner -> joinedElement spanValue inner
    VariableType variable -> do
      number <- settleIntegerLiteral variable
      if number then refuse integerType else () <$ addWait JoinWait spanValue resolved
    _ -> refuse resolved
 where
  refuse held = report "E3121" spanValue
    ("join needs an array of Str, and this one holds " <> renderType held)
    (Just "turn each element into text first, as in values.map(fn(each) => each.toText()).join(\", \")")

{-| `null` lives behind the unsafe boundary: [[grammar/pudu]] permits it only in
    a foreign-interface expression, and it has no type until raw pointers exist.
    Outside a granting region the diagnostic names the region to open; inside
    one it names the slice that will give `null` a type, so a reader who did
    everything right still learns why it does not work yet. -}
nullLiteralType :: Span -> Checker Type
nullLiteralType spanValue = do
  granted <- useCapability NullCapability
  if granted
    then do
      report "E3024" spanValue "null has no type until raw pointers exist"
        (Just "the foreign-interface slice introduces the pointer type null inhabits")
      pure ErrorType
    else do
      report "E3024" spanValue "null is only available inside an unsafe region"
        (Just "open unsafe(null) { ... }; null is a foreign-interface value, not an ordinary one")
      pure ErrorType

{-| The method every value answers when its type declares none by that name:
    the value rendered as `display` renders it. A declared `toText` — a field,
    an implementation, or a bound's — is found first and wins. -}
textMember :: Text
textMember = "toText"

textMethodType :: Type
textMethodType = FunctionTypeValue False [] stringType

{-| A method reached through a bound: the receiver is a parameter, and the trait
    its declaration named supplies the member. When two or more bounds provide
    the same member, the call is ambiguous and receives `E3013` rather than
    silently picking the first trait. -}
rigidMethod :: Span -> Type -> Text -> Text -> Checker Type
rigidMethod spanValue receiver name member = do
  found <- methodScheme spanValue receiver member
  case found of
    Nothing | member == textMember -> pure textMethodType
    Nothing -> do
      report "E3005" spanValue (name <> " has no method " <> member)
        (Just "add a trait bound that declares the method")
      pure ErrorType
    Just scheme -> instantiate spanValue scheme >>= bindReceiver spanValue receiver

{-| A member that is not a field may be a method of the receiver's type. A
    method call binds the receiver as its first parameter, so the member itself
    has the method's type with that parameter already supplied. -}
methodType :: Span -> Type -> NominalId -> Text -> Checker Type
methodType spanValue receiver owner member = do
  let key = nominalKey owner <> "." <> member
  providers <- ambiguousProviders key
  named <- lookupName key
  -- A built-in type's key has no module in it, so a module imported under the
  -- type's own name (`import Std.Option as Option`) puts its functions at the
  -- very key a method would have. Only a declared method answers here.
  method <- if nominalModule owner == Nothing then isMethodKey key else pure True
  let found = if method then named else Nothing
  case (providers, found) of
    (_ : _, _) -> ambiguous spanValue owner member providers
    (_, Nothing)
      | member == textMember -> pure textMethodType
    (_, Nothing) -> do
      shown <- readableOwner owner
      report "E3005" spanValue (shown <> " has no field or method " <> member)
        (Just "check the name against the type declaration and its implementations")
      pure ErrorType
    (_, Just scheme) -> do
      methodProvider key >>= mapM_ (recordProvider spanValue)
      instantiated <- instantiate spanValue scheme
      bindReceiver spanValue receiver instantiated

{-| The type of one member of a tuple.

    A tuple's members have different types, so the position must be known when
    the type is decided. A computed index cannot be: the checker would have to
    pick one member's type and would then be wrong for every other index — which
    it was, silently, reporting `(Int, Str)[1]` as `Int` while the value was
    text. Requiring a literal is what makes the answer true. -}
tupleMemberType :: Span -> Maybe Integer -> [Type] -> Checker Type
tupleMemberType spanValue position members = case position of
  Nothing -> do
    report "E3027" spanValue "a tuple must be indexed by a literal position"
      ( Just
          ( "write the position directly, as in value[0]; a tuple's members have "
              <> "different types, so a computed index has no single type"
          )
      )
    pure ErrorType
  Just index
    | index < 0 || index >= fromIntegral (length members) -> do
        report "E3027" spanValue
          ( "a tuple of "
              <> Text.pack (show (length members))
              <> " has no member at position "
              <> Text.pack (show index)
          )
          (Just "index a tuple within its own length")
        pure ErrorType
    | otherwise -> pure (members !! fromInteger index)

{-| Two traits providing one member for one type is legal; choosing between
    them is not something the compiler may do quietly. The call site names the
    candidates and the qualified form that picks one. -}
ambiguous :: Span -> NominalId -> Text -> [NominalId] -> Checker Type
ambiguous spanValue owner member providers = do
  report "E3013" spanValue
    (member <> " is ambiguous for " <> nominalName owner)
    (Just ("call it qualified: " <> Text.intercalate " or " (map qualifiedForm providers)))
  pure ErrorType
 where
  qualifiedForm traitIdentity = nominalName traitIdentity <> "." <> member <> "(value)"

{-| The type one index into a value produces.

    A borrow is followed rather than rejected. Indexing reads through a
    reference in every language that has both, and requiring `(*items)[0]`
    would make every function that takes `&Array[T]` — which is every function
    that does not want to copy one — read worse than the version that copies.
    The borrow's own mutability is unchanged by reading through it. -}
elementType :: Span -> Maybe Integer -> Type -> Checker Type
elementType spanValue position targetType = do
  resolved <- zonk targetType
  case resolved of
    ErrorType -> pure ErrorType
    VariableType _ -> freshVariable
    ReferenceTypeValue _ referent -> elementType spanValue position referent
    NominalType "Str" [] -> pure charType
    NominalType "Array" [element] -> pure element
    TupleTypeValue members -> tupleMemberType spanValue position members
    _ -> do
      report "E3006" spanValue ("a " <> renderType resolved <> " cannot be indexed")
        (Just "index a string, an array, or a tuple, or implement Std.Index.Index for this type")
      pure ErrorType

{-| A parameter bounded by a trait with a static member may be called through
    (`A.decode(json)`), which reads no value to dispatch on. The types this
    reference chose for every parameter are kept, in the scheme's order, so the
    call can carry them. `Self` is a trait member's own receiver type and is
    settled by the owner the call names. -}
recordStaticSelection :: Span -> Scheme -> [(Text, Type)] -> Checker ()
recordStaticSelection spanValue scheme replacements = do
  static <- or <$> sequence
    [ isStaticTrait owner
    | (subject, bounds) <- schemeBounds scheme, subject /= "Self"
    , NominalType owner _ <- bounds ]
  when (static && all ((/= "Self") . fst) (schemeParams scheme)) $
    recordSelection spanValue (map snd replacements)
