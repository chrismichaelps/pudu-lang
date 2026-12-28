{-| @Program.Expand.Names — the names a type or a function reads from around it.

    One traversal answers every question about them: a pass gives a step for a
    free name and chooses the effect, so replacing names, collecting them and
    finding the modules they reach agree on what is free. -}
module Pudu.Frontend.Expand.Names
  ( FreeName (..)
  , NameUse (..)
  , declarationFreeNames
  , freeNames
  , traverseDeclarationNames
  , traverseFunctionNames
  , traverseTypeNames
  , typeBinders
  ) where

import Data.Functor.Const (Const (..))
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Frontend.Syntax.Located (Located (..), locatedValue)
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Frontend.Syntax.Rewrite (Rewriter (..), rewriteChildren, rewriteFunction, traverseLocated)
import Pudu.Frontend.Syntax.Tree
  ( Constraint (..)
  , Expression (..)
  , FieldDeclaration (..)
  , FieldInit (..)
  , FieldPattern (..)
  , Function (..)
  , Pattern (..)
  , TemplateFieldFilter (..)
  , TemplateTypeExpr (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , TypeParam (..)
  , TypeSyntax (..)
  , Variant (..)
  , VariantPayload (..)
  )
import Pudu.Source (Span)

{-| Where a name stands. A value position also reads the type that owns a
    constructor or a static member. -}
data NameUse = ValueUse | TypeUse | MacroUse
  deriving stock (Eq, Ord, Show)

{-| A name read from outside the declaration, with its path as written. -}
data FreeName = FreeName
  { freeUse :: !NameUse
  , freeSpan :: !Span
  , freePath :: !(NonEmpty Text)
  }
  deriving stock (Eq, Show)

data Bound = Bound
  { boundValues :: !(Set Text)
  , boundTypes :: !(Set Text)
  }

{-| Every free name of a function, in source order. -}
freeNames :: Function -> [FreeName]
freeNames = getConst . traverseFunctionNames (\name -> Const [name])

{-| Replace each free name of a function. A name is free where no parameter,
    pattern, statement or type parameter around it binds it. -}
traverseFunctionNames :: Applicative f => (FreeName -> f (NonEmpty Text)) -> Function -> f Function
traverseFunctionNames step = enter (Bound Set.empty Set.empty)
 where
  enter outer function =
    (\params constraints rebuilt -> rebuilt{functionTypeParams = params, functionConstraints = constraints})
      <$> traverse (traverseLocated param) (functionTypeParams function)
      <*> traverse (traverseLocated constraint) (functionConstraints function)
      <*> rewriteFunction (rewriter bound) function
   where
    declared = map locatedValue (functionTypeParams function)
    bound = outer{boundTypes = Set.unions
      [ Set.fromList (map (locatedValue . typeParamName) declared)
      , Set.fromList (concatMap typeBinders (concatMap typeParamBounds declared))
      , boundTypes outer
      ]}
    param value = (\bounds -> value{typeParamBounds = bounds}) <$> traverse (types bound) (typeParamBounds value)
    constraint value = (\bounds -> value{constraintBounds = bounds}) <$> traverse (types bound) (constraintBounds value)

  rewriter bound = Rewriter
    { onExpression = expression bound
    , onType = types bound
    , onPattern = pattern' bound
    , onFunction = enter bound
    , under = \names -> rewriter bound{boundValues = Set.union (Set.fromList names) (boundValues bound)}
    }

  name use bound at path
    | isBound = pure path
    | otherwise = step (FreeName use at path)
   where
    top = NonEmpty.head path
    isBound = Set.member top (boundTypes bound) || (use == ValueUse && Set.member top (boundValues bound))

  types bound = traverseTypeNames $ \at (ModuleName path) -> ModuleName <$> name TypeUse bound at path

  expression bound located@(Located at value) = case value of
    NameExpression path -> replaced path
    {-| A module and a type may share a name, so a member is read with the name
        it belongs to. -}
    MemberExpression (Located _ (NameExpression (top :| []))) member -> replaced (top :| [locatedValue member])
    MacroCall macro _ ->
      name MacroUse bound (locatedSpan macro) (locatedValue macro :| []) *> children located
    RecordExpression path fields ->
      (\path' fields' -> Located at (RecordExpression (ModuleName path') fields'))
        <$> name ValueUse bound at (moduleNameSegments path) <*> traverse (field bound) fields
    RecordUpdateExpression path source fields ->
      (\path' source' fields' -> Located at (RecordUpdateExpression (ModuleName path') source' fields'))
        <$> name ValueUse bound at (moduleNameSegments path) <*> expression bound source <*> traverse (field bound) fields
    _ -> children located
   where
    children = rewriteChildren (rewriter bound)
    replaced path =
      (\path' -> if path' == path then located else pathExpression at path') <$> name ValueUse bound at path

  {-| A field written alone reads the value of its own name, which a
      replacement has to spell apart from the field. -}
  field bound (Located at written) =
    (\value -> Located at written{fieldInitValue = value}) <$> case fieldInitValue written of
      Just value -> Just <$> expression bound value
      Nothing
        | Set.member own (boundValues bound) -> pure Nothing
        | otherwise -> Just . pathExpression at <$> name ValueUse bound at (own :| [])
   where
    own = locatedValue (fieldInitName written)

  pattern' bound (Located at value) = Located at <$> case value of
    ConstructorPattern path members ->
      ConstructorPattern <$> constructor path <*> traverse (pattern' bound) members
    RecordPattern path fields open ->
      (\path' fields' -> RecordPattern path' fields' open)
        <$> traverse constructor path <*> traverse (traverseLocated fieldPattern) fields
    TuplePattern members -> TuplePattern <$> traverse (pattern' bound) members
    ArrayPattern prefix rest suffix ->
      (\prefix' suffix' -> ArrayPattern prefix' rest suffix')
        <$> traverse (pattern' bound) prefix <*> traverse (pattern' bound) suffix
    AlternativePattern members -> AlternativePattern <$> traverse (pattern' bound) members
    WildcardPattern -> pure value
    BindingPattern _ -> pure value
    LiteralPattern _ -> pure value
    RangePattern {} -> pure value
    InvalidPattern -> pure value
   where
    constructor path = ModuleName <$> name ValueUse bound at (moduleNameSegments path)
    fieldPattern written =
      (\held -> written{fieldPatternValue = held}) <$> traverse (pattern' bound) (fieldPatternValue written)

{-| A path as the parser reads it: a name, then one member for each segment. -}
pathExpression :: Span -> NonEmpty Text -> Located Expression
pathExpression at (top :| members) =
  foldl (\target member -> Located at (MemberExpression target (Located at member)))
    (Located at (NameExpression (top :| []))) members

{-| Every free name of a type declaration, in source order. -}
declarationFreeNames :: TypeDeclarationValue -> [FreeName]
declarationFreeNames = getConst . traverseDeclarationNames (\name -> Const [name])

{-| Replace each free name of a type declaration: one that neither a type
    parameter nor a name bound inside its types stands for. -}
traverseDeclarationNames :: Applicative f => (FreeName -> f (NonEmpty Text)) -> TypeDeclarationValue -> f TypeDeclarationValue
traverseDeclarationNames step declared = declarationTypes (traverseTypeNames name) declared
 where
  name at (ModuleName path)
    | Set.member (NonEmpty.head path) bound = pure (ModuleName path)
    | otherwise = ModuleName <$> step (FreeName TypeUse at path)
  bound = Set.fromList
    (map (locatedValue . typeParamName . locatedValue) (typeTypeParams declared)
      <> getConst (declarationTypes (Const . typeBinders) declared))

{-| Visit the bounds and the definition of a type declaration. -}
declarationTypes
  :: Applicative f => (Located TypeSyntax -> f (Located TypeSyntax)) -> TypeDeclarationValue -> f TypeDeclarationValue
declarationTypes go declared =
  (\params held -> declared{typeTypeParams = params, typeDefinition = held})
    <$> traverse (traverseLocated param) (typeTypeParams declared)
    <*> traverseLocated definition (typeDefinition declared)
 where
  param value = (\bounds -> value{typeParamBounds = bounds}) <$> traverse go (typeParamBounds value)
  field value = (\held -> value{fieldType = held}) <$> go (fieldType value)
  fields = traverse (traverseLocated field)
  variant value = (\held -> value{variantPayload = held}) <$> payload (variantPayload value)
  definition held = case held of
    RecordDefinition members -> RecordDefinition <$> fields members
    SumDefinition variants -> SumDefinition <$> traverse (traverseLocated variant) variants
    AliasDefinition target -> AliasDefinition <$> go target
    ExtendedRecordDefinition base members -> ExtendedRecordDefinition <$> go base <*> fields members
    RefinedDefinition base condition -> (`RefinedDefinition` condition) <$> go base
    InvalidDefinition -> pure held
  payload held = case held of
    TuplePayload members -> TuplePayload <$> traverse go members
    RecordPayload members -> RecordPayload <$> fields members
    UnitPayload -> pure held

{-| Replace every type name written in a type, in source order. -}
traverseTypeNames
  :: Applicative f => (Span -> ModuleName -> f ModuleName) -> Located TypeSyntax -> f (Located TypeSyntax)
traverseTypeNames step = go
 where
  go (Located at syntax) = Located at <$> case syntax of
    NamedType path args -> NamedType <$> step at path <*> traverse go args
    DynamicType path -> DynamicType <$> step at path
    ReferenceType mutable inner -> ReferenceType mutable <$> go inner
    TupleType members -> TupleType <$> traverse go members
    FunctionType async parameters result -> FunctionType async <$> traverse go parameters <*> go result
    UnsafeType capabilities inner -> UnsafeType capabilities <$> go inner
    UnitType -> pure syntax
    InvalidType -> pure syntax
    TemplateType expr -> TemplateType <$> template expr
  template expr = case expr of
    RecordShapeExpr fields -> RecordShapeExpr <$> traverse (traverseLocated field) fields
    ConditionalTypeExpr a b c d -> ConditionalTypeExpr <$> go a <*> go b <*> go c <*> go d
    InferTypeExpr name bound -> InferTypeExpr name <$> traverse go bound
    WithoutTypeExpr inner keys -> (`WithoutTypeExpr` keys) <$> go inner
    OnlyTypeExpr inner keys -> (`OnlyTypeExpr` keys) <$> go inner
    MapFieldsTypeExpr key source kept value ->
      MapFieldsTypeExpr key <$> go source <*> traverse fieldFilter kept <*> go value
    FieldLookupTypeExpr inner name -> (`FieldLookupTypeExpr` name) <$> go inner
    VariadicFnTypeExpr async name result -> VariadicFnTypeExpr async name <$> go result
    ExtendsBoundExpr inner -> ExtendsBoundExpr <$> go inner
    MergeTypeExpr left right -> MergeTypeExpr <$> go left <*> go right
    SpreadTypeExpr inner -> SpreadTypeExpr <$> go inner
    KeySetTypeExpr _ -> pure expr
    TypeOfExpr _ -> pure expr
    StringLiteralTypeExpr _ -> pure expr
  field value = (\held -> value{fieldType = held}) <$> go (fieldType value)
  fieldFilter kept = case kept of
    FilterExtends negated subject bound -> FilterExtends negated <$> go subject <*> go bound
    FilterMutable _ _ -> pure kept

{-| Names a type binds itself: `infer` variables, comprehension keys and
    variadic parameter names. -}
typeBinders :: Located TypeSyntax -> [Text]
typeBinders (Located _ syntax) = case syntax of
  NamedType _ args -> concatMap typeBinders args
  ReferenceType _ inner -> typeBinders inner
  TupleType members -> concatMap typeBinders members
  FunctionType _ parameters result -> concatMap typeBinders parameters <> typeBinders result
  UnsafeType _ inner -> typeBinders inner
  TemplateType expr -> inTemplate expr
  _ -> []
 where
  inTemplate expr = case expr of
    RecordShapeExpr fields -> concatMap (typeBinders . fieldType . locatedValue) fields
    ConditionalTypeExpr a b c d -> concatMap typeBinders [a, b, c, d]
    InferTypeExpr name bound -> locatedValue name : foldMap typeBinders bound
    WithoutTypeExpr inner _ -> typeBinders inner
    OnlyTypeExpr inner _ -> typeBinders inner
    MapFieldsTypeExpr key source kept value ->
      locatedValue key : typeBinders source <> foldMap inFilter kept <> typeBinders value
    FieldLookupTypeExpr inner _ -> typeBinders inner
    VariadicFnTypeExpr _ name result -> foldMap (pure . locatedValue) name <> typeBinders result
    ExtendsBoundExpr inner -> typeBinders inner
    MergeTypeExpr left right -> typeBinders left <> typeBinders right
    SpreadTypeExpr inner -> typeBinders inner
    _ -> []
  inFilter kept = case kept of
    FilterExtends _ subject bound -> typeBinders subject <> typeBinders bound
    FilterMutable _ _ -> []
