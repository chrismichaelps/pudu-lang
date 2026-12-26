{-| @Pudu.Eval.Compile.Operation — a binary operator chosen once per site -}
module Pudu.Eval.Compile.Operation (operationFor) where

import Data.Text (Text)
import Pudu.Diagnostic.Arithmetic (CheckedOperation (..))
import Pudu.Eval.Env (Evaluator)
import Pudu.Eval.Operator (checkedResult, combine)
import Pudu.Eval.Value (Value (..))
import Pudu.IntegerLiteral (integerKindMeet)
import Pudu.Source (Span)

{-| What an operator does, chosen once. Two integers are handled here with the
    same checks `combine` makes; every other pairing, and every refusal, is
    `combine`'s, so the two cannot disagree. -}
operationFor :: Span -> Text -> Value -> Value -> Evaluator Value
operationFor spanValue operator = case operator of
  "+" -> arithmetic CheckedAdd (+)
  "-" -> arithmetic CheckedSubtract (-)
  "*" -> arithmetic CheckedMultiply (*)
  "<" -> comparing (<)
  "<=" -> comparing (<=)
  ">" -> comparing (>)
  ">=" -> comparing (>=)
  "==" -> comparing (==)
  "!=" -> comparing (/=)
  "%" -> \left right -> case (left, right) of
    (IntValue leftKind a, IntValue rightKind b)
      | b /= 0 -> pure (IntValue (integerKindMeet leftKind rightKind) (rem a b))
    _ -> combine spanValue operator left right
  _ -> combine spanValue operator
 where
  arithmetic operation apply left right = case (left, right) of
    (IntValue leftKind a, IntValue rightKind b) ->
      checkedResult spanValue (integerKindMeet leftKind rightKind) operation (apply a b)
    _ -> combine spanValue operator left right
  comparing test left right = case (left, right) of
    (IntValue _ a, IntValue _ b) -> pure (BoolValue (test a b))
    _ -> combine spanValue operator left right
