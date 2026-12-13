{-| @Type.Check.Pattern.Module — checks patterns against the type they match -}
module Pudu.Type.Check.Pattern
  ( bindPattern
  , canonicalVariant
  , variantForPath
  , namedVariantShapeFor
  , qualifiedVariantType
  , freshFor
  , recordFieldsFor
  , substituteRigid
  ) where

import qualified Data.List.NonEmpty as NonEmpty
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText)
import Pudu.Frontend.Syntax.Pattern (patternBindings)
import Pudu.Frontend.Syntax.Tree (ArrayRest (..), Expression, FieldPattern (..), Pattern (..))
import Pudu.Source (Span)
import Pudu.Type.Check.Rule (countText, literalType, localValueHead, namedVariantAsValue)
import Pudu.Type.Check.Safety (dottedName)
import Pudu.Type.Env
  ( Checker
  , DeclaredTypes (..)
  , bindName
  , recordExpression
  , inTypeScopeWith
  , freshVariable
  , lookupField
  , lookupTypeParams
  , lookupName
  , qualifiesSomething
  , lookupVariant
  , lookupVariantFields
  , lookupVariantIn
  , report
  , recordOwner
  , recordVariantOwner
  , recordPatternTest
  )
import Pudu.Type.Unify (unify, zonk)
import Pudu.Type.Substitute (substituteRigid)
import Pudu.Type.Value (NominalId (..), Scheme (..), Type (..), monotype, nominalKey)

{-| The variant a pattern names, found the way an expression finds one.

    The name is resolved through the scope first, exactly as it would be in
    expression position, and only then is its shape looked up under the type
    that owns it. Resolving by bare name against a table holding every loaded
    module's variants made a pattern mean whichever module was loaded last: two
    modules may each declare a `Text`, and the one a pattern matched was not a
    property of the module being checked. Falling back to the bare name keeps
    a variant whose name is not separately bound — a wired-in one reached
    without an import — working as before. -}
variantForPath
  :: DeclaredTypes -> ModuleName -> Text -> Checker (Maybe (NominalId, [Text], [Type]))
variantForPath declared path name = do
  let segments = NonEmpty.toList (moduleNameSegments path)
      written = moduleNameText path
      qualifier = Text.intercalate "." (init segments)
  bound <- lookupName written
  case bound >>= ownerOfScheme of
    Just owner -> lookupVariantIn owner name
    Nothing -> case init segments of
      [] -> lookupVariant name
      _ -> case Map.lookup qualifier (declaredNames declared) of
        Just owner -> lookupVariantIn owner name
        Nothing -> pure Nothing

{-| Diagnose the tail resolution deliberately leaves for typing.

    A dotted constructor either names a value exported beneath a module
    qualifier or a variant owned by a known type. Once the writer supplied that
    qualifier, falling back to a bare variant would discard their choice and
    make the program depend on unrelated loaded declarations. -}
reportUnknownQualifiedConstructor :: DeclaredTypes -> Span -> ModuleName -> Checker Bool
reportUnknownQualifiedConstructor declared patternSpan path =
  case init (NonEmpty.toList (moduleNameSegments path)) of
    [] -> pure False
    _ | Map.member (moduleNameText path) (declaredNames declared) -> pure False
    qualifierSegments -> do
      let qualifier = Text.intercalate "." qualifierSegments
          name = NonEmpty.last (moduleNameSegments path)
      case Map.lookup qualifier (declaredNames declared) of
        Just _ ->
          True <$ report "E3034" patternSpan (qualifier <> " has no " <> name)
            (Just "check the variant name against the type declaration")
        Nothing -> do
          ownsMembers <- qualifiesSomething qualifier
          if Set.member qualifier (declaredQualifiers declared) || ownsMembers
            then
              True <$ report "E3033" patternSpan (qualifier <> " exports no " <> name)
                (Just ("check the spelling against " <> qualifier))
            else pure False

{-| The type a constructor answers with: the type itself for a variant with no
    payload, and the result for one that takes a payload. -}
ownerOfScheme :: Scheme -> Maybe NominalId
ownerOfScheme scheme = case schemeType scheme of
  NominalType owner _ -> Just owner
  FunctionTypeValue _ _ (NominalType owner _) -> Just owner
  _ -> Nothing

{-| Check a pattern against the type it matches, binding the names it
    introduces at the types their positions imply. -}
bindPattern :: DeclaredTypes -> [(Text, Int)] -> Located Pattern -> Type -> Checker ()
bindPattern declared rigid (Located patternSpan pattern') subjectType = case pattern' of
  WildcardPattern -> pure ()
  BindingPattern name -> do
    recordExpression (locatedSpan name) subjectType
    bindName (locatedValue name) (monotype subjectType)
  LiteralPattern literal -> do
    literalTypeValue <- literalType patternSpan literal
    _ <- unify patternSpan subjectType literalTypeValue
    pure ()
  RangePattern lower _ upper -> do
    lowerType <- literalType patternSpan lower
    upperType <- literalType patternSpan upper
    _ <- unify patternSpan subjectType lowerType
    _ <- unify patternSpan subjectType upperType
    pure ()
  TuplePattern [] -> do
    _ <- unify patternSpan subjectType UnitTypeValue
    pure ()
  TuplePattern members -> do
    memberTypes <- mapM (const freshVariable) members
    _ <- unify patternSpan subjectType (TupleTypeValue memberTypes)
    sequence_ (zipWith (bindPattern declared rigid) members memberTypes)
  {-| Every element of a sequence has the one element type, and the rest holds
      a sequence of the same. A tuple is not admitted here: its members may
      differ, and a pattern that bound them all at one type would be claiming
      something the tuple does not say. -}
  ArrayPattern prefix rest suffix -> do
    element <- freshVariable
    _ <- unify patternSpan subjectType (NominalType "Array" [element])
    mapM_ (\part -> bindPattern declared rigid part element) (prefix <> suffix)
    case rest of
      Just (BoundRest name) ->
        bindName (locatedValue name) (monotype (NominalType "Array" [element]))
      _ -> pure ()
  ConstructorPattern path arguments -> do
    let name = NonEmpty.last (moduleNameSegments path)
    variant <- variantForPath declared path name
    {-| A variant that named its payload is matched by naming it, for the
        reason it is built that way: one spelling reaches the value, so the
        other can only ever fail to match. -}
    named <- case variant of
      Just (owner, _, _) -> lookupVariantFields owner name
      Nothing -> pure Nothing
    case named of
      Just names ->
            report "E3034" patternSpan (name <> " names its payload")
              ( Just
                  ( "write case " <> name <> "{" <> Text.intercalate ", " names
                      <> "} rather than matching it by position"
                  )
              )
      _ -> pure ()
    case variant of
      Nothing -> do
        _ <- reportUnknownQualifiedConstructor declared patternSpan path
        mapM_ (\argument -> bindPattern declared rigid argument ErrorType) arguments
      Just (owner, ownerParams, declaredPayload) -> do
        recordOwner patternSpan owner
        replacements <- freshFor ownerParams
        let ownerType = NominalType owner (map snd replacements)
            payload = map (substituteRigid replacements) declaredPayload
        _ <- unify patternSpan subjectType ownerType
        if length payload == length arguments
          then sequence_ (zipWith (bindPattern declared rigid) arguments payload)
          else do
            report "E3009" patternSpan
              (name <> " carries " <> countText (length payload))
              (Just "match one pattern per declared payload element")
            mapM_ (\argument -> bindPattern declared rigid argument ErrorType) arguments
  RecordPattern path fields _ -> do
    variantShape <- namedVariantShapeFor declared path
    case variantShape of
      Just (owner, ownerParams, declaredShape) -> do
        recordPatternTest patternSpan
        case path of
          Just written -> recordVariantOwner patternSpan owner
            (NonEmpty.last (moduleNameSegments written)) []
          Nothing -> pure ()
        replacements <- freshFor ownerParams
        let ownerType = NominalType owner (map snd replacements)
            expected =
              [ (fieldName, substituteRigid replacements fieldType)
              | (fieldName, fieldType) <- declaredShape
              ]
        _ <- unify patternSpan subjectType ownerType
        mapM_ (bindFieldPattern declared rigid expected) fields
      Nothing -> do
        reported <- case path of
          Just constructorPath ->
            reportUnknownQualifiedConstructor declared patternSpan constructorPath
          Nothing -> pure False
        if reported
          then do
            let errorFields =
                  [ (locatedValue (fieldPatternName (locatedValue field)), ErrorType)
                  | field <- fields
                  ]
            mapM_ (bindFieldPattern declared rigid errorFields) fields
          else do
            declaredFieldTypes <- checkedRecordFields declared patternSpan path subjectType
            mapM_ (bindFieldPattern declared rigid declaredFieldTypes) fields
  AlternativePattern [] -> pure ()
  AlternativePattern (first : rest) -> do
    bindPattern declared rigid first subjectType
    let names = map locatedValue (patternBindings first)
    expected <- traverse lookupName names
    mapM_ (checkAlternative names expected) rest
   where
    checkAlternative names expected alternative = do
      found <- inTypeScopeWith $ do
        bindPattern declared rigid alternative subjectType
        traverse lookupName names
      sequence_ [ () <$ unify (locatedSpan alternative) (schemeType left) (schemeType right)
                | (Just left, Just right) <- zip expected found ]
  InvalidPattern -> pure ()

{-| A named record pattern checks the declaration it names, including through
    a dynamic view; its fields use that same instantiated owner. -}
checkedRecordFields :: DeclaredTypes -> Span -> Maybe ModuleName -> Type -> Checker [(Text, Type)]
checkedRecordFields declared at path subjectType =
  case path >>= \written -> Map.lookup (moduleNameText written) (declaredNames declared) of
    Just owner -> do
      fields <- lookupField owner
      case fields of
        Just _ -> do
          resolved <- throughReferences <$> zonk subjectType
          parameters <- maybe [] id <$> lookupTypeParams owner
          replacements <- freshFor parameters
          let ownerType = NominalType owner (map snd replacements)
          _ <- unify at resolved ownerType
          recordOwner at owner
          case resolved of
            DynamicTypeValue _ -> recordPatternTest at
            _ -> pure ()
          recordFieldsFor declared path ownerType
        Nothing -> recordFieldsFor declared path subjectType
    Nothing -> recordFieldsFor declared path subjectType

{-| A generic sum is instantiated at every pattern, so matching `Wrap(1)` gives
    the payload `Int` rather than the declaration's rigid parameter. -}
freshFor :: [Text] -> Checker [(Text, Type)]
freshFor = mapM (\name -> (,) name <$> freshVariable)

{-| A record's declared field types, with the type's own parameters replaced by
    the arguments the subject carries.

    A generic record is instantiated wherever it is matched, exactly as a
    generic sum already was: matching a `Boxed[Int]` gives the field `Int`
    rather than the declaration's rigid parameter. -}
recordFieldsFor :: DeclaredTypes -> Maybe ModuleName -> Type -> Checker [(Text, Type)]
recordFieldsFor declared path subjectType = do
  resolved <- zonk subjectType
  let subjectArguments = case throughReferences resolved of
        NominalType _ arguments -> arguments
        _ -> []
      name = case path of
        Just modulePath -> Map.lookup (moduleNameText modulePath) (declaredNames declared)
        Nothing -> case throughReferences resolved of
          NominalType nominal _ -> Just nominal
          _ -> Nothing
  case name of
    Nothing -> pure []
    Just found -> do
      fields <- maybe [] id <$> lookupField found
      parameters <- maybe [] id <$> lookupTypeParams found
      replacements <-
        if length parameters == length subjectArguments
          then pure (zip parameters subjectArguments)
          else freshFor parameters
      pure [(fieldName, substituteRigid replacements fieldType) | (fieldName, fieldType) <- fields]

{-| The payload a variant named, when the pattern's path names such a variant.

    A record pattern reaches a sum only this way: `case Circle{r}` names one
    variant of the type, so the subject is that variant's owner and the fields
    stand for its payload. A record type's own pattern has no variant to find
    and takes the other path. -}
namedVariantShapeFor
  :: DeclaredTypes -> Maybe ModuleName -> Checker (Maybe (NominalId, [Text], [(Text, Type)]))
namedVariantShapeFor declared path = case path of
  Nothing -> pure Nothing
  Just modulePath -> do
    let name = NonEmpty.last (moduleNameSegments modulePath)
    variant <- variantForPath declared modulePath name
    case variant of
      Nothing -> pure Nothing
      Just (owner, ownerParams, payload) -> do
        fieldNames <- lookupVariantFields owner name
        pure $ case fieldNames of
          Just names | length names == length payload -> Just (owner, ownerParams, zip names payload)
          _ -> Nothing

throughReferences :: Type -> Type
throughReferences typeValue = case typeValue of
  ReferenceTypeValue _ target -> throughReferences target
  other -> other

bindFieldPattern
  :: DeclaredTypes -> [(Text, Int)] -> [(Text, Type)] -> Located FieldPattern -> Checker ()
bindFieldPattern declared rigid expected (Located fieldSpan field) = do
  let name = locatedValue (fieldPatternName field)
      fieldType = maybe ErrorType id (lookup name expected)
  case lookup name expected of
    Just _ -> pure ()
    Nothing ->
      report "E3005" fieldSpan ("no declared field " <> name)
        (Just "check the field name against the type declaration")
  case fieldPatternValue field of
    Just nested -> bindPattern declared rigid nested fieldType
    Nothing -> do
      recordExpression (locatedSpan (fieldPatternName field)) fieldType
      bindName name (monotype fieldType)

{-| A generated construction names a variant through its canonical owner,
    `Module.Type.Variant`, which its defining module need not import. Typed
    exactly as the constructor bound in the owner's module: the owner applied
    to fresh parameters, behind a function of the payload when it has one. -}
canonicalVariant :: DeclaredTypes -> Span -> ModuleName -> Checker (Maybe Type)
canonicalVariant declared at path = do
  variant <- variantForPath declared path (NonEmpty.last (moduleNameSegments path))
  case variant of
    Nothing -> pure Nothing
    Just (owner, ownerParams, declaredPayload) -> do
      recordVariantOwner at owner (NonEmpty.last (moduleNameSegments path)) []
      replacements <- freshFor ownerParams
      let ownerType = NominalType owner (map snd replacements)
          payload = map (substituteRigid replacements) declaredPayload
      pure (Just (if null payload then ownerType else FunctionTypeValue False payload ownerType))

{-| Resolve the complete visible constructor path before its intermediate type
    owner is treated as a value. A local head keeps ordinary member semantics. -}
qualifiedVariantType :: DeclaredTypes -> Span -> Expression -> Checker (Maybe Type)
qualifiedVariantType declared spanValue expression = do
  local <- localValueHead expression
  case (local, dottedName expression) of
    (False, Just written) -> case NonEmpty.nonEmpty (Text.splitOn "." written) of
      Just names@(_ NonEmpty.:| (_ : _)) -> do
        let owner = Text.intercalate "." (NonEmpty.init names)
            member = NonEmpty.last names
            sumOwner = Map.lookup owner (declaredNames declared)
        case sumOwner of
          Just identity | Map.member identity (declaredOwners declared) -> do
            variant <- canonicalVariant declared spanValue (ModuleName names)
            case variant of
              Just value -> do
                refused <- namedVariantAsValue spanValue member value
                pure (Just (maybe value id refused))
              Nothing -> do
                binding <- lookupName written
                canonical <- lookupName (nominalKey identity <> "." <> member)
                -- Built-in misses retain the namespace diagnostic's module-import guidance.
                if binding /= Nothing || canonical /= Nothing || nominalModule identity == Nothing
                  then pure Nothing
                  else do
                    report "E3034" spanValue (owner <> " has no " <> member)
                      (Just "check the variant name against the type declaration")
                    pure (Just ErrorType)
          _ -> pure Nothing
      _ -> pure Nothing
    _ -> pure Nothing
