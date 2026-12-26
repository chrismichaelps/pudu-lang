{-| @Eval.Loop.PlanCache — Layer 1: plans kept across the entries of one run.
    A tagged plan depends only on its loop body and the kinds it is entered
    with, so an entry with the same kinds reuses it, a refusal included. The
    other planners keep only their refusals: a refusal kept too long costs
    speed, never an answer. The cache belongs to one run: a different run
    replaces it. -}
module Pudu.Eval.Loop.PlanCache (Planner (..), cachedPlan, refusedAlready, unlessRefused) where

import Data.IORef (IORef, atomicModifyIORef', newIORef, readIORef)
import qualified Data.Map.Strict as Map
import Data.Unique (Unique)
import Pudu.Eval.Env (Env (..), Eval (..), Evaluator (..), callLimit, envVmRun)
import Pudu.Eval.Vm.Tagged (TaggedKind, TaggedRegion, taggedPlanHolds)
import Pudu.Source (Span)
import System.IO.Unsafe (unsafePerformIO)

{-| What a region stands for, as the spans that identify it, the kinds of what it is entered with, and whether the call
    depth already stops inlining, which changes what plans. -}
data Key = Key ![Span] ![TaggedKind] !Bool
  deriving stock (Eq, Ord)

{-| The planners whose refusals are kept. The tagged planner's answer also
    depends on the kinds a loop is entered with, so a loop is given up on only
    after it refused several entries. -}
data Planner = UnboxedPlanner | BoxedPlanner | TaggedPlanner
  deriving stock (Eq, Ord)

-- | How many refusals of one loop body a planner takes before it stops trying, by planner.
refusalsKept :: Map.Map Planner Int
refusalsKept = Map.fromList [(UnboxedPlanner, 1), (BoxedPlanner, 1), (TaggedPlanner, 4)]

data Plans = Plans
  { tagged :: !(Map.Map Key (Maybe TaggedRegion))
  , refusals :: !(Map.Map (Planner, Span, Bool) Int)
  }

store :: IORef (Maybe (Unique, Plans))
store = unsafePerformIO (newIORef Nothing)
{-# NOINLINE store #-}

{-| The plan for `body` entered with `kinds`: kept from an earlier entry while
    every name it inlined still holds the same function, else made by `plan`
    and kept. -}
cachedPlan :: [Span] -> [TaggedKind] -> Evaluator (Maybe TaggedRegion) -> Evaluator (Maybe TaggedRegion)
cachedPlan body kinds (Evaluator plan) = Evaluator $ \env -> case envVmRun env of
  Nothing -> plan env
  Just run -> do
    let key = Key body kinds (envDepth env >= callLimit)
        fresh = do
          made <- plan env
          case made of
            Done found _ -> atomicModifyIORef' store (\current -> (Just (keep run key found current), ()))
            _ -> pure ()
          pure made
    held <- readIORef store
    case held of
      Just (owner, plans) | owner == run, Just found <- Map.lookup key (tagged plans) -> case found of
        Nothing -> pure (Done Nothing env)
        Just region -> do
          let Evaluator check = taggedPlanHolds region
          checked <- check env
          case checked of
            Done True _ -> pure (Done found env)
            _ -> fresh
      _ -> fresh
 where
  keep run key found current =
    (run, (ofRun run current){tagged = Map.insert key found (tagged (ofRun run current))})

-- | The plans held for `run`, none when they belong to another.
ofRun :: Unique -> Maybe (Unique, Plans) -> Plans
ofRun run current = case current of
  Just (owner, plans) | owner == run -> plans
  _ -> Plans Map.empty Map.empty

-- | Whether `planner` has refused `body` as often as it allows in this run.
refusedAlready :: Planner -> Span -> Evaluator Bool
refusedAlready planner body = Evaluator $ \env -> case envVmRun env of
  Nothing -> pure (Done False env)
  Just run -> do
    held <- readIORef store
    let count = Map.findWithDefault 0 (planner, body, envDepth env >= callLimit) (refusals (ofRun run held))
    pure (Done (count >= Map.findWithDefault 1 planner refusalsKept) env)

-- | `plan`'s answer, skipped as `Nothing` once `refusedAlready`.
unlessRefused :: Planner -> Span -> Evaluator (Maybe a) -> Evaluator (Maybe a)
unlessRefused planner body (Evaluator plan) = refusedAlready planner body >>= \refused ->
  if refused then pure Nothing else Evaluator $ \env -> case envVmRun env of
    Nothing -> plan env
    Just run -> do
      made <- plan env
      case made of
        Done Nothing _ ->
          atomicModifyIORef' store $ \current ->
            let plans = ofRun run current
                key = (planner, body, envDepth env >= callLimit)
             in (Just (run, plans{refusals = Map.insertWith (+) key 1 (refusals plans)}), ())
        _ -> pure ()
      pure made
