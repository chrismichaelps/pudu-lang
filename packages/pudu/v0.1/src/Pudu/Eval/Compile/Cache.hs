{-| @Pudu.Eval.Compile.Cache.Module — compiled function bodies kept for a run -}
module Pudu.Eval.Compile.Cache
  ( compiledBody
  ) where

import Data.IORef (IORef, atomicModifyIORef', readIORef)
import Data.IntMap.Strict (IntMap)
import qualified Data.IntMap.Strict as IntMap
import Pudu.Eval.Env (Evaluator, runtimeIO)
import Pudu.Eval.State (Prepared)
import Pudu.Source (Span, spanStart, unOffset)

{-| A function's body compiled, read from the run's cache when it was compiled
    before. A body is found by where it starts, and the few that start alike in
    different sources by their whole span. The cache is shared by every thread
    of the run, so it is updated atomically; two threads compiling the same body
    at once both answer a correct compilation and one of them is kept. -}
compiledBody :: IORef (IntMap [(Span, Prepared)]) -> Span -> Evaluator Prepared -> Evaluator Prepared
compiledBody cache bodySpan compile = do
  held <- runtimeIO (readIORef cache)
  case IntMap.lookup start held >>= lookup bodySpan of
    Just prepared -> pure prepared
    Nothing -> do
      prepared <- compile
      runtimeIO (atomicModifyIORef' cache (\known -> (IntMap.insertWith (<>) start [(bodySpan, prepared)] known, ())))
      pure prepared
 where
  start = unOffset (spanStart bodySpan)
