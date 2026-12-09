{-| @Program.Lsp.Shapes — the declared shape of the program's nominal types -}
module Pudu.Lsp.Shapes
  ( RecordShape (..)
  , SumShape (..)
  , TraitShape (..)
  , VariantShape (..)
  , programRecords
  , programSums
  , programTraits
  , recordShapes
  , renderTypeSyntax
  , renderTypeSyntaxUnfolding
  , sumShapes
  , syntheticRecords
  , unfoldSyntheticInText
  ) where

import qualified Data.List.NonEmpty as NonEmpty
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (CompileContext (..), CompileResult (..))
import Pudu.Compiler.Program (ProgramResult (..), rootCompileResult)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Expand.Hygiene (readableName)
import Pudu.Frontend.Syntax.Name (ModuleName, moduleNameSegments, moduleNameText)
import Pudu.Frontend.Syntax.Tree
  ( Declaration (..)
  , FieldDeclaration (..)
  , Function (..)
  , Module (..)
  , TemplateFieldFilter (..)
  , TemplateKeyTarget (..)
  , TemplateTypeExpr (..)
  , Trait (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , TypeParam (..)
  , TypeSyntax (..)
  , Variant (..)
  , VariantPayload (..)
  )
import Pudu.Type (Type, renderType)
import qualified Data.Set as Set
import Pudu.Type.Interface (interfaceDeclarations, interfaceDefaults)
import Pudu.Type.Interface.Graph (graphInterfaces)
import Pudu.Type.Value (capabilityName, canonicalNominal)

data VariantShape
  = UnitVariant
  | TupleVariant ![Located TypeSyntax]
  | RecordVariant ![(Text, Located TypeSyntax)]
  deriving stock (Eq, Show)

{-| A sum type as a pattern sees it: its owner, parameters, and payloads. -}
data SumShape = SumShape
  { sumModule :: !ModuleName
  , sumTypeParams :: ![Text]
  , sumVariants :: ![(Text, VariantShape)]
  }
  deriving stock (Eq, Show)

{-| A record type as a member access sees it: its owner, parameters, and
    fields in declaration order, each with whether it is `mut`. -}
data RecordShape = RecordShape
  { recordModule :: !ModuleName
  , recordTypeParams :: ![Text]
  , recordFields :: ![(Text, Bool, Located TypeSyntax)]
  }
  deriving stock (Eq, Show)

{-| A trait's members as declared, each beside whether it has a default an
    implementation inherits. -}
data TraitShape = TraitShape
  { traitShapeModule :: !ModuleName
  , traitShapeParams :: ![Text]
  , traitShapeMembers :: ![(Function, Bool)]
  }
  deriving stock (Eq, Show)

{-| Every trait the program can see, by canonical name. A document's own trait
    knows its defaults by their bodies; an interface's lost its bodies and
    names its defaults instead. -}
programTraits :: ProgramResult -> Map Text TraitShape
programTraits program =
  Map.fromList
    ( [ (moduleNameText owner <> "." <> name, shape (\member -> Set.member (canonicalNominal owner name, member) (interfaceDefaults interface)) owner trait)
      | (owner, interface) <- Map.toList (graphInterfaces (contextTypes (programContext program)))
      , Located _ (TraitDeclaration trait) <- interfaceDeclarations interface
      , let name = locatedValue (traitName trait)
      ]
        <> [ (moduleNameText owner <> "." <> locatedValue (traitName trait), shape (const False) owner trait)
           | Just parsed <- [rootCompileResult program >>= compileSyntax]
           , let owner = locatedValue (moduleName parsed)
           , Located _ (TraitDeclaration trait) <- moduleDeclarations parsed
           ]
    )
 where
  shape defaulted owner trait = TraitShape owner
    (map (locatedValue . typeParamName . locatedValue) (traitTypeParams trait))
    [ (member, functionBody member /= Nothing || defaulted (locatedValue (functionName member)))
    | Located _ member <- traitMembers trait ]

{-| The sums a module's declarations define, by the name the type is declared
    under. -}
sumShapes :: ModuleName -> [Located Declaration] -> [(Text, SumShape)]
sumShapes owner declarations =
  [ (name, SumShape owner parameters (map variantShape variants))
  | (name, parameters, SumDefinition variants) <- typeDefinitions declarations
  ]
 where
  variantShape (Located _ variant) =
    ( locatedValue (variantName variant)
    , case variantPayload variant of
        UnitPayload -> UnitVariant
        TuplePayload members -> TupleVariant members
        RecordPayload fields ->
          RecordVariant [(locatedValue (fieldName field), fieldType field) | Located _ field <- fields]
    )

{-| The records a module's declarations define, by the name the type is
    declared under. -}
recordShapes :: ModuleName -> [Located Declaration] -> [(Text, RecordShape)]
recordShapes owner declarations =
  [ ( name
    , RecordShape owner parameters
        [(locatedValue (fieldName field), fieldMutable field, fieldType field) | Located _ field <- fields]
    )
  | (name, parameters, RecordDefinition fields) <- typeDefinitions declarations
  ]

typeDefinitions :: [Located Declaration] -> [(Text, [Text], TypeDefinition)]
typeDefinitions declarations =
  [ ( locatedValue (typeName value)
    , map (locatedValue . typeParamName . locatedValue) (typeTypeParams value)
    , locatedValue (typeDefinition value)
    )
  | Located _ (TypeDeclaration value) <- declarations
  ]

{-| Every sum type the program can see, by canonical name: the document's own,
    and every sum an interface in its program exports. -}
programSums :: ProgramResult -> Map Text SumShape
programSums = programShapes sumShapes

{-| Every record type the program can see, by canonical name, as `programSums`
    finds sums. The key is the declaring module and the name, which is what a
    checked type's nominal identity names, so two modules' `Point` never
    exchange fields. -}
programRecords :: ProgramResult -> Map Text RecordShape
programRecords = programShapes recordShapes

programShapes :: (ModuleName -> [Located Declaration] -> [(Text, shape)]) -> ProgramResult -> Map Text shape
programShapes shapes program =
  Map.fromList
    ( [ (moduleNameText owner <> "." <> name, shape)
      | (owner, interface) <- Map.toList (graphInterfaces (contextTypes (programContext program)))
      , (name, shape) <- shapes owner (interfaceDeclarations interface)
      ]
        <> [ (moduleNameText owner <> "." <> name, shape)
           | Just parsed <- [rootCompileResult program >>= compileSyntax]
           , let owner = locatedValue (moduleName parsed)
           , (name, shape) <- shapes owner (moduleDeclarations parsed)
           ]
    )

{-| Collect compiler-hoisted anonymous record types (`__PuduTemplate_N`) declared
    in a module so LSP hover and completion render them inline as `{ f: T, ... }`
    rather than leaking internal synthetic names. -}
syntheticRecords :: Module -> Map Text [Located FieldDeclaration]
syntheticRecords parsed =
  Map.fromList
    [ (nm, fs)
    | Located _ (TypeDeclaration td) <- moduleDeclarations parsed
    , let nm = locatedValue (typeName td)
    , "__PuduTemplate_" `Text.isPrefixOf` nm
    , RecordDefinition fs <- [locatedValue (typeDefinition td)]
    ]

{-| Replace any occurrences of compiler-hoisted `__PuduTemplate_N` names inside a
    rendered type or doc string with their inline `{ f: T, ... }` record shape. -}
unfoldSyntheticInText :: Map Text [Located FieldDeclaration] -> Text -> Text
unfoldSyntheticInText synth raw
  | Map.null synth || not ("__PuduTemplate_" `Text.isInfixOf` txt) = txt
  | otherwise =
      -- Replace longest names first so `__PuduTemplate_10` is not shadowed by `__PuduTemplate_1`.
      foldl' replaceOne txt (Map.toDescList rendered)
 where
  rendered =
    Map.mapWithKey
      (\nm fs -> renderFields (Set.singleton nm) synth Map.empty fs)
      synth
  txt = readableName raw
  replaceOne acc (nm, body) = Text.replace nm body acc

{-| A written type as a reader would write it, with the declaration's
    parameters replaced by the types a use supplied. -}
renderTypeSyntax :: Map Text Type -> Located TypeSyntax -> Text
renderTypeSyntax = renderTypeSyntaxUnfolding Map.empty

{-| Render a `TypeSyntax` while recursively unfolding compiler-hoisted
    `__PuduTemplate_N` record references back into inline `{ f: T, ... }` syntax. -}
renderTypeSyntaxUnfolding
  :: Map Text [Located FieldDeclaration]
  -> Map Text Type
  -> Located TypeSyntax
  -> Text
renderTypeSyntaxUnfolding synth substitutions = go Set.empty
 where
  go seen (Located _ syntax) = case syntax of
    NamedType path arguments ->
      case (moduleNameSegments path, arguments) of
        (name NonEmpty.:| [], []) ->
          case Map.lookup name substitutions of
            Just t -> unfoldSyntheticInText synth (renderType t)
            Nothing ->
              case Map.lookup name synth of
                Just fs | not (Set.member name seen) ->
                  renderFields (Set.insert name seen) synth substitutions fs
                _ -> readableName (moduleNameText path)
        _ -> readableName (moduleNameText path) <> typeArguments seen arguments
    DynamicType path -> "dynamic " <> readableName (moduleNameText path)
    ReferenceType mutable target -> (if mutable then "&mut " else "&") <> go seen target
    TupleType members -> "(" <> Text.intercalate ", " (map (go seen) members) <> ")"
    FunctionType asynchronous inputs result ->
      (if asynchronous then "async fn(" else "fn(")
        <> Text.intercalate ", " (map (go seen) inputs)
        <> ") -> " <> go seen result
    UnsafeType capabilities target ->
      "unsafe(" <> Text.intercalate ", " (map (capabilityName . locatedValue) capabilities)
        <> ") " <> go seen target
    UnitType -> "()"
    TemplateType expr -> renderTemplateExpr (go seen) expr
    InvalidType -> "?"
  typeArguments _ [] = ""
  typeArguments seen arguments = "[" <> Text.intercalate ", " (map (go seen) arguments) <> "]"

renderFields
  :: Set.Set Text
  -> Map Text [Located FieldDeclaration]
  -> Map Text Type
  -> [Located FieldDeclaration]
  -> Text
renderFields seen synth subs fs =
  "{ "
    <> Text.intercalate ", "
        [ (if fieldMutable f then "mut " else "")
            <> locatedValue (fieldName f)
            <> ": "
            <> renderWithSeen (fieldType f)
        | Located _ f <- fs
        ]
    <> " }"
 where
  renderWithSeen loc@(Located _ syn) = case syn of
    NamedType path [] ->
      let nm = moduleNameText path
       in case Map.lookup nm synth of
            Just inner | not (Set.member nm seen) -> renderFields (Set.insert nm seen) synth subs inner
            _ -> renderTypeSyntaxUnfolding synth subs loc
    _ -> renderTypeSyntaxUnfolding synth subs loc

renderTemplateExpr :: (Located TypeSyntax -> Text) -> TemplateTypeExpr -> Text
renderTemplateExpr renderSub expr = case expr of
  RecordShapeExpr fs ->
    "{ "
      <> Text.intercalate ", "
          [ (if fieldMutable f then "mut " else "") <> locatedValue (fieldName f) <> ": " <> renderSub (fieldType f)
          | Located _ f <- fs
          ]
      <> " }"
  WithoutTypeExpr t ks -> renderSub t <> " without " <> renderKeyTarget ks
  OnlyTypeExpr t ks -> renderSub t <> " only " <> renderKeyTarget ks
  KeySetTypeExpr ks -> "#{" <> Text.intercalate ", " (map locatedValue ks) <> "}"
  InferTypeExpr (Located _ nm) mBound ->
    "infer " <> nm <> maybe "" (\b -> " extends " <> renderSub b) mBound
  ConditionalTypeExpr subj pat t e ->
    renderSub subj <> " extends " <> renderSub pat
      <> " ? " <> renderSub t <> " : " <> renderSub e
  MapFieldsTypeExpr (Located _ k) t mFilter v ->
    "{ for " <> k <> " in keyof " <> renderSub t <> renderFilter mFilter <> " => " <> k <> ": " <> renderSub v <> " }"
  FieldLookupTypeExpr t (Located _ k) ->
    renderSub t <> "[" <> k <> "]"
  VariadicFnTypeExpr isAsync mParam r ->
    (if isAsync then "async fn(" else "fn(")
      <> maybe ".._" (\(Located _ p) -> "..infer " <> p) mParam
      <> ") -> " <> renderSub r
  ExtendsBoundExpr b -> "extends " <> renderSub b
  TypeOfExpr (Located _ nm) -> "typeof " <> nm
  MergeTypeExpr a b -> renderSub a <> " & " <> renderSub b
  StringLiteralTypeExpr txt -> "\"" <> txt <> "\""
  SpreadTypeExpr inner -> ".." <> renderSub inner
 where
  renderFilter Nothing = ""
  renderFilter (Just (FilterMutable True (Located _ k))) = " when mut " <> k
  renderFilter (Just (FilterMutable False (Located _ k))) = " when !mut " <> k
  renderFilter (Just (FilterExtends True s p)) = " when " <> renderSub s <> " extends " <> renderSub p
  renderFilter (Just (FilterExtends False s p)) = " when !(" <> renderSub s <> " extends " <> renderSub p <> ")"
  renderKeyTarget (KeyParamTarget (Located _ p)) = p
  renderKeyTarget (KeyListTarget ks) = "{ " <> Text.intercalate ", " (map locatedValue ks) <> " }"
