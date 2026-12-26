{-| @Eval.Vm.Tagged — Layer 5: the tagged VM as the loop kernel sees it.
    Plans a pure `while`, `loop`, range `for` or array `for`, or a whole
    function that calls itself, into bytecode for `pudu_vm_exec_tagged`, and
    runs the plan. A region that does not plan is
    left to the evaluator. -}
module Pudu.Eval.Vm.Tagged
  ( TaggedKind (..)
  , TaggedRegion
  , executeTaggedRegion
  , fallbackReason
  , inputKind
  , executeTaggedFunction
  , planTaggedForArray
  , planTaggedFunction
  , planTaggedForRange
  , planTaggedInfiniteLoop
  , planTaggedWhile
  , readsOf
  , readsOfBlock
  , taggedPlanHolds
  , taggedResult
  , taggedWrittenNames
  , whileLetBody
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import Data.Text (Text)
import Pudu.Eval.Env (Evaluator)
import Pudu.Eval.Vm.Tagged.Call (inlinedStill)
import Pudu.Eval.Vm.Tagged.Emit (emitter)
import Pudu.Eval.Vm.Tagged.Inputs (inputKind)
import Pudu.Eval.Vm.Tagged.Isa (opJmp, opMov)
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), platformInt)
import Pudu.Eval.Vm.Tagged.Loops (emitForArray, emitForRange, emitLoop, emitWhile, whileLetBody)
import Pudu.Eval.Vm.Tagged.Reason (fallbackReason, readsOf, readsOfBlock)
import Pudu.Eval.Vm.Tagged.Function (planTaggedFunction)
import Pudu.Eval.Vm.Tagged.Run (executeTaggedFunction, executeTaggedRegion)
import Pudu.Eval.Vm.Tagged.State
  (Layout, Returned (..), TState (..), TaggedConst (..), TaggedRegion (..), finishRegion, initTState, tAlloc, tConst, tEmit, tHalt, tPatchAll)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Block, Expression (..))
import Pudu.Source (Span)

-- | The answer kind of a function region; a loop region has none.
taggedResult :: TaggedRegion -> Maybe TaggedKind
taggedResult = trResult

taggedWrittenNames :: TaggedRegion -> Set Text
taggedWrittenNames = trWrittenNames

{-| Ends a planned loop with the halt its exits jump to. In a loop that
    returns, both ways out first set a register that tells them apart. The halt
    is the only one and the last instruction, which is where a program ends for
    the native translation. -}
halted :: Span -> Layout -> Maybe TState -> Maybe TaggedRegion
halted sp layout planned = do
  st <- planned
  case (tReturnJumps st, tReturnDst st) of
    (jumps@(_ : _), Just (rValue, kind)) -> do
      (rDid, st1) <- tAlloc st
      (rNo, st2) <- tConst (CBool False) st1
      (rYes, st3) <- tConst (CBool True) st2
      let over = tPc st3 + 1
          st4 = tEmit Nothing opJmp 0 0 0 (tEmit Nothing opMov rDid rNo 0 st3)
          st5 = tEmit Nothing opMov rDid rYes 0 (tPatchAll jumps (tPc st4) st4)
      region <- finishRegion sp layout (tHalt (max (Map.size layout) (fromIntegral rValue + 1)) rDid (tPatchAll [over] (tPc st5) st5))
      pure region{trReturned = Just (Returned (fromIntegral rDid) (fromIntegral rValue) kind)}
    _ -> finishRegion sp layout (tHalt (max 1 (Map.size layout)) 0 st)

planTaggedWhile :: Span -> Layout -> Located Expression -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedWhile sp layout cond body =
  halted sp layout <$> entering layout 0 (emitWhile emitter layout sp cond body)

planTaggedInfiniteLoop :: Span -> Layout -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedInfiniteLoop sp layout body =
  halted sp layout <$> entering layout 0 (emitLoop emitter layout sp body)

{-| The bounds are packed after the outer bindings, under names no program
    can spell, so one plan serves every entry whatever the bounds. -}
planTaggedForRange :: Span -> Layout -> Maybe Text -> Bool -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedForRange sp layout mVar inclusive body =
  halted sp layout <$> entering layout 2 (emitForRange emitter withBounds sp mVar (bound lowName) inclusive (bound highName) body)
 where
  lowName = "#low"
  highName = "#high"
  withBounds =
    Map.insert highName (Map.size layout + 1, platformInt) (Map.insert lowName (Map.size layout, platformInt) layout)
  bound name = Located sp (NameExpression (name :| []))

{-| The iterated array is packed after the outer bindings, under a name no
    program can spell, so the nested-loop lowering reads it like any other. -}
planTaggedForArray :: Span -> Layout -> Maybe Text -> TaggedKind -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedForArray sp layout mVar elemKind body =
  halted sp layout <$> entering layout 1 (emitForArray emitter withIterated sp mVar iterated body)
 where
  iteratedName = "#iterated"
  withIterated = Map.insert iteratedName (Map.size layout, KindArray elemKind) layout
  iterated = Located sp (NameExpression (iteratedName :| []))

{-| Lowers a loop from a state whose first registers are the outer bindings and
    `extra` values more, with a register for what a `return` answers. -}
entering :: Layout -> Int -> (TState -> Evaluator (Maybe TState)) -> Evaluator (Maybe TState)
entering layout extra lower = case tAlloc (initTState (Map.size layout) (Map.size layout + extra)) of
  Just (rValue, st) -> lower st{tReturnDst = Just (rValue, Nothing)}
  Nothing -> pure Nothing

-- | Whether a plan kept from an earlier entry still inlines what its called names hold now.
taggedPlanHolds :: TaggedRegion -> Evaluator Bool
taggedPlanHolds region = inlinedStill (trInlined region)
