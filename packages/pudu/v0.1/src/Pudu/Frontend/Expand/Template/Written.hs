{-| @Expand.Template.Written — mistakes a template holds as it is written.

    A template is expanded where it is used, so what is wrong with it in every
    use is found here, in the module that declares it. -}
module Pudu.Frontend.Expand.Template.Written
  ( Mistake (..)
  , conditionMistakes
  , nameMistakes
  ) where

import Data.Functor.Const (Const (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Frontend.Expand.Hygiene (templateBinders)
import Pudu.Frontend.Expand.Names (traverseTypeNames)
import Pudu.Frontend.Expand.Template.Builtin (isBuiltinTemplate)
import Pudu.Frontend.Syntax.Located (Located (..), locatedValue)
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText)
import Pudu.Frontend.Syntax.Tree
import Pudu.Semantic.Prelude (preludeTypeNames, wiredInTypeNames)
import Pudu.Source (Span)

{-| @Expand.TemplateMistake — what is wrong in a template, and where -}
data Mistake = Mistake
  { mistakeSpan :: !Span
  , mistakeName :: !Text
  }
  deriving stock (Eq, Show)

{-| Names in a template that neither it, its module nor the language gives a
    meaning. `known` holds the types, traits and templates the module declares
    or imports by name. A qualified name is left to the module it names. -}
nameMistakes :: Set Text -> Template -> [Mistake]
nameMistakes known template = concatMap unknown (templateTypes template)
 where
  bound = templateBinders template
    <> Set.fromList [locatedValue (templateParamName param) | Located _ param <- templateParams template]
  given = Set.unions [known, bound, Set.fromList (anyType : selfType : preludeTypeNames <> wiredInTypeNames)]
  unknown = getConst . traverseTypeNames (\at path -> Const (judge at path))
  judge at (ModuleName segments) = case NonEmpty.toList segments of
    [name] | not (Set.member name given || isBuiltinTemplate name) -> [Mistake at name]
    _ -> []

{-| The pattern that every type matches. -}
anyType :: Text
anyType = "_"

{-| The type an implementation is for. -}
selfType :: Text
selfType = "Self"

{-| Traits a declaration compares a type with. A template is expanded from how
    types are written, before implementations are known, so it cannot answer. -}
conditionMistakes :: Set Text -> Declaration -> [Mistake]
conditionMistakes traits declaration = concatMap named $ case declaration of
  TemplateDeclaration template ->
    [bound | Located _ param <- templateParams template, Just bound <- [templateParamExtends param]]
      <> concatMap compared (templateTypes template)
  TypeDeclaration value | AliasDefinition target <- locatedValue (typeDefinition value) ->
    concatMap (concatMap compared . typeParamBounds . locatedValue) (typeTypeParams value) <> compared target
  FunctionDeclaration function ->
    concatMap (concatMap compared . typeParamBounds . locatedValue) (functionTypeParams function)
  _ -> []
 where
  named (Located at written) = case written of
    NamedType path [] | Set.member (moduleNameText path) traits -> [Mistake at (moduleNameText path)]
    _ -> []

{-| Every type a template writes: its parameters' bounds and defaults, and its body. -}
templateTypes :: Template -> [Located TypeSyntax]
templateTypes template = concatMap paramTypes (templateParams template) <> bodyTypes (locatedValue (templateBody template))
 where
  paramTypes (Located _ param) = foldMap pure (templateParamExtends param) <> foldMap pure (templateParamDefault param)
  bodyTypes body = case body of
    TemplateTypeBody written -> [written]
    TemplateMatchBody subject arms -> subject : map (templateArmBody . locatedValue) arms

{-| What `extends` compares with, wherever it is written in a type. -}
compared :: Located TypeSyntax -> [Located TypeSyntax]
compared (Located _ syntax) = case syntax of
  NamedType _ arguments -> concatMap compared arguments
  ReferenceType _ inner -> compared inner
  TupleType members -> concatMap compared members
  FunctionType _ inputs result -> concatMap compared inputs <> compared result
  UnsafeType _ inner -> compared inner
  TemplateType written -> case written of
    RecordShapeExpr fields -> concatMap (compared . fieldType . locatedValue) fields
    ConditionalTypeExpr subject wanted yes no -> wanted : concatMap compared [subject, wanted, yes, no]
    InferTypeExpr _ bound -> foldMap comparedWith bound
    WithoutTypeExpr inner _ -> compared inner
    OnlyTypeExpr inner _ -> compared inner
    MapFieldsTypeExpr _ source kept value -> compared source <> foldMap inFilter kept <> compared value
    FieldLookupTypeExpr inner _ -> compared inner
    VariadicFnTypeExpr _ _ result -> compared result
    ExtendsBoundExpr bound -> comparedWith bound
    MergeTypeExpr left right -> compared left <> compared right
    SpreadTypeExpr inner -> compared inner
    KeySetTypeExpr _ -> []
    TypeOfExpr _ -> []
    StringLiteralTypeExpr _ -> []
  DynamicType _ -> []
  UnitType -> []
  InvalidType -> []
 where
  comparedWith bound = bound : compared bound
  inFilter kept = case kept of
    FilterExtends _ subject bound -> compared subject <> comparedWith bound
    FilterMutable _ _ -> []
