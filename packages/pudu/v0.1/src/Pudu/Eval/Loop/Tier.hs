{-| @Eval.Loop.Tier — Layer 2: which register VM runs a pure loop region,
    and how its results reach the bindings. The machine-word VM takes a region
    whose bindings are all platform Ints; the tagged VM takes the rest it can
    carry; a region neither takes returns `Nothing` and the caller plans the
    boxed kernel or runs the loop itself. -}
module Pudu.Eval.Loop.Tier
  ( LoopTier (..)
  , ranOn
  , tryTagged
  , tryUnboxed
  , whenVm
  , writable
  ) where

import Data.Maybe (isJust)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Eval.Env (Env (..), Eval (..), Evaluator (..), lookupName, tally, updateExisting)
import Pudu.Eval.Frame (frameLookup)
import Pudu.Eval.Loop.PlanCache (Planner (..), cachedPlan, unlessRefused)
import qualified Pudu.Eval.Loop.Unboxed as Unboxed
import Pudu.Eval.Value (Value (..))
import qualified Pudu.Eval.Vm.Tagged as Tagged
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Block)

-- | Where one entry of a loop ran.
data LoopTier = MachineWordVm | TaggedVm | BoxedKernel | TreeWalker
  deriving stock (Eq, Ord, Show, Enum, Bounded)

-- | The tally each tier records, one per loop entry.
tierLabels :: Map.Map LoopTier Text
tierLabels = Map.fromList
  [ (MachineWordVm, "loop ran: machine-word vm")
  , (TaggedVm, "loop ran: tagged vm")
  , (BoxedKernel, "loop ran: boxed kernel")
  , (TreeWalker, "loop ran: evaluator")
  ]

-- | Records that one loop entry ran on `tier`; free unless the run is tallied.
ranOn :: LoopTier -> Evaluator ()
ranOn tier = mapM_ tally (Map.lookup tier tierLabels)

-- | Nothing at all when the run asked for the evaluator alone.
whenVm :: Evaluator (Maybe a) -> Evaluator (Maybe a)
whenVm attempt = do
  enabled <- Evaluator (\env -> pure (Done (envVm env) env))
  if enabled then attempt else pure Nothing

{-| The machine-word region, when every binding is a platform Int; `orElse`
    otherwise. -}
tryUnboxed
  :: [Text] -> Unboxed.Region -> Evaluator (Maybe (Evaluator (Maybe Value)))
  -> Evaluator (Maybe (Evaluator (Maybe Value)))
tryUnboxed names region orElse = do
  values <- mapM lookupName names
  case sequence values >>= traverse Unboxed.platformIntValue of
    Just ints -> writable (Unboxed.regionWrittenNames region) (Just <$> runUnboxed region ints)
    Nothing -> orElse

{-| The tagged VM's region over `names`, with `extra` values packed after
    them. When the bindings do not classify or the body does not plan, the
    reason is tallied and the answer is `Nothing`. -}
tryTagged
  :: [Text] -> [Value] -> Located Block -> (Map.Map Text (Int, Tagged.TaggedKind) -> Evaluator (Maybe Tagged.TaggedRegion))
  -> Evaluator (Maybe (Evaluator (Maybe Value)))
tryTagged names extra body plan = unlessRefused TaggedPlanner (locatedSpan body) $ do
  values <- mapM lookupName names
  case sequence values of
    Nothing -> pure Nothing
    Just initial -> case (traverse Tagged.classifyValue initial, traverse Tagged.classifyValue extra) of
      (Just kinds, Just extraKinds) -> do
        planned <- cachedPlan (locatedSpan body) (kinds ++ extraKinds) (plan (Map.fromList (zip names (zip [0 ..] kinds))))
        case planned of
          Nothing -> declined (map (,True) names)
          Just region -> writable (Tagged.taggedWrittenNames region) (runTagged region (initial ++ extra))
      _ -> declined (zip names (map (isJust . Tagged.classifyValue) initial))
 where
  declined carried = do
    tally ("vm fallback: " <> Tagged.fallbackReason carried body)
    pure Nothing

-- | `action` when every name it writes is bound in a frame it can update.
writable :: Set Text -> Evaluator (Maybe Value) -> Evaluator (Maybe (Evaluator (Maybe Value)))
writable written run = Evaluator $ \env -> do
  bound <- mapM (boundIn (envFrames env)) (Set.toList written)
  pure (Done (if and bound then Just run else Nothing) env)
 where
  boundIn [] _ = pure False
  boundIn (frame : rest) name = do
    found <- frameLookup name frame
    case found of
      Just _ -> pure True
      Nothing -> boundIn rest name

runTagged :: Tagged.TaggedRegion -> [Value] -> Evaluator (Maybe Value)
runTagged region initial = ranOn TaggedVm >> Evaluator (\env -> do
  outcome <- Tagged.executeTaggedRegion region env initial (not (envEffects env))
  case outcome of
    Nothing -> pure (Done Nothing env)
    Just (Left stopped) -> pure (stoppedAs stopped)
    Just (Right finals) -> commitFinals finals env)

runUnboxed :: Unboxed.Region -> [Integer] -> Evaluator Value
runUnboxed region ints = ranOn MachineWordVm >> Evaluator (\env -> do
  outcome <- Unboxed.executeRegion region env ints (not (envEffects env))
  case outcome of
    Left stopped -> pure stopped
    Right finals -> do
      committed <- commitFinals finals env
      pure $ case committed of
        Done _ env' -> Done UnitValue env'
        Unwound unwind env' -> Unwound unwind env'
        Aborted diagnostic -> Aborted diagnostic)

commitFinals :: [(Text, Value)] -> Env -> IO (Eval (Maybe Value))
commitFinals finals env =
  let Evaluator commit = mapM_ (uncurry updateExisting) finals >> pure (Just UnitValue)
   in commit env

stoppedAs :: Eval Value -> Eval (Maybe Value)
stoppedAs stopped = case stopped of
  Done value env -> Done (Just value) env
  Unwound unwind env -> Unwound unwind env
  Aborted diagnostic -> Aborted diagnostic
