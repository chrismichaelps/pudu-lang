{-| @Program.Expand.Hygiene — names in exported templates, types and
    shape-bounded functions resolve where they are declared.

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
  , functionDependencies
  , hygienicFunction
  , hygienicTemplate
  , hygienicTypeDecl
  , readableName
  , templateDependencies
  , typeDeclDependencies
  ) where

import Data.Functor.Const (Const (..))
import Data.Functor.Identity (Identity (..))
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe)
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Expand.Names
  ( FreeName (..), NameUse (..), freeNames, traverseFunctionNames, traverseTypeNames, typeBinders )
import Pudu.Frontend.Syntax.Located (Located (..), locatedValue)
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleQualifier, qualifierPrefix)
import Pudu.Frontend.Syntax.Tree
  ( FieldDeclaration (..)
  , Function
  , Import (..)
  , Module (..)
  , Template (..)
  , TemplateBody (..)
  , TemplateMatchArm (..)
  , TemplatePattern (..)
  , TemplateParam (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , TypeParam (..)
  , TypeSyntax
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
  -- ^ Exported types, traits and templates.
  , scopeOwnValues :: !(Set Text)
  }

{-| The scope of `modVal`, whose exported type, trait and template names are `own`
    and whose exported value names are `values`. -}
declarationScope :: Set Text -> Set Text -> Module -> DeclarationScope
declarationScope own values modVal =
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
    , scopeOwnValues = values
    }

{-| The qualifier of a dependency, in the `__Pudu` namespace the compiler
    keeps for the names it generates. Segments are joined with `__` and an
    underscore inside a segment is written `_x`, so `Lib.Shape` and
    `Lib__Shape` get distinct qualifiers. -}
dependencyQualifier :: ModuleName -> Text
dependencyQualifier name =
  qualifierPrefix <> Text.intercalate "__" (map (Text.replace "_" "_x") (NonEmpty.toList (moduleNameSegments name)))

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
  paramNames (Located _ p) = concatMap typeBinders (maybe [] pure (templateParamExtends p) <> maybe [] pure (templateParamDefault p))
  bodyNames b = case b of
    TemplateTypeBody t -> typeBinders t
    TemplateMatchBody subject arms -> typeBinders subject <> concatMap armNames arms
  armNames (Located _ a) = patternNames (locatedValue (templateArmPattern a)) <> typeBinders (templateArmBody a)
  patternNames p = map locatedValue $ case p of
    TemplateRecordPat n -> [n]
    TemplateSumPat n -> [n]
    TemplateOptionPat n -> [n]
    TemplateArrayPat n -> [n]
    TemplateFnPat a b -> [a, b]
    TemplateAsyncFnPat a b -> [a, b]
    TemplateWildPat n -> [n]

-- Rewrite every name `scope` resolves, except names bound by the declaration.
rewriteType :: DeclarationScope -> Set Text -> Located TypeSyntax -> Located TypeSyntax
rewriteType scope bound = runIdentity . traverseTypeNames (\_ path -> Identity (rename path))
 where
  rename path@(ModuleName segments)
    | null (NonEmpty.tail segments), Set.member (NonEmpty.head segments) bound = path
    | otherwise = maybe path ModuleName (resolvePath scope (scopeOwn scope) segments)

{-| The exported function with its free names made to resolve as declared. -}
hygienicFunction :: DeclarationScope -> Function -> Function
hygienicFunction scope = runIdentity . traverseFunctionNames (Identity . rename)
 where
  rename free = fromMaybe (freePath free) (resolvePath scope (owned (freeUse free)) (freePath free))
  owned use = case use of
    TypeUse -> scopeOwn scope
    ValueUse -> scopeOwn scope <> scopeOwnValues scope
    MacroUse -> Set.empty

{-| The path a name takes outside its module: under the qualifier of the
    module that declares it, or nothing when this module does not resolve it. -}
resolvePath :: DeclarationScope -> Set Text -> NonEmpty Text -> Maybe (NonEmpty Text)
resolvePath scope own path@(top :| rest)
  | _ : _ <- rest, Just owner <- qualified = Just (dependencyQualifier owner :| rest)
  | Set.member top own = Just (under (scopeSelf scope))
  | Just owner <- Map.lookup top (scopeItems scope) = Just (under owner)
  | otherwise = (\owner -> dependencyQualifier owner :| rest) <$> qualified
 where
  qualified = Map.lookup top (scopeQualifiers scope)
  under owner = NonEmpty.cons (dependencyQualifier owner) path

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

{-| Modules a rewritten function names through dependency qualifiers. -}
functionDependencies :: Map Text ModuleName -> Function -> Set ModuleName
functionDependencies owners = foldMap (ownerOf owners . freePath) . freeNames

-- Dependency qualifiers used anywhere in a type, by owning module.
qualifiedIn :: Map Text ModuleName -> Located TypeSyntax -> Set ModuleName
qualifiedIn owners = getConst . traverseTypeNames (\_ (ModuleName path) -> Const (ownerOf owners path))

ownerOf :: Map Text ModuleName -> NonEmpty Text -> Set ModuleName
ownerOf owners path = foldMap Set.singleton (Map.lookup (NonEmpty.head path) owners)
