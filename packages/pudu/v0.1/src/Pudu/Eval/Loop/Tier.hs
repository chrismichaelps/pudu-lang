{-| @Eval.Loop.Tier — Layer 2: which register VM runs a pure loop region,
    and how its results reach the bindings. The machine-word VM takes a region
    whose bindings are all platform Ints; the tagged VM takes the rest it can
    carry; a region neither takes returns `Nothing` and the caller plans the
    boxed kernel or runs the loop itself. -}
module Pudu.Eval.Loop.Tier
  ( LoopTier (..)
  , ranOn
  , tryTagged
  , tryTaggedAs
  , tryTaggedFunction
  , tryUnboxed
  , whenVm
  , writable
  ) where

import Data.Maybe (isJust)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Eval.Env (Env (..), Eval (..), Evaluator (..), Unwind (ReturnUnwind), callLimit, lookupName, tally, updateExisting, envEffects, envVm, envVmRun, withCaptured)
import Pudu.Eval.Frame (frameLookup)
import Pudu.Eval.Loop.PlanCache (Planner (..), cachedPlan, refusedAlready, unlessRefused)
import qualified Pudu.Eval.Loop.Unboxed as Unboxed
import Pudu.Eval.Value (Closure (..), Value (..))
import Pudu.Eval.Vm.Tagged.Qualified (namesOwner)
import qualified Pudu.Eval.Vm.Tagged as Tagged
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Block, Function (..), Parameter (..))
import Pudu.Source (Span)

-- | Where one entry of a loop ran.
data LoopTier = MachineWordVm | TaggedVm | TaggedVmFunction | BoxedKernel | TreeWalker
  deriving stock (Eq, Ord, Show, Enum, Bounded)

-- | The tally each tier records, one per loop entry.
tierLabels :: Map.Map LoopTier Text
tierLabels = Map.fromList
  [ (MachineWordVm, "loop ran: machine-word vm")
  , (TaggedVm, "loop ran: tagged vm")
  , (TaggedVmFunction, "function ran: tagged vm")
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
tryTagged names extra body = tryTaggedAs (locatedSpan body) [locatedSpan body] names extra body

{-| The same, for a region that is not identified by its body alone: refusals
    are counted against `counted`, and plans are kept under `identity`. -}
tryTaggedAs
  :: Span -> [Span] -> [Text] -> [Value] -> Located Block
  -> (Map.Map Text (Int, Tagged.TaggedKind) -> Evaluator (Maybe Tagged.TaggedRegion))
  -> Evaluator (Maybe (Evaluator (Maybe Value)))
tryTaggedAs counted identity mentioned extra body plan = unlessRefused TaggedPlanner counted $ do
  found <- mapM lookupName mentioned
  -- A capitalized name that holds nothing is the module or type a path starts with.
  let (names, values) = unzip [(name, value) | (name, value) <- zip mentioned found, isJust value || not (namesOwner name)]
  case sequence values of
    Nothing -> pure Nothing
    Just initial -> ((,) <$> mapM Tagged.inputKind initial <*> mapM Tagged.inputKind extra) >>= \carriedKinds -> case carriedKinds of
      (carried, given) | Just kinds <- sequence carried, Just extraKinds <- sequence given -> do
        planned <- cachedPlan identity (kinds ++ extraKinds) (plan (Map.fromList (zip names (zip [0 ..] kinds))))
        case planned of
          Nothing -> declined (map (,True) names)
          Just region -> writable (Tagged.taggedWrittenNames region) (runTagged region (initial ++ extra))
      (carried, _) -> declined (zip names (map isJust carried))
 where
  declined carried = do
    tally ("vm fallback: " <> Tagged.fallbackReason carried body)
    pure Nothing

{-| A call of a module function that calls itself, run whole on the tagged
    VM when its arguments classify and its body plans; `Nothing` leaves the
    call to the evaluator. The plan is kept per body and argument kinds, and
    a body that never calls itself is refused once and then left alone. A
    run with no plan cache leaves every call to the evaluator, since every
    call would plan again. Whether the body calls itself is read from the
    closure, where it was worked out once. The body is planned where the
    function was declared, the scope its names belong to. -}
tryTaggedFunction :: Closure -> [(Text, Value)] -> Evaluator (Maybe Value)
tryTaggedFunction closure bindings = whenVm $ Evaluator $ \env -> case selfCalling of
  Just (name, Located bodySpan body, names)
    | envDepth env < callLimit
    , isJust (envVmRun env)
    , Just args <- traverse (`lookup` bindings) names ->
        -- Reading a long argument's kind walks it, so a refused body is left alone first. An argument with
        -- no kind says nothing of the body, and is no refusal.
        let Evaluator attempt = refusedAlready TaggedPlanner bodySpan >>= \refused ->
              if refused then pure Nothing
              else mapM Tagged.inputKind args >>= maybe (pure Nothing) (carried args) . sequence
            carried given kinds = unlessRefused TaggedPlanner bodySpan $ do
              planned <- withCaptured (closureCaptured closure) $
                cachedPlan [bodySpan] kinds (Tagged.planTaggedFunction (isJust (closureCaptured closure)) name bodySpan (zip names kinds) body)
              case planned of
                Just region | Just kind <- Tagged.taggedResult region -> runFunction region kind given
                _ -> pure Nothing
         in attempt env
  _ -> pure (Done Nothing env)
 where
  fn = closureFunction closure
  selfCalling = do
    body <- functionBody fn
    let name = locatedValue (functionName fn)
        names = map (locatedValue . parameterName . locatedValue) (functionParameters fn)
    if closureCallsItself closure && closureSelf closure == Nothing && null (closureWitnesses closure)
        && not (functionAsync fn)
      then Just (name, body, names)
      else Nothing

runFunction :: Tagged.TaggedRegion -> Tagged.TaggedKind -> [Value] -> Evaluator (Maybe Value)
runFunction region kind args = ranOn TaggedVmFunction >> Evaluator (\env -> do
  let frames = callLimit - envDepth env - 2
  outcome <- Tagged.executeTaggedFunction region kind frames env args (not (envEffects env))
  pure $ case outcome of
    Nothing -> Done Nothing env
    Just (Left stopped) -> stoppedAs stopped
    Just (Right answer) -> Done (Just answer) env)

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
    Just (Right (finals, returned)) -> leaving returned <$> commitFinals finals env)
 where
  leaving returned committed = case (returned, committed) of
    (Just value, Done _ env) -> Unwound (ReturnUnwind value) env
    _ -> committed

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
