{-| @Eval.Watch.Module — tells whoever watches a run where it is -}
module Pudu.Eval.Watch
  ( beingWatched
  , besideStopped
  , entering
  , inStopped
  , localValues
  , reaching
  , withoutBeside
  , watchedBy
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Pudu.Eval.Env
  ( Env (..)
  , Eval (..)
  , Evaluator (..)
  , Fixed (..)
  , Passage (..)
  , Watch (..)
  , changeFixed
  )
import Pudu.Eval.Frame (frameSnapshot)
import Pudu.Eval.Value (Frame (..), Value)
import Pudu.Source (Span)

beingWatched :: Evaluator Bool
beingWatched = Evaluator $ \env -> pure (Done (maybe False (const True) (fixedWatch (envFixed env))) env)

{-| Run an action with someone told of every statement its calls reach. Loops
    run in the evaluator meanwhile, which is what visits statements one by one. -}
watchedBy :: Watch -> Evaluator a -> Evaluator a
watchedBy watch (Evaluator action) = Evaluator $ \env -> do
  let fixed = envFixed env
      restored = changeFixed (\held -> held{fixedWatch = fixedWatch fixed, fixedVm = fixedVm fixed})
  outcome <- action (changeFixed (\held -> held{fixedWatch = Just watch, fixedVm = False}) env)
  pure (leaving restored outcome)

{-| Run the body of a named function. The calls outside it are the run's again
    when the body ends, however it ends. -}
entering :: Text -> Bool -> Evaluator a -> Evaluator a
entering name expression (Evaluator body) = Evaluator $ \env -> case fixedWatch (envFixed env) of
  Nothing -> body env
  Just watch -> do
    let inside = watch{watchPassages = Passage name Nothing Nothing expression : watchPassages watch}
    leaving (withWatch (Just watch)) <$> body (withWatch (Just inside) env)

{-| Run one statement of a function, or the expression that is its body. A
    statement of no function is the reader's own entry, and tells nobody. -}
reaching :: Span -> Evaluator a -> Evaluator a
reaching at (Evaluator statement) = Evaluator $ \env -> case fixedWatch (envFixed env) of
  Just watch | current : outer <- watchPassages watch -> do
    let passages = current{passageAt = Just at, passageBefore = passageAt current} : outer
    ready <- watchReached watch passages (withWatch (Just watch{watchPassages = passages}) env)
    outcome <- statement ready
    case outcome of
      Aborted stop -> watchFailed watch passages stop ready
      _ -> pure ()
    pure outcome
  _ -> statement env

withWatch :: Maybe Watch -> Env -> Env
withWatch watch = changeFixed (\fixed -> fixed{fixedWatch = watch})

leaving :: (Env -> Env) -> Eval a -> Eval a
leaving change outcome = case outcome of
  Done value env -> Done value (change env)
  Unwound transfer env -> Unwound transfer (change env)
  Aborted stop -> Aborted stop

{-| A stopped environment with room of its own for what the reader binds there,
    so that nothing the program reads by name is hidden from it afterwards. -}
besideStopped :: Env -> Env
besideStopped env = env{envFrames = MapFrame Map.empty : envFrames env, envFrameCount = envFrameCount env + 1}

{-| The environment a run goes on in: what the reader assigned stays, and what
    the reader bound goes. -}
withoutBeside :: Env -> Env
withoutBeside env = env{envFrames = drop 1 (envFrames env), envFrameCount = envFrameCount env - 1}

{-| Run an action in a stopped environment, telling nobody of it. The answer is
    the environment the action left, for the run to go on in. -}
inStopped :: Evaluator a -> Env -> IO (Eval a)
inStopped (Evaluator action) env = leaving (withWatch (fixedWatch (envFixed env))) <$> action (withWatch Nothing env)

{-| What the call a stopped environment is in has bound, by name. -}
localValues :: Env -> IO (Map Text Value)
localValues env = Map.unions <$> mapM frameSnapshot (take (envFrameCount env - envModuleDepth env) (envFrames env))
