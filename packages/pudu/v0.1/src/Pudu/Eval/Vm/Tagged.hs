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
import Pudu.Eval.Vm.Tagged.Isa (opHalt)
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), platformInt)
import Pudu.Eval.Vm.Tagged.Loops (emitForArray, emitForRange, emitLoop, emitWhile, whileLetBody)
import Pudu.Eval.Vm.Tagged.Reason (fallbackReason, readsOf, readsOfBlock)
import Pudu.Eval.Vm.Tagged.Function (planTaggedFunction)
import Pudu.Eval.Vm.Tagged.Run (executeTaggedFunction, executeTaggedRegion)
import Pudu.Eval.Vm.Tagged.State (Layout, TState, TaggedRegion (..), finishRegion, initTState, tEmit)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Block, Expression (..))
import Pudu.Source (Span)

-- | The answer kind of a function region; a loop region has none.
taggedResult :: TaggedRegion -> Maybe TaggedKind
taggedResult = trResult

taggedWrittenNames :: TaggedRegion -> Set Text
taggedWrittenNames = trWrittenNames

-- | Ends a planned loop with the halt its exits jump to.
halted :: Span -> Layout -> Maybe TState -> Maybe TaggedRegion
halted sp layout planned = planned >>= finishRegion sp layout . tEmit Nothing opHalt 0 0 0

planTaggedWhile :: Span -> Layout -> Located Expression -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedWhile sp layout cond body =
  halted sp layout <$> emitWhile emitter layout sp cond body (fresh layout 0)

planTaggedInfiniteLoop :: Span -> Layout -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedInfiniteLoop sp layout body =
  halted sp layout <$> emitLoop emitter layout sp body (fresh layout 0)

{-| The bounds are packed after the outer bindings, under names no program
    can spell, so one plan serves every entry whatever the bounds. -}
planTaggedForRange :: Span -> Layout -> Maybe Text -> Bool -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedForRange sp layout mVar inclusive body =
  halted sp layout <$> emitForRange emitter withBounds sp mVar (bound lowName) inclusive (bound highName) body (fresh layout 2)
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
  halted sp layout <$> emitForArray emitter withIterated sp mVar iterated body (fresh layout 1)
 where
  iteratedName = "#iterated"
  withIterated = Map.insert iteratedName (Map.size layout, KindArray elemKind) layout
  iterated = Located sp (NameExpression (iteratedName :| []))

fresh :: Layout -> Int -> TState
fresh layout extra = initTState (Map.size layout) (Map.size layout + extra)

-- | Whether a plan kept from an earlier entry still inlines what its called names hold now.
taggedPlanHolds :: TaggedRegion -> Evaluator Bool
taggedPlanHolds region = inlinedStill (trInlined region)
