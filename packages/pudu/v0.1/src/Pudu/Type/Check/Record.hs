{-| @Type.Check.Record — constructing a record, and a variant that names its
    payload.

    A field's value is an expression and an expression may be a record
    construction, so one of the two directions has to be an argument rather than
    an import. This is that direction, the same shape the parser and the call
    checker already use for their own recursion. -}
module Pudu.Type.Check.Record
  ( CheckValue (..)
  , recordType
  , recordUpdateType
  ) where

import qualified Data.List.NonEmpty as NonEmpty
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameSegments, moduleNameText)
import Pudu.Frontend.Syntax.Tree
  ( Expression (..)
  , FieldInit (..)
  )
import Pudu.Source (Span)
import Pudu.Type.Env
  ( Checker
  , DeclaredTypes (..)
  , lookupField
  , lookupTypeParams
  , recordExpression
  , recordOwner
  , recordVariantOwner
  , report
  )
import Pudu.Type.Check.Pattern (freshFor, namedVariantShapeFor, substituteRigid, variantForPath)
import Pudu.Type.Check.Rule
  ( declaresVariant
  , nameType
  , namesType
  , typeMemberHelp
  )
import Pudu.Type.Unify (expect, unify)
import Pudu.Type.Value
  ( NominalId (..)
  , Type (..)
  , nominalKey
  )

{-| @Check.Record.CheckValue — checking a value, from where a field is checked.

    Two directions are needed rather than one: a field with a written value is
    checked *against* its declared type, so a literal of mixed implementations
    reaches the field's own type rather than being inferred on its own first. -}
data CheckValue = CheckValue
  { valueOf :: DeclaredTypes -> [(Text, Int)] -> Located Expression -> Checker Type
  , valueAgainst :: DeclaredTypes -> [(Text, Int)] -> Type -> Located Expression -> Checker Type
  }

{-| A record construction is checked field by field against its declaration,
    and every declared field must be supplied. -}
recordType
  :: CheckValue
  -> DeclaredTypes
  -> [(Text, Int)]
  -> Span
  -> ModuleName
  -> [Located FieldInit]
  -> Checker Type
recordType checking declared rigid spanValue path fields = do
  let name = NonEmpty.last (moduleNameSegments path)
      identity = Map.findWithDefault (NominalId Nothing (moduleNameText path))
        (moduleNameText path) (declaredNames declared)
      -- `Owner.Name{...}` where `Owner` is a type that declares no `Name`.
      segments = NonEmpty.toList (moduleNameSegments path)
      qualifier = Text.intercalate "." (init segments)
      missingVariantOwner
        | length segments > 1
        , namesType declared qualifier
        , not (declaresVariant declared qualifier name) = Just qualifier
        | otherwise = Nothing
  declaredFieldTypes <- lookupField identity
  aliased <- aliasedRecord declared identity
  case declaredFieldTypes of
    Nothing
      | Just (target, replacements, targetFields) <- aliased ->
          constructRecord checking declared rigid spanValue name target replacements targetFields fields
    Nothing -> do
      variantShape <- namedVariantShapeFor declared (Just path)
      case variantShape of
        Just (owner, ownerParams, expected) ->
          variantRecordType checking declared rigid spanValue name owner ownerParams expected fields
        Nothing
          | Just owner <- missingVariantOwner -> do
              report "E3034" spanValue (owner <> " has no " <> name) (Just (typeMemberHelp owner))
              mapM_ (checkFieldInit checking declared rigid) fields
              pure ErrorType
        Nothing -> do
          positional <- variantForPath declared path name
          report "E3007" spanValue (name <> " is not a record type")
            ( Just $ case positional of
                Just (_, _, payload) | not (null payload) ->
                  name <> " carries a positional payload; write "
                    <> name <> "(...) with one argument per element"
                Just _ -> name <> " carries no payload; write " <> name <> " on its own"
                Nothing -> "construct a record whose type declares fields"
            )
          mapM_ (checkFieldInit checking declared rigid) fields
          pure ErrorType
    Just declaredFields' -> do
      {-| A generic record is instantiated at every construction, exactly as a
          generic sum already was. `Boxed{value: 7}` is a `Boxed[Int]`, and the
          field is checked against `Int` rather than against the declaration's
          rigid parameter — which nothing could ever satisfy. -}
      parameters <- maybe [] id <$> lookupTypeParams identity
      replacements <- freshFor parameters
      constructRecord checking declared rigid spanValue name identity replacements declaredFields' fields

{-| Checks a construction of `identity` whose parameters stand for `replacements`. -}
constructRecord
  :: CheckValue
  -> DeclaredTypes
  -> [(Text, Int)]
  -> Span
  -> Text
  -> NominalId
  -> [(Text, Type)]
  -> [(Text, Type)]
  -> [Located FieldInit]
  -> Checker Type
constructRecord checking declared rigid spanValue name identity replacements declaredFields' fields = do
  recordOwner spanValue identity
  let expected =
        [ (fieldName, substituteRigid replacements fieldType)
        | (fieldName, fieldType) <- declaredFields'
        ]
  mapM_ (checkField checking declared rigid expected) fields
  let supplied = map (locatedValue . fieldInitName . locatedValue) fields
      missing = [fieldName | (fieldName, _) <- expected, fieldName `notElem` supplied]
  case missing of
    [] -> pure ()
    _ ->
      report "E3008" spanValue
        (name <> " construction is missing " <> Text.intercalate ", " missing)
        (Just "supply every declared field")
  pure (NominalType identity (map snd replacements))

{-| Aliases expand transparently, so `B{...}` with `type B = A[Int]` builds an
    `A[Int]`. The alias's own parameters are instantiated fresh, as a generic
    record's are; an alias that does not name a fully applied record is none. -}
aliasedRecord :: DeclaredTypes -> NominalId -> Checker (Maybe (NominalId, [(Text, Type)], [(Text, Type)]))
aliasedRecord declared identity = case Map.lookup (nominalKey identity) (declaredAliases declared) of
  Just (aliasParameters, NominalType target targetArguments) -> do
    targetFields <- lookupField target
    targetParameters <- maybe [] id <$> lookupTypeParams target
    case targetFields of
      Just fieldTypes | length targetParameters == length targetArguments -> do
        aliasReplacements <- freshFor aliasParameters
        let arguments = map (substituteRigid aliasReplacements) targetArguments
        pure (Just (target, zip targetParameters arguments, fieldTypes))
      _ -> pure Nothing
  _ -> pure Nothing

{-| A record that is another record with some fields different.

    The base must already be the record being written, and each named field is
    checked against that field's declared type exactly as a construction's is.
    Nothing is required to be present: what is not written is what the base
    held, which is the whole point — an update names the fields it changes and
    a reader sees only those. -}
recordUpdateType
  :: CheckValue
  -> DeclaredTypes
  -> [(Text, Int)]
  -> Span
  -> ModuleName
  -> Located Expression
  -> [Located FieldInit]
  -> Checker Type
recordUpdateType checking declared rigid spanValue path source fields = do
  let name = NonEmpty.last (moduleNameSegments path)
      identity = Map.findWithDefault (NominalId Nothing (moduleNameText path))
        (moduleNameText path) (declaredNames declared)
  declaredFieldTypes <- lookupField identity
  case declaredFieldTypes of
    Nothing -> do
      report "E3007" spanValue (name <> " is not a record type")
        (Just "a record may only be updated from a type that declares fields")
      _ <- valueOf checking declared rigid source
      mapM_ (checkFieldInit checking declared rigid) fields
      pure ErrorType
    Just declaredFields' -> do
      recordOwner spanValue identity
      parameters <- maybe [] id <$> lookupTypeParams identity
      replacements <- freshFor parameters
      let updated = NominalType identity (map snd replacements)
          expected =
            [ (fieldName, substituteRigid replacements fieldType)
            | (fieldName, fieldType) <- declaredFields'
            ]
      actual <- valueOf checking declared rigid source
      _ <- unify (locatedSpan source) updated actual
      mapM_ (checkField checking declared rigid expected) fields
      pure updated

{-| Construct a variant by naming its payload elements.

    The variant's own type is instantiated at the construction, exactly as a
    record's is, so `Wrap{value: 7}` is a `Wrap[Int]` and the field is checked
    against `Int` rather than against the declaration's rigid parameter. -}

{-| Construct a variant by naming its payload elements.

    The variant's own type is instantiated at the construction, exactly as a
    record's is, so `Wrap{value: 7}` is a `Wrap[Int]` and the field is checked
    against `Int` rather than against the declaration's rigid parameter. -}
variantRecordType
  :: CheckValue
  -> DeclaredTypes
  -> [(Text, Int)]
  -> Span
  -> Text
  -> NominalId
  -> [Text]
  -> [(Text, Type)]
  -> [Located FieldInit]
  -> Checker Type
variantRecordType checking declared rigid spanValue name owner ownerParams declaredShape fields = do
  recordVariantOwner spanValue owner name (map fst declaredShape)
  replacements <- freshFor ownerParams
  let expected =
        [ (fieldName, substituteRigid replacements fieldType)
        | (fieldName, fieldType) <- declaredShape
        ]
  mapM_ (checkField checking declared rigid expected) fields
  let supplied = map (locatedValue . fieldInitName . locatedValue) fields
      missing = [fieldName | (fieldName, _) <- expected, fieldName `notElem` supplied]
  case missing of
    [] -> pure ()
    _ ->
      report "E3008" spanValue
        (name <> " construction is missing " <> Text.intercalate ", " missing)
        (Just "supply every declared field")
  pure (NominalType owner (map snd replacements))

checkField
  :: CheckValue
  -> DeclaredTypes
  -> [(Text, Int)]
  -> [(Text, Type)]
  -> Located FieldInit
  -> Checker ()
checkField checking declared rigid expected located@(Located fieldSpan field) = do
  let name = locatedValue (fieldInitName field)
  case lookup name expected of
    Nothing -> do
      _ <- checkFieldInit checking declared rigid located
      report "E3005" fieldSpan ("no declared field " <> name)
        (Just "check the field name against the type declaration")
    {-| The declared field type is an expectation, so it reaches the value the
        same way a binding's annotation does. A field declared
        `Array[dynamic Node]` accepts a literal of mixed implementations; before
        this the literal was inferred on its own and its elements disagreed
        before the field's type was ever consulted. -}
    Just declaredType -> case fieldInitValue field of
      Just value -> do
        _ <- valueAgainst checking declared rigid declaredType value
        pure ()
      Nothing -> do
        actual <- checkFieldInit checking declared rigid located
        _ <- expect fieldSpan declaredType actual
        pure ()

checkFieldInit :: CheckValue -> DeclaredTypes -> [(Text, Int)] -> Located FieldInit -> Checker Type
checkFieldInit checking declared rigid (Located fieldSpan field) = case fieldInitValue field of
  Just value -> valueOf checking declared rigid value
  -- The shorthand is a name read at the field's span; publish its type there
  -- as an explicit `step: step` value publishes its own.
  Nothing -> do
    named <- nameType fieldSpan (locatedValue (fieldInitName field) NonEmpty.:| [])
    recordExpression fieldSpan named
    pure named
