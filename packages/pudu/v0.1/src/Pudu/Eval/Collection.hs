{-| @Eval.Collection.Module — how a running program collects memory -}
module Pudu.Eval.Collection
  ( allocateSparingly
  , allocateSparinglyFromNow
  , shareCollection
  ) where

import Control.Monad (when)
import Data.Word (Word32)
import GHC.Conc (getNumCapabilities)
import System.Mem (performMinorGC)

foreign import ccall unsafe "pudu_collect_together"
  collectTogether :: Word32 -> IO ()

foreign import ccall unsafe "pudu_allocate_sparingly"
  allocateFrom :: Word32 -> IO ()

{-| Give each core a small allocation area from the next collection on.

    A program that shows a window waits for a person most of the time, so a
    large area is memory it holds and does not use. -}
allocateSparingly :: IO ()
allocateSparingly = allocateFrom windowedAreaMegabytes

{-| The same, in force at once. Memory a large area has touched stays with the
    process, so a program known to show a window asks before it does any work,
    when there is nothing to collect. -}
allocateSparinglyFromNow :: IO ()
allocateSparinglyFromNow = allocateSparingly >> performMinorGC

windowedAreaMegabytes :: Word32
windowedAreaMegabytes = 4

{-| Collect on several cores from now on.

    A collection stops every thread, so threads that allocate wait for it
    together, and one core doing the work makes each of them wait for all of
    it. A program with one thread has less to collect than waking the other
    cores costs, so this is asked for when a program starts a thread. -}
shareCollection :: IO ()
shareCollection = do
  cores <- getNumCapabilities
  when (cores > 1) (collectTogether (fromIntegral (max 2 (cores `div` 2))))
