{-| @Type.Formation.Module — forms types from type syntax -}
module Pudu.Type.Formation
  ( builtinTypeNames
  , collectDeclared
  , collectDeclaredFrom
  , collectUnit
  , declaredParameterType
  , formType
  , formTraitReference
  , formBoundType
  , formBoundFor
  , formOptionalType
  ) where

import qualified Data.List.NonEmpty as NonEmpty
import qualified Data.Text as Text
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Control.Monad (foldM, unless)
import qualified Data.Set as Set
import Pudu.Source (Span)
import Data.Text (Text)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameSegments, moduleNameText)
import Pudu.Lifecycle.Constants (attributeRedeclared, lifecycleAttributes, lifecycleModule)
import Pudu.Frontend.Syntax.Tree
  ( Attribute (..)
  , AttributeDeclarationValue (..)
  , Declaration (..)
  , Constraint (..)
  , Impl (..)
  , Parameter (..)
  , FieldDeclaration (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , TypeParam (..)
  , TypeSyntax (..)
  , Variant (..)
  , VariantPayload (..)
  )
import Pudu.Type.Env
  ( Checker
  , report
  , reportedAt
  , DeclaredTypes (..)
  , emptyDeclared
  , freshVariable
  )
import Pudu.Type.Value (NominalId (..), Type (..), canonicalNominal, nominalKey, restrictedBy)
import Pudu.Type.Formation.Order (formationOrder)
import Pudu.Type.Formation.Shell (addShell, locallyDeclared, paramEntries)
import Pudu.Type.Formation.Builtin
  ( builtinAliases, builtinOwnedVariants, builtinOwners, builtinTypeNames, builtinVariants )
import Pudu.Type.Implementation (ImplementationRule (..))
import Pudu.Type.Substitute (substituteRigid)

{-| The attribute marking a sum type whose constructors take only functions
    named at module level. -}
staticFunctionAttribute :: Text
staticFunctionAttribute = "static_function"

isStaticFunction :: Located Attribute -> Bool
isStaticFunction (Located _ attribute) = locatedValue (attributeName attribute) == staticFunctionAttribute

{-| Form a type from its syntax. Names that were declared as generic parameters
    become rigid; every other name is nominal, and an alias expands
    transparently as [[architecture/SEMANTICS]] requires. -}
formType :: DeclaredTypes -> [(Text, Int)] -> Located TypeSyntax -> Checker Type
formType = formTypeWith True

{-| Form a type in a position where a trait name is what is meant: the head of
    an `impl`, or a bound. Nothing is rejected here. -}
formTraitReference :: DeclaredTypes -> [(Text, Int)] -> Located TypeSyntax -> Checker Type
formTraitReference = formTypeWith False

{-| Preserve resolved bound applications using ordinary canonical formation.
    Signature installation is pure; diagnostics belong to checked formation. -}
formBoundType :: DeclaredTypes -> [(Text, Int)] -> Located TypeSyntax -> Type
formBoundType declared rigid (Located _ syntax) = case syntax of
  NamedType path [] | Just kind <- lookup (moduleNameText path) rigid, kind > 0 -> RigidType (moduleNameText path)
  NamedType path arguments -> formNamed declared rigid path (map form arguments)
  ReferenceType mutable held -> ReferenceTypeValue mutable (form held)
  TupleType members -> TupleTypeValue (map form members)
  FunctionType async inputs result -> FunctionTypeValue async (map form inputs) (form result)
  UnsafeType capabilities held -> restrictedBy (Just (map locatedValue capabilities)) (form held)
  DynamicType path -> DynamicTypeValue
    (Map.findWithDefault (NominalId Nothing (moduleNameText path)) (moduleNameText path) (declaredNames declared))
  UnitType -> UnitTypeValue
  InvalidType -> ErrorType
  TemplateType _ -> ErrorType
 where
  form = formBoundType declared rigid

{-| Constructor bounds may omit their single same-kind constructor argument. -}
formBoundFor :: DeclaredTypes -> [(Text, Int)] -> Text -> Located TypeSyntax -> Type
formBoundFor declared rigid subject written = case formBoundType declared rigid written of
  NominalType owner []
    | Just kind <- lookup subject rigid, kind > 0
    , Map.lookup owner (declaredKinds declared) == Just [kind] ->
        NominalType owner [RigidType subject]
  formed -> formed

formTypeWith :: Bool -> DeclaredTypes -> [(Text, Int)] -> Located TypeSyntax -> Checker Type
formTypeWith valuePosition declared rigid (Located typeSpan syntax) = case syntax of
  {-| `dynamic Shape` is some value implementing `Shape`. Only a trait can stand
      here: `dynamic Circle` would be a dynamic type over a set with one member,
      which is `Circle` written the long way. -}
  DynamicType path -> case Map.lookup (moduleNameText path) (declaredNames declared) of
    Just identity
      | Set.member identity (declaredTraitNames declared) -> pure (DynamicTypeValue identity)
    Just _ -> do
      reportOnce typeSpan "E3031"
        (moduleNameText path <> " is not a trait, so dynamic cannot name it")
        "dynamic names a trait; write the type itself if you meant one type"
      pure ErrorType
    Nothing -> do
      reportOnce typeSpan "E3031" ("dynamic names no trait called " <> moduleNameText path)
        "declare the trait, import it, or check the spelling"
      pure ErrorType
  NamedType path arguments -> do
    let identity = namedIdentity declared path
        argumentKinds = Map.findWithDefault [] identity (declaredKinds declared)
        formArgument (kind, written@(Located _ argument)) = case argument of
          NamedType parameter []
            | kind > 0, Just arity <- lookup (moduleNameText parameter) rigid, arity > 0 ->
                pure (RigidType (moduleNameText parameter))
          _ -> formTypeWith True declared rigid written
    formed <- mapM formArgument (zip (argumentKinds <> repeat 0) arguments)
    refused <-
      if valuePosition then rejectTraitAsType declared typeSpan path else pure False
    unknown <- rejectUnknownQualifiedType declared typeSpan path
    applied <- rejectAppliedParameter rigid typeSpan path formed
    if refused || unknown || applied
      then pure ErrorType
      else pure (formNamed declared rigid path formed)
  ReferenceType mutable target ->
    ReferenceTypeValue mutable <$> formTypeWith valuePosition declared rigid target
  TupleType members ->
    TupleTypeValue <$> mapM (formTypeWith valuePosition declared rigid) members
  {-| What a function requires of its caller travels with its type, so a
      parameter can accept one and a variable can hold one without the
      requirement being lost on the way. -}
  UnsafeType capabilities target ->
    restrictedBy (Just (map locatedValue capabilities)) <$> formType declared rigid target
  FunctionType asynchronous inputs result ->
    FunctionTypeValue asynchronous
      <$> mapM (formTypeWith valuePosition declared rigid) inputs
      <*> formTypeWith valuePosition declared rigid result
  UnitType -> pure UnitTypeValue
  InvalidType -> pure ErrorType
  TemplateType _ -> pure ErrorType

{-| A type parameter stands for a type, not for a type constructor, so it
    cannot be applied to arguments.

    Left unreported, the arguments were formed and then dropped: `F[Int]` and
    `F[Str]` both became `F`, so a signature could promise one and deliver the
    other and the two would unify. The reader was told nothing about a type the
    checker had not understood.

    The help names the two things a reader writing this means. Usually they want
    a generic type they can name — `Option[Int]` — and sometimes they want the
    argument to be a parameter of its own, which is a second parameter rather
    than an application of the first. -}
rejectAppliedParameter :: [(Text, Int)] -> Span -> ModuleName -> [Type] -> Checker Bool
rejectAppliedParameter rigid typeSpan path arguments
  | not unqualified = pure False
  | otherwise = case lookup name rigid of
      Nothing -> pure False
      Just arity
        | arity == length arguments -> pure False
        | arity == 0 -> do
            reportOnce typeSpan "E3038"
              (name <> " is a type parameter, so it cannot be given type arguments")
              ( "name the type you mean, as in Option[Int], or declare the parameter to "
                  <> "take one — fn f[" <> name <> "[_], A](value: " <> name <> "[A])"
              )
            pure True
        | otherwise -> do
            reportOnce typeSpan "E3038"
              ( name <> " takes " <> plural arity <> ", and was given "
                  <> Text.pack (show (length arguments))
              )
              "give the parameter exactly the arguments its declaration takes"
            pure True
 where
  pathText = moduleNameText path
  name = lastSegment path
  unqualified = pathText == name

{-| A trait names behaviour, not a value, and cannot stand where a type does.

    Left unreported, `fn draw(shape: Shape)` formed a nominal type that happened
    to share the trait's name, and the first value passed to it failed against
    that phantom: "expected Shape, found Circle". The reader is told the wrong
    thing about the wrong line — the mistake is in the signature, not the call.

    The help names the two forms that do work, because a reader writing this has
    a real intent and both of them serve it: a bounded parameter when one type
    is meant, and a sum when several are. -}
rejectTraitAsType :: DeclaredTypes -> Span -> ModuleName -> Checker Bool
rejectTraitAsType declared typeSpan path = case Map.lookup pathText (declaredNames declared) of
  Just identity
    | Set.member identity (declaredTraitNames declared) -> do
        reportOnce typeSpan "E3030"
          (pathText <> " is a trait, so it cannot be written as a type")
          ( "write dynamic " <> pathText <> " for a value whose type is not known here, "
              <> "or bound a type parameter by it — fn draw[T: " <> pathText <> "](shape: &T)"
          )
        pure True
  _ -> pure False
 where
  pathText = moduleNameText path

{-| A module cannot lend its name to a type it does not declare.

    Only the head of a type path is resolved, because a later segment selects
    through a module and that needs types to decide. Nothing decided them: an
    unfound qualified name became a nominal type of its own, named after what
    was written, so `M.Map[Str, Tally]` was a different type from
    `Map[Str, Tally]` and the reader was told "expected M.Map[Str, Tally], found
    Map[a, b]" — two names that read alike, about a type that never existed, at
    a line that was not the mistake.

    Judged only for a qualifier whose module was actually read. A qualifier that
    is not one of those is a module nothing could be known about, and an earlier
    attempt that skipped this distinction reported correct code — a type a
    module really declares looks exactly like one it does not when its interface
    was never available.

    This is the same mistake `E3033` reports for a value, and told apart the
    same way: a name that stands on its own is one the reader reached for
    through a module that does not have it — `Map` is built in, so it is written
    without a qualifier. -}
rejectUnknownQualifiedType :: DeclaredTypes -> Span -> ModuleName -> Checker Bool
rejectUnknownQualifiedType declared typeSpan path
  | unqualified = pure False
  | not (Set.member owner (declaredQualifiers declared)) = pure False
  | known pathText = pure False
  | otherwise = do
      reportOnce typeSpan "E3035"
        (owner <> " declares no type " <> name)
        ( if known name || name `elem` builtinTypeNames
            then name <> " stands on its own; write it without " <> owner <> "."
            else "check the spelling against what " <> owner <> " declares"
        )
      pure True
 where
  segments = NonEmpty.toList (moduleNameSegments path)
  pathText = moduleNameText path
  name = NonEmpty.last (moduleNameSegments path)
  owner = Text.intercalate "." (init segments)
  unqualified = pathText == name
  known key =
    Map.member key (declaredNames declared) || Map.member key (declaredAliases declared)

{-| Report a formation diagnostic at most once for a given span.

    A signature is formed both when it is declared and when its body is checked
    against it, and one mistake written in one signature is one mistake. -}
reportOnce :: Span -> Text -> Text -> Text -> Checker ()
reportOnce typeSpan code message help = do
  seen <- reportedAt typeSpan code
  unless seen (report code typeSpan message (Just help))

{-| "1 type argument" rather than "1 type arguments", because a diagnostic a
    reader trusts does not misspell the thing it is reporting. -}
plural :: Int -> Text
plural count
  | count == 1 = "1 type argument"
  | otherwise = Text.pack (show count) <> " type arguments"

formNamed :: DeclaredTypes -> [(Text, Int)] -> ModuleName -> [Type] -> Type
formNamed declared rigid path arguments
  | unqualified, Just arity <- lookup name rigid =
      if arity == 0 then RigidType name else AppliedType (RigidType name) arguments
  | unqualified && name == "Never" = NeverType
  {-| An alias is a synonym, so writing it is writing what it stands for. A
      generic one substitutes its arguments: `type Boxed[T] = Option[T]` used as
      `Boxed[Int]` is `Option[Int]`, and before this it was a nominal type of
      its own that unified with nothing. An argument count that does not match
      is left nominal, so the mismatch is reported where the name is used
      rather than silently half-applied. -}
  | otherwise = case aliasFor of
      Just (parameters, aliased)
        | length parameters == length arguments ->
            expandAlias (zip parameters arguments) aliased
      _ -> NominalType identity arguments
 where
  identity = namedIdentity declared path
  {-| Alias facts belong to declarations, not spellings. A graph can carry a
      callback alias called Listener beside Std.Net's record of that name;
      only the identity this scope resolved may supply an expansion. -}
  aliasFor = Map.lookup (nominalKey identity) (declaredAliases declared)
  pathText = moduleNameText path
  name = lastSegment path
  unqualified = pathText == name

{-| The declaration a written path names. A qualified path no scope binds is
    the canonical `Module.Type` spelling generated code uses for a type its
    module never imported, so it names that module's declaration. -}
namedIdentity :: DeclaredTypes -> ModuleName -> NominalId
namedIdentity declared path@(ModuleName segments) =
  Map.findWithDefault fallback (moduleNameText path) (declaredNames declared)
 where
  fallback = case NonEmpty.nonEmpty (NonEmpty.init segments) of
    Just owner -> canonicalNominal (ModuleName owner) (NonEmpty.last segments)
    Nothing -> NominalId Nothing (moduleNameText path)

{-| Replace an alias's parameters with the arguments it was written with.

    Only the parameter names the alias declared are replaced, so a rigid name
    from the surrounding declaration keeps its own meaning. -}
expandAlias :: [(Text, Type)] -> Type -> Type
expandAlias = substituteRigid

{-| An absent annotation becomes a fresh inference variable, which is how a
    private binding or parameter participates in local inference. -}
{-| A parameter's declared type, or a fresh variable when it has none. -}
declaredParameterType :: DeclaredTypes -> [(Text, Int)] -> Located Parameter -> Checker Type
declaredParameterType declared rigid (Located _ parameter) =
  formOptionalType declared rigid (parameterType parameter)

formOptionalType :: DeclaredTypes -> [(Text, Int)] -> Maybe (Located TypeSyntax) -> Checker Type
formOptionalType declared rigid annotation = case annotation of
  Nothing -> freshVariable
  Just syntax -> formType declared rigid syntax

lastSegment :: ModuleName -> Text
lastSegment (ModuleName segments) = NonEmpty.last segments

{-| Collect what every type declaration contributes before any body is checked,
    so a declaration may refer to one that appears later in the file. -}
collectDeclared :: ModuleName -> [Located Declaration] -> Checker DeclaredTypes
collectDeclared = collectDeclaredFrom emptyDeclared

collectDeclaredFrom :: DeclaredTypes -> ModuleName -> [Located Declaration] -> Checker DeclaredTypes
collectDeclaredFrom initial owner declarations = do
  let shells =
        (foldr (addShell owner) initial declarations)
          { declaredVariants = builtinVariants
              <> declaredVariants initial
          , declaredOwnedVariants = builtinOwnedVariants
              <> declaredOwnedVariants initial
          , declaredOwners = builtinOwners <> declaredOwners initial
          , declaredAliases =
              Map.withoutKeys (builtinAliases <> declaredAliases initial) (locallyDeclared declarations)
          }
  collected <- foldCollect owner shells (formationOrder owner declarations)
  foldM (declareAttribute owner) collected [located | located@(Located _ (AttributeDeclaration _)) <- declarations]

{-| The declarations of the module being checked over those of everything it
    loads, with the attributes that module declares itself told apart. -}
collectUnit :: DeclaredTypes -> ModuleName -> [Located Declaration] -> Checker DeclaredTypes
collectUnit imported owner declarations = do
  declared <- collectDeclaredFrom imported owner declarations
  pure declared{declaredOwnAttributes = Map.mapMaybe (Map.lookup owner) (declaredAttributes declared)}

{-| Adds one attribute declaration. An attribute belongs to the module that
    declares it, so two modules may each declare `@name` with arguments of their
    own, while one module declares it once. E3106 for a second declaration in a
    module and for a lifecycle name declared outside `Std.Lifecycle`. -}
declareAttribute :: ModuleName -> DeclaredTypes -> Located Declaration -> Checker DeclaredTypes
declareAttribute owner declared (Located _ declaration) = case declaration of
  AttributeDeclaration value -> do
    let Located at name = attributeDeclarationName value
        kinds = map locatedValue (attributeDeclarationParameters value)
    case Map.lookup owner =<< Map.lookup name (declaredAttributes declared) of
      _ | Set.member name lifecycleAttributes && owner /= lifecycleModule -> do
        report attributeRedeclared at ("attribute @" <> name <> " is declared by " <> moduleNameText lifecycleModule)
          (Just "choose another name; lifecycle attributes are declared once, in Std.Lifecycle")
        pure declared
      Just earlier | earlier /= kinds -> do
        report attributeRedeclared at ("attribute @" <> name <> " is already declared with other arguments")
          (Just "declare each attribute once in a module")
        pure declared
      _ -> pure declared
        { declaredAttributes =
            Map.insertWith Map.union name (Map.singleton owner kinds) (declaredAttributes declared)
        }
  _ -> pure declared

foldCollect ::ModuleName -> DeclaredTypes -> [Located Declaration] -> Checker DeclaredTypes
foldCollect owner declared declarations = case declarations of
  [] -> pure declared
  first : rest -> do
    extended <- collectOne owner declared first
    foldCollect owner extended rest

{-| Preserve complete implementation heads and conditional evidence; canonical
    owners index candidates, while proof decides each concrete application. -}
recordImpl :: DeclaredTypes -> Impl -> Checker DeclaredTypes
recordImpl declared value = do
  let rigid = [(locatedValue (typeParamName param), typeParamArity param)
        | Located _ param <- implTypeParams value]
      requirements =
        [(locatedValue (typeParamName param), bound)
        | Located _ param <- implTypeParams value, bound <- typeParamBounds param]
        <> [(locatedValue (constraintSubject constraint), bound)
        | Located _ constraint <- implConstraints value, bound <- constraintBounds constraint]
  target <- formType declared rigid (implTarget value)
  trait <- formTraitReference declared rigid (implTrait value)
  let conditions = [(RigidType subject, formBoundFor declared rigid subject written)
        | (subject, written) <- requirements]
      rule = ImplementationRule rigid target trait conditions
  pure $ case (identityOf target, identityOf trait) of
    (Just owner, Just traitIdentity) ->
      declared
        { declaredImpls =
            Map.insertWith (<>) (owner, traitIdentity) [rule] (declaredImpls declared)
        }
    _ -> declared
 where
  identityOf formed = case formed of
    NominalType identity _ -> Just identity
    _ -> Nothing

collectOne :: ModuleName -> DeclaredTypes -> Located Declaration -> Checker DeclaredTypes
collectOne owner declared (Located _ declaration) = case declaration of
  ImplDeclaration value -> recordImpl declared value
  TypeDeclaration value -> do
    let name = locatedValue (typeName value)
        identity = Map.findWithDefault (NominalId Nothing name) name (declaredNames declared)
        rigid = paramEntries value
    case locatedValue (typeDefinition value) of
      RecordDefinition fields -> do
        formed <- mapM (formField declared rigid) fields
        let mutable =
              [ (identity, locatedValue (fieldName field))
              | Located _ field <- fields
              , fieldMutable field
              ]
        pure
          declared
            { declaredFields = Map.insert identity formed (declaredFields declared)
            , declaredMutableFields =
                foldr Set.insert (declaredMutableFields declared) mutable
            }
      SumDefinition variants -> do
        entries <- mapM (formVariant declared rigid identity) variants
        let named =
              [ ((identity, variantName'), fieldNames)
              | (variantName', _, Just fieldNames) <- entries
              ]
            payloads = [(variantName', shape) | (variantName', shape, _) <- entries]
        pure
          declared
            { declaredVariants = insertAll payloads (declaredVariants declared)
            , declaredOwnedVariants =
                foldr
                  (\(variantName', shape) -> Map.insert (identity, variantName') shape)
                  (declaredOwnedVariants declared)
                  payloads
            , declaredVariantFields =
                foldr (\(key, value') acc -> Map.insert key value' acc)
                  (declaredVariantFields declared) named
            , declaredOwners = Map.insert identity (map fst payloads) (declaredOwners declared)
            , declaredStaticFunctions =
                if any isStaticFunction (typeAttributes value)
                  then Set.insert identity (declaredStaticFunctions declared)
                  else declaredStaticFunctions declared
            }
      AliasDefinition aliased -> do
        {-| The alias body is formed with its own parameters rigid, so they can
            be found and replaced when the alias is written with arguments. -}
        let declaredParams =
              [ (locatedValue (typeParamName param), typeParamArity param)
              | Located _ param <- typeTypeParams value
              ]
            parameters = map fst declaredParams
        formed <- formType declared (declaredParams <> rigid) aliased
        let entry = (parameters, formed)
        pure
          declared
            { declaredAliases =
                Map.insert (moduleNameText owner <> "." <> name) entry
                  (Map.insert name entry (declaredAliases declared))
            }
      ExtendedRecordDefinition _ _ -> pure declared
      RefinedDefinition _ _ -> pure declared
      InvalidDefinition -> pure declared
  _ -> pure declared

formField :: DeclaredTypes -> [(Text, Int)] -> Located FieldDeclaration -> Checker (Text, Type)
formField declared rigid (Located _ field) = do
  formed <- formType declared rigid (fieldType field)
  pure (locatedValue (fieldName field), formed)

{-| A variant is recorded under its own name together with the type it belongs
    to, which is how a constructor call and a pattern both find its payload.

    A variant written with field names carries the same positional payload as
    one written with types alone; the names come back alongside it so a
    construction and a pattern may say which element they mean. -}
formVariant
  :: DeclaredTypes
  -> [(Text, Int)]
  -> NominalId
  -> Located Variant
  -> Checker (Text, (NominalId, [Text], [Type]), Maybe [Text])
formVariant declared rigid owner (Located _ variant) = do
  (payload, names) <- case variantPayload variant of
    UnitPayload -> pure ([], Nothing)
    TuplePayload members -> do
      formed <- mapM (formType declared rigid) members
      pure (formed, Nothing)
    RecordPayload fields -> do
      formed <- mapM (formField declared rigid) fields
      pure (map snd formed, Just (map fst formed))
  pure (locatedValue (variantName variant), (owner, map fst rigid, payload), names)

insertAll
  :: [(Text, (NominalId, [Text], [Type]))]
  -> Map Text (NominalId, [Text], [Type])
  -> Map Text (NominalId, [Text], [Type])
insertAll entries existing = foldr (\(key, value) acc -> Map.insert key value acc) existing entries
