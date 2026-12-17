{-| @Program.Expand.Hygiene — names in exported templates and types resolve
    where they are declared.

    An exported template or type is evaluated inside the modules that import
    it, so a name written in it would otherwise resolve against the importer's
    imports. Before export, every name the declaring module resolves is
    rewritten to the reserved dependency qualifier of the module that declares
    the name; the import pass then gives the importer a hidden import under
    that qualifier. Names the declaring module does not resolve (parameters,
    `infer` and comprehension variables, built-in templates, primitives) are
    left as written. -}
module Pudu.Frontend.Expand.Hygiene
  ( DeclarationScope
  , declarationScope
  , dependencyImport
  , dependencyQualifier
  , hygienicTemplate
  , hygienicTypeDecl
  , readableName
  , templateDependencies
  , typeDeclDependencies
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Syntax.Located (Located (..), locatedValue)
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleQualifier)
import Pudu.Frontend.Syntax.Tree
  ( FieldDeclaration (..)
  , Import (..)
  , Module (..)
  , Template (..)
  , TemplateBody (..)
  , TemplateFieldFilter (..)
  , TemplateMatchArm (..)
  , TemplatePattern (..)
  , TemplateParam (..)
  , TemplateTypeExpr (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , TypeParam (..)
  , TypeSyntax (..)
  , Variant (..)
  , VariantPayload (..)
  )
import Pudu.Source (Span)

{-| What names mean in the module that declares an exported template or type:
    its whole-module import qualifiers, its selectively imported items, and
    the names it exports itself. -}
data DeclarationScope = DeclarationScope
  { scopeSelf :: !ModuleName
  , scopeQualifiers :: !(Map Text ModuleName)
  , scopeItems :: !(Map Text ModuleName)
  , scopeOwn :: !(Set Text)
  }

{-| The scope of `modVal`, whose exported type and template names are `own`. -}
declarationScope :: Set Text -> Module -> DeclarationScope
declarationScope own modVal =
  DeclarationScope
    { scopeSelf = locatedValue (moduleName modVal)
    , scopeQualifiers =
        Map.fromList
          [ (maybe (moduleQualifier target) locatedValue (importAlias imp), target)
          | Located _ imp <- moduleImports modVal
          , null (importItems imp)
          , let target = locatedValue (importModule imp)
          ]
    , scopeItems =
        Map.fromList
          [ (locatedValue item, locatedValue (importModule imp))
          | Located _ imp <- moduleImports modVal
          , item <- importItems imp
          ]
    , scopeOwn = own
    }

{-| The qualifier of a dependency, in the `__Pudu` namespace the compiler
    keeps for the names it generates. Segments are joined with `__` and an
    underscore inside a segment is written `_x`, so `Lib.Shape` and
    `Lib__Shape` get distinct qualifiers. -}
dependencyQualifier :: ModuleName -> Text
dependencyQualifier name =
  qualifierPrefix <> Text.intercalate "__" (map (Text.replace "_" "_x") (NonEmpty.toList (moduleNameSegments name)))

qualifierPrefix :: Text
qualifierPrefix = "__PuduDep_"

{-| Every dependency qualifier in `text` spelled as the module it stands
    for, so `__PuduDep_Std__Http.Method` reads `Std.Http.Method`. -}
readableName :: Text -> Text
readableName text = case Text.breakOn qualifierPrefix text of
  (before, rest)
    | Text.null rest -> text
    | otherwise ->
        let (qualifier, after) = Text.span isQualifierChar (Text.drop (Text.length qualifierPrefix) rest)
         in before <> Text.pack (decodeQualifier (Text.unpack qualifier)) <> readableName after
 where
  isQualifierChar c = c == '_' || ('A' <= c && c <= 'Z') || ('a' <= c && c <= 'z') || ('0' <= c && c <= '9')

{-| The module a qualifier body stands for: `_x` is an underscore of the
    segment and `__` separates segments. -}
decodeQualifier :: String -> String
decodeQualifier chars = case chars of
  [] -> []
  '_' : 'x' : rest -> '_' : decodeQualifier rest
  '_' : '_' : rest -> '.' : decodeQualifier rest
  c : rest -> c : decodeQualifier rest

{-| The hidden import that makes a dependency qualifier resolve. -}
dependencyImport :: Span -> ModuleName -> Located Import
dependencyImport sp name =
  Located sp
    Import
      { importModule = Located sp name
      , importAlias = Just (Located sp (dependencyQualifier name))
      , importItems = []
      }

{-| The exported template with its free names made to resolve as declared. -}
hygienicTemplate :: DeclarationScope -> Template -> Template
hygienicTemplate scope tmpl =
  tmpl
    { templateParams = map (fmap param) (templateParams tmpl)
    , templateBody = fmap body (templateBody tmpl)
    }
 where
  bound = Set.fromList (map (locatedValue . templateParamName . locatedValue) (templateParams tmpl)) <> templateBinders tmpl
  ty = rewriteType scope bound
  param p = p{templateParamExtends = fmap ty (templateParamExtends p), templateParamDefault = fmap ty (templateParamDefault p)}
  body b = case b of
    TemplateTypeBody t -> TemplateTypeBody (ty t)
    TemplateMatchBody subject arms -> TemplateMatchBody (ty subject) (map (fmap arm) arms)
  arm a = a{templateArmBody = ty (templateArmBody a)}

{-| The exported type with its free names made to resolve as declared. -}
hygienicTypeDecl :: DeclarationScope -> TypeDeclarationValue -> TypeDeclarationValue
hygienicTypeDecl scope td = td{typeDefinition = fmap definition (typeDefinition td)}
 where
  bound = Set.fromList (map (locatedValue . typeParamName . locatedValue) (typeTypeParams td))
  ty = rewriteType scope bound
  field = fmap (\f -> f{fieldType = ty (fieldType f)})
  definition d = case d of
    RecordDefinition fs -> RecordDefinition (map field fs)
    SumDefinition vs -> SumDefinition (map (fmap variant) vs)
    AliasDefinition t -> AliasDefinition (ty t)
    other -> other
  variant v = v{variantPayload = payload (variantPayload v)}
  payload p = case p of
    TuplePayload ts -> TuplePayload (map ty ts)
    RecordPayload fs -> RecordPayload (map field fs)
    UnitPayload -> UnitPayload

-- Names a template binds itself: `infer` variables, comprehension keys,
-- variadic parameter names, and match-arm captures.
templateBinders :: Template -> Set Text
templateBinders tmpl = Set.fromList (bodyNames (locatedValue (templateBody tmpl)) <> concatMap paramNames (templateParams tmpl))
 where
  paramNames (Located _ p) = concatMap typeNames (maybe [] pure (templateParamExtends p) <> maybe [] pure (templateParamDefault p))
  bodyNames b = case b of
    TemplateTypeBody t -> typeNames t
    TemplateMatchBody subject arms -> typeNames subject <> concatMap armNames arms
  armNames (Located _ a) = patternNames (locatedValue (templateArmPattern a)) <> typeNames (templateArmBody a)
  patternNames p = map locatedValue $ case p of
    TemplateRecordPat n -> [n]
    TemplateSumPat n -> [n]
    TemplateOptionPat n -> [n]
    TemplateArrayPat n -> [n]
    TemplateFnPat a b -> [a, b]
    TemplateAsyncFnPat a b -> [a, b]
    TemplateWildPat n -> [n]
  typeNames (Located _ t) = case t of
    NamedType _ args -> concatMap typeNames args
    ReferenceType _ inner -> typeNames inner
    TupleType ts -> concatMap typeNames ts
    FunctionType _ ps r -> concatMap typeNames ps <> typeNames r
    UnsafeType _ inner -> typeNames inner
    TemplateType e -> exprNames e
    _ -> []
  exprNames e = case e of
    RecordShapeExpr fs -> concatMap (typeNames . fieldType . locatedValue) fs
    ConditionalTypeExpr a b c d -> concatMap typeNames [a, b, c, d]
    InferTypeExpr n bound -> locatedValue n : maybe [] typeNames bound
    WithoutTypeExpr t _ -> typeNames t
    OnlyTypeExpr t _ -> typeNames t
    MapFieldsTypeExpr k src flt v -> locatedValue k : typeNames src <> maybe [] filterNames flt <> typeNames v
    FieldLookupTypeExpr t _ -> typeNames t
    VariadicFnTypeExpr _ n r -> maybe [] (pure . locatedValue) n <> typeNames r
    ExtendsBoundExpr t -> typeNames t
    MergeTypeExpr a b -> typeNames a <> typeNames b
    SpreadTypeExpr t -> typeNames t
    _ -> []
  filterNames f = case f of
    FilterExtends _ a b -> typeNames a <> typeNames b
    FilterMutable _ _ -> []

-- Rewrite every name `scope` resolves, except names bound by the declaration.
rewriteType :: DeclarationScope -> Set Text -> Located TypeSyntax -> Located TypeSyntax
rewriteType scope bound = go
 where
  go (Located sp t) = Located sp $ case t of
    NamedType path args -> NamedType (rename path) (map go args)
    DynamicType path -> DynamicType (rename path)
    ReferenceType m inner -> ReferenceType m (go inner)
    TupleType ts -> TupleType (map go ts)
    FunctionType a ps r -> FunctionType a (map go ps) (go r)
    UnsafeType caps inner -> UnsafeType caps (go inner)
    TemplateType e -> TemplateType (expr e)
    other -> other
  expr e = case e of
    RecordShapeExpr fs -> RecordShapeExpr (map (fmap (\f -> f{fieldType = go (fieldType f)})) fs)
    ConditionalTypeExpr a b c d -> ConditionalTypeExpr (go a) (go b) (go c) (go d)
    InferTypeExpr n b -> InferTypeExpr n (fmap go b)
    WithoutTypeExpr t k -> WithoutTypeExpr (go t) k
    OnlyTypeExpr t k -> OnlyTypeExpr (go t) k
    MapFieldsTypeExpr k src flt v -> MapFieldsTypeExpr k (go src) (fmap filt flt) (go v)
    FieldLookupTypeExpr t f -> FieldLookupTypeExpr (go t) f
    VariadicFnTypeExpr a n r -> VariadicFnTypeExpr a n (go r)
    ExtendsBoundExpr t -> ExtendsBoundExpr (go t)
    MergeTypeExpr a b -> MergeTypeExpr (go a) (go b)
    SpreadTypeExpr t -> SpreadTypeExpr (go t)
    other -> other
  filt f = case f of
    FilterExtends neg a b -> FilterExtends neg (go a) (go b)
    other -> other
  rename path = case resolveName scope bound path of
    Just (owner, item) -> ModuleName (dependencyQualifier owner :| [item])
    Nothing -> path

resolveName :: DeclarationScope -> Set Text -> ModuleName -> Maybe (ModuleName, Text)
resolveName scope bound (ModuleName segments) = case segments of
  single :| []
    | Set.member single bound -> Nothing
    | Set.member single (scopeOwn scope) -> Just (scopeSelf scope, single)
    | otherwise -> (\owner -> (owner, single)) <$> Map.lookup single (scopeItems scope)
  _ ->
    let qualifier = Text.intercalate "." (NonEmpty.init segments)
     in (\owner -> (owner, NonEmpty.last segments)) <$> Map.lookup qualifier (scopeQualifiers scope)

{-| Modules a rewritten template names through dependency qualifiers. -}
templateDependencies :: Map Text ModuleName -> Template -> Set ModuleName
templateDependencies owners tmpl =
  foldMap (qualifiedIn owners) (concatMap paramTypes (templateParams tmpl) <> bodyTypes (locatedValue (templateBody tmpl)))
 where
  paramTypes (Located _ p) = maybe [] pure (templateParamExtends p) <> maybe [] pure (templateParamDefault p)
  bodyTypes b = case b of
    TemplateTypeBody t -> [t]
    TemplateMatchBody subject arms -> subject : map (templateArmBody . locatedValue) arms

{-| Modules a rewritten type declaration names through dependency qualifiers. -}
typeDeclDependencies :: Map Text ModuleName -> TypeDeclarationValue -> Set ModuleName
typeDeclDependencies owners td = case locatedValue (typeDefinition td) of
  RecordDefinition fs -> foldMap (qualifiedIn owners . fieldType . locatedValue) fs
  SumDefinition vs -> foldMap (variantTypes . variantPayload . locatedValue) vs
  AliasDefinition t -> qualifiedIn owners t
  _ -> Set.empty
 where
  variantTypes p = case p of
    TuplePayload ts -> foldMap (qualifiedIn owners) ts
    RecordPayload fs -> foldMap (qualifiedIn owners . fieldType . locatedValue) fs
    UnitPayload -> Set.empty

-- Dependency qualifiers used anywhere in a type, by owning module.
qualifiedIn :: Map Text ModuleName -> Located TypeSyntax -> Set ModuleName
qualifiedIn owners = go
 where
  go (Located _ t) = case t of
    NamedType path args -> named path <> foldMap go args
    DynamicType path -> named path
    ReferenceType _ inner -> go inner
    TupleType ts -> foldMap go ts
    FunctionType _ ps r -> foldMap go ps <> go r
    UnsafeType _ inner -> go inner
    TemplateType e -> expr e
    _ -> Set.empty
  expr e = case e of
    RecordShapeExpr fs -> foldMap (go . fieldType . locatedValue) fs
    ConditionalTypeExpr a b c d -> foldMap go [a, b, c, d]
    InferTypeExpr _ b -> foldMap go b
    WithoutTypeExpr t _ -> go t
    OnlyTypeExpr t _ -> go t
    MapFieldsTypeExpr _ src flt v -> go src <> foldMap filt flt <> go v
    FieldLookupTypeExpr t _ -> go t
    VariadicFnTypeExpr _ _ r -> go r
    ExtendsBoundExpr t -> go t
    MergeTypeExpr a b -> go a <> go b
    SpreadTypeExpr t -> go t
    _ -> Set.empty
  filt f = case f of
    FilterExtends _ a b -> go a <> go b
    FilterMutable _ _ -> Set.empty
  named (ModuleName segments) = case segments of
    qualifier :| (_ : _) -> foldMap Set.singleton (Map.lookup qualifier owners)
    _ -> Set.empty
