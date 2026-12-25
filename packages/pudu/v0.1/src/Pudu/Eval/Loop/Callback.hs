{-| @Eval.Loop.Callback — Layer 3: `map`, `filter` and `reduce` over an array
    run whole on the tagged VM. Each is written as the `for` it means, so the
    function's body is lowered as a call in any loop is, with the same
    diagnostics and call trace. `Nothing` leaves the call to the evaluator. -}
module Pudu.Eval.Loop.Callback
  ( filterWhole
  , mapWhole
  , reduceWhole
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import Data.Maybe (isJust)
import qualified Data.Sequence as Seq
import Data.Text (Text)
import Pudu.Eval.Env (Env (..), Eval (..), Evaluator (..), callLimit, carriedSums, envDropValue, envEffects, lookupName, withFrame)
import Pudu.Eval.Loop.Tier (tryTaggedAs, whenVm)
import Pudu.Eval.Value (Closure (..), Value (..))
import qualified Pudu.Eval.Vm.Tagged as Tagged
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Block (..), Expression (..), Function (..), Statement (..))
import Pudu.Source (Span)

-- | The names the loop is written over, which no program can spell.
itemName, callName, outName :: Text
itemName = "#item"
callName = "#call"
outName = "#out"

-- | The shortest array worth planning a loop for.
shortest :: Int
shortest = 16

mapWhole :: Span -> Value -> Value -> Evaluator (Maybe Value)
mapWhole at function = overItems at function (ArrayValue Seq.empty) (pushed at (called at [itemName]))

filterWhole :: Span -> Value -> Value -> Evaluator (Maybe Value)
filterWhole at function = overItems at function (ArrayValue Seq.empty) $
  Located at (IfExpression (called at [itemName]) (blockOf at (pushed at (named at itemName))) Nothing)

reduceWhole :: Span -> Value -> Value -> Value -> Evaluator (Maybe Value)
reduceWhole at function initial = overItems at function initial (assigned at (called at [outName, itemName]))

{-| Runs `turn` once for each item, with the answer held in `outName` from
    `initial`. The plan belongs to the call and the function together: one
    call may be given many functions, and one function to many calls. -}
overItems :: Span -> Value -> Value -> Located Expression -> Value -> Evaluator (Maybe Value)
overItems at function initial turn items = case (function, items) of
  (FunctionValue closure, ArrayValue elements)
    | Seq.length elements >= shortest
    , not (isJust (closureSelf closure))
    , null (closureWitnesses closure)
    , Just (Located bodySpan _) <- functionBody (closureFunction closure) ->
        whenVm $ whenOpen $ carriedSums >>= \sums -> case Tagged.classifyValue sums items of
          Just (Tagged.KindArray element) -> withFrame [(callName, function), (outName, initial)] $ do
            let plan layout = Tagged.planTaggedForArray at layout (Just itemName) element body
            planned <- tryTaggedAs bodySpan [at, bodySpan] [outName] [items] body plan
            ran <- maybe (pure Nothing) id planned
            maybe (pure Nothing) (const (lookupName outName)) ran
          _ -> pure Nothing
  _ -> pure Nothing
 where
  body = blockOf at turn

{-| Only where a call may still be made, nothing has to be dropped, and the
    program is running: a folded constant's step limit counts loops alone. -}
whenOpen :: Evaluator (Maybe a) -> Evaluator (Maybe a)
whenOpen (Evaluator attempt) = Evaluator $ \env ->
  if envEffects env && envDepth env < callLimit && not (isJust (envDropValue env))
    then attempt env
    else pure (Done Nothing env)

named :: Span -> Text -> Located Expression
named at name = Located at (NameExpression (name :| []))

called :: Span -> [Text] -> Located Expression
called at names = Located at (CallExpression (named at callName) (map (named at) names))

assigned :: Span -> Located Expression -> Located Expression
assigned at value = Located at (BinaryExpression (named at outName) "=" value)

pushed :: Span -> Located Expression -> Located Expression
pushed at value =
  assigned at (Located at (CallExpression (Located at (MemberExpression (named at outName) (Located at "push"))) [value]))

blockOf :: Span -> Located Expression -> Located Block
blockOf at turn = Located at (Block [Located at (ExpressionStatement turn)] Nothing)
