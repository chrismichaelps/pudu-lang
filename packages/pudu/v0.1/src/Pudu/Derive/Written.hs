{-| @Derive.Written — an attribute's literal as a value of the field it annotates -}
module Pudu.Derive.Written (writtenValue) where

import qualified Data.List.NonEmpty as NonEmpty
import Data.Text (Text)
import Pudu.Derive.Context (attributes)
import Pudu.Derive.State (Residual, generated, refuse)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Attribute (..), Expression (..), FieldDeclaration (..) )
import Pudu.Source (Span)
import Pudu.Type.Env (emptyDeclared)
import Pudu.Type.FieldLiteral (FieldValue (..), Reading (..), readFieldLiteral)
import Pudu.Type.Formation (formBoundType)

{-| `Some` of the value when the field's type settles the literal; `None` when
    the attribute is absent or only the field's own reader can tell. -}
writtenValue :: Span -> FieldDeclaration -> Text -> Residual (Located Expression)
writtenValue at field key = case attributes (fieldAttributes field) key of
  [] -> value Absent
  [Located _ attribute] | [Located _ held] <- attributeArguments attribute ->
    case readFieldLiteral (formBoundType emptyDeclared [] (fieldType field)) held of
      Denotes denoted -> value (Present denoted)
      _ -> value Absent
  [_] -> refuse at "literal requires exactly one attribute literal"
  _ : Located twice _ : _ -> refuse twice ("@" <> key <> " is written twice on " <> locatedValue (fieldName field))
 where
  out = generated at
  named name = out (NameExpression (NonEmpty.singleton name))
  value denoted = case denoted of
    Plain held -> out (LiteralExpression held)
    Negative held -> out (LiteralExpression held) >>= out . UnaryExpression "-"
    Present held -> do
      some <- named "Some"
      inner <- value held
      out (CallExpression some [inner])
    Absent -> named "None"
