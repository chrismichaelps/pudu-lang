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
  , sumShapes
  ) where

import qualified Data.List.NonEmpty as NonEmpty
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (CompileContext (..), CompileResult (..))
import Pudu.Compiler.Program (ProgramResult (..), rootCompileResult)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName, moduleNameSegments, moduleNameText)
import Pudu.Frontend.Syntax.Tree
  ( Declaration (..)
  , FieldDeclaration (..)
  , Function (..)
  , Module (..)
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

{-| A written type as a reader would write it, with the declaration's
    parameters replaced by the types a use supplied. -}
renderTypeSyntax :: Map Text Type -> Located TypeSyntax -> Text
renderTypeSyntax substitutions (Located _ syntax) = case syntax of
  NamedType path arguments ->
    case (moduleNameSegments path, arguments) of
      (name NonEmpty.:| [], []) -> maybe (moduleNameText path) renderType (Map.lookup name substitutions)
      _ -> moduleNameText path <> typeArguments arguments
  DynamicType path -> "dynamic " <> moduleNameText path
  ReferenceType mutable target -> (if mutable then "&mut " else "&") <> renderTypeSyntax substitutions target
  TupleType members -> "(" <> Text.intercalate ", " (map (renderTypeSyntax substitutions) members) <> ")"
  FunctionType asynchronous inputs result ->
    (if asynchronous then "async fn(" else "fn(")
      <> Text.intercalate ", " (map (renderTypeSyntax substitutions) inputs)
      <> ") -> " <> renderTypeSyntax substitutions result
  UnsafeType capabilities target ->
    "unsafe(" <> Text.intercalate ", " (map (capabilityName . locatedValue) capabilities)
      <> ") " <> renderTypeSyntax substitutions target
  UnitType -> "()"
  TemplateType expr -> renderTemplateExpr substitutions expr
  InvalidType -> "?"
 where
  typeArguments [] = ""
  typeArguments arguments = "[" <> Text.intercalate ", " (map (renderTypeSyntax substitutions) arguments) <> "]"

renderTemplateExpr :: Map Text Type -> TemplateTypeExpr -> Text
renderTemplateExpr subs expr = case expr of
  RecordShapeExpr fs ->
    "{ "
      <> Text.intercalate ", "
          [ (if fieldMutable f then "mut " else "") <> locatedValue (fieldName f) <> ": " <> renderTypeSyntax subs (fieldType f)
          | Located _ f <- fs
          ]
      <> " }"
  WithoutTypeExpr t ks -> renderTypeSyntax subs t <> " without " <> renderKeyTarget ks
  OnlyTypeExpr t ks -> renderTypeSyntax subs t <> " only " <> renderKeyTarget ks
  KeySetTypeExpr ks -> "#{" <> Text.intercalate ", " (map locatedValue ks) <> "}"
  InferTypeExpr (Located _ nm) mBound ->
    "infer " <> nm <> maybe "" (\b -> " extends " <> renderTypeSyntax subs b) mBound
  ConditionalTypeExpr subj pat t e ->
    renderTypeSyntax subs subj <> " extends " <> renderTypeSyntax subs pat
      <> " ? " <> renderTypeSyntax subs t <> " : " <> renderTypeSyntax subs e
  MapFieldsTypeExpr (Located _ k) t v ->
    "{ for " <> k <> " in keyof " <> renderTypeSyntax subs t <> " => " <> k <> ": " <> renderTypeSyntax subs v <> " }"
  FieldLookupTypeExpr t (Located _ k) ->
    renderTypeSyntax subs t <> "[" <> k <> "]"
  VariadicFnTypeExpr isAsync mParam r ->
    (if isAsync then "async fn(" else "fn(")
      <> maybe ".._" (\(Located _ p) -> "..infer " <> p) mParam
      <> ") -> " <> renderTypeSyntax subs r
  ExtendsBoundExpr b -> "extends " <> renderTypeSyntax subs b
  TypeOfExpr (Located _ nm) -> "typeof " <> nm
  MergeTypeExpr a b -> renderTypeSyntax subs a <> " & " <> renderTypeSyntax subs b
 where
  renderKeyTarget (KeyParamTarget (Located _ p)) = p
  renderKeyTarget (KeyListTarget ks) = "{ " <> Text.intercalate ", " (map locatedValue ks) <> " }"
