{-| @Eval.Collection.Module — how many cores collect memory -}
module Pudu.Eval.Collection (shareCollection) where

import Control.Monad (when)
import Data.Word (Word32)
import GHC.Conc (getNumCapabilities)

foreign import ccall unsafe "pudu_collect_together"
  collectTogether :: Word32 -> IO ()

{-| Collect on several cores from now on.

    A collection stops every thread, so threads that allocate wait for it
    together, and one core doing the work makes each of them wait for all of
    it. A program with one thread has less to collect than waking the other
    cores costs, so this is asked for when a program starts a thread. -}
shareCollection :: IO ()
shareCollection = do
  cores <- getNumCapabilities
  when (cores > 1) (collectTogether (fromIntegral (max 2 (cores `div` 2))))
