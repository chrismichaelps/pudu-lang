{-| @Program.Expand.ShapeKey — the position-free signature of a record shape.

    Two record shapes that template expansion produces are one type exactly
    when their keys are equal: the key spells every field's mutability, name,
    and type, and ignores where any of it was written. -}
module Pudu.Frontend.Expand.ShapeKey
  ( recordKey
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Syntax.Located (Located (..), locatedValue)
import Pudu.Frontend.Syntax.Tree
  ( FieldDeclaration (..)
  , TemplateFieldFilter (..)
  , TemplateKeyTarget (..)
  , TemplateTypeExpr (..)
  , TypeSyntax (..)
  )

{-| The key of a record shape with these fields, in declaration order. -}
recordKey :: [Located FieldDeclaration] -> Text
recordKey = Text.intercalate ";" . map (field . locatedValue)

field :: FieldDeclaration -> Text
field fd =
  (if fieldMutable fd then "mut " else "")
    <> locatedValue (fieldName fd)
    <> ":"
    <> typeKey (fieldType fd)

typeKey :: Located TypeSyntax -> Text
typeKey (Located _ t) = case t of
  NamedType path args -> node "N" (tshow path : map typeKey args)
  DynamicType path -> node "D" [tshow path]
  ReferenceType m inner -> node "R" [tshow m, typeKey inner]
  TupleType ts -> node "T" (map typeKey ts)
  FunctionType a ps r -> node "F" (tshow a : typeKey r : map typeKey ps)
  UnsafeType caps inner -> node "U" (typeKey inner : map (tshow . locatedValue) caps)
  UnitType -> "()"
  InvalidType -> "!"
  TemplateType e -> exprKey e

exprKey :: TemplateTypeExpr -> Text
exprKey e = case e of
  RecordShapeExpr fs -> node "rec" [recordKey fs]
  ConditionalTypeExpr a b c d -> node "if" (map typeKey [a, b, c, d])
  InferTypeExpr n b -> node "infer" (locatedValue n : maybe [] (pure . typeKey) b)
  WithoutTypeExpr s k -> node "without" [typeKey s, targetKey k]
  OnlyTypeExpr s k -> node "only" [typeKey s, targetKey k]
  KeySetTypeExpr ks -> node "keys" (map locatedValue ks)
  MapFieldsTypeExpr k s f v -> node "for" (locatedValue k : typeKey s : typeKey v : maybe [] (pure . filterKey) f)
  FieldLookupTypeExpr s k -> node "at" [typeKey s, locatedValue k]
  VariadicFnTypeExpr a n r -> node "variadic" (tshow a : typeKey r : maybe [] (pure . locatedValue) n)
  ExtendsBoundExpr b -> node "bound" [typeKey b]
  TypeOfExpr n -> node "typeof" [locatedValue n]
  MergeTypeExpr a b -> node "&" [typeKey a, typeKey b]
  StringLiteralTypeExpr s -> node "str" [tshow s]
  SpreadTypeExpr s -> node ".." [typeKey s]

targetKey :: TemplateKeyTarget -> Text
targetKey k = case k of
  KeyParamTarget n -> node "param" [locatedValue n]
  KeyListTarget ns -> node "list" (map locatedValue ns)

filterKey :: TemplateFieldFilter -> Text
filterKey f = case f of
  FilterExtends neg a b -> node "extends" [tshow neg, typeKey a, typeKey b]
  FilterMutable neg n -> node "mut" [tshow neg, locatedValue n]

node :: Text -> [Text] -> Text
node tag parts = tag <> "(" <> Text.intercalate "," parts <> ")"

tshow :: Show a => a -> Text
tshow = Text.pack . show
