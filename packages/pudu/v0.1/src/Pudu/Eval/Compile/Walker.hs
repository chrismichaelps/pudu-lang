{-| @Pudu.Eval.Compile.Walker — where a body being compiled keeps its names -}
module Pudu.Eval.Compile.Walker
  ( Code
  , Walker (..)
  , evaluateOwnedCodes
  , keepBindings
  , settledName
  , slotOf
  , turning
  , unmatchedBinding
  , withBindings
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Eval.Call.Needs (CallNeeds)
import Pudu.Eval.Env (Evaluator, abortAt, bind, registerOwnedValue, withFrame, writeSlot)
import Pudu.Eval.Loop (LoopNeeds (..))
import Pudu.Eval.Render (valueKind)
import Pudu.Eval.Value (Value)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Expression, Pattern, Statement)

{-| A body ready to run: every decision the tree walker makes about its syntax
    has been made, and running it only does the work. -}
type Code = Evaluator Value

{-| The tree walker, for every construct the compiler leaves to it.

    Passed in rather than imported, because the walker is the module that
    starts calls, and calls are where compiled bodies are used. -}
data Walker = Walker
  { walkExpression :: Located Expression -> Evaluator Value
  , walkStatement :: Located Statement -> Evaluator ()
  , walkLoopNeeds :: LoopNeeds
  , walkCallNeeds :: CallNeeds
  {-| The positions of the body being compiled, when it runs on slots. -}
  , walkSlots :: Maybe (Map Text Int)
  {-| The names a local may have in the body being compiled, when the body can
      see no other local: it belongs to a function its module declared. -}
  , walkLocals :: Maybe (Set Text)
  }

{-| The slot a name has in the body being compiled. -}
slotOf :: Walker -> Text -> Maybe Int
slotOf walker name = walkSlots walker >>= Map.lookup name

{-| Whether a name can only mean what module scope binds it to. -}
settledName :: Walker -> Text -> Bool
settledName walker name = maybe False (Set.notMember name) (walkLocals walker)

{-| What a loop needs when its body is compiled: a turn's bindings go where the
    body reads them. -}
turning :: Walker -> Code -> LoopNeeds
turning walker turn = (walkLoopNeeds walker){loopBlock = const turn, loopTurn = withBindings (walkSlots walker)}

{-| Run code with a pattern's bindings: written to their slots in a body on
    slots, where every name has one, or in a frame of their own otherwise. -}
withBindings :: Maybe (Map Text Int) -> [(Text, Value)] -> Evaluator a -> Evaluator a
withBindings slots bindings action = case slots of
  Just layout | all ((`Map.member` layout) . fst) bindings -> do
    mapM_ (\(name, value) -> mapM_ (`writeSlot` value) (Map.lookup name layout)) bindings
    action
  _ -> withFrame bindings action

{-| Bind what a pattern bound for the rest of the block. -}
keepBindings :: Walker -> [(Text, Value)] -> Evaluator ()
keepBindings walker = mapM_ (\(name, value) -> maybe (bind name) writeSlot (slotOf walker name) value)

{-| A destructuring binding whose value has another shape than its pattern. -}
unmatchedBinding :: Located Pattern -> Value -> Evaluator ()
unmatchedBinding pattern' value =
  abortAt (Just (locatedSpan pattern')) "E7013"
    ("this pattern does not match the " <> valueKind value <> " it was given")
    (Just "check the number of elements the pattern names against the value")

{-| Run already compiled aggregate operands in source order, registering each
    consumed result before evaluating the next one. -}
evaluateOwnedCodes :: [(Located Expression, Code)] -> Evaluator [Value]
evaluateOwnedCodes [] = pure []
evaluateOwnedCodes ((located, code) : rest) = do
  value <- code
  registerOwnedValue (locatedSpan located) value
  (value :) <$> evaluateOwnedCodes rest
