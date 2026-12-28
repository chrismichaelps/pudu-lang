{-| @Eval.Outside — whether a run learned anything from outside its program.

    A program whose run asked nothing of the machine it ran on answers the same
    whenever it runs again. The note is one for the process and is set by any
    operation not listed as repeatable, so one added to the runtime later
    counts as reaching outside until it is listed. -}
module Pudu.Eval.Outside
  ( forgetOutside
  , noteOutside
  , reachedOutside
  , repeatable
  ) where

import Data.IORef (IORef, newIORef, readIORef, writeIORef)
import Pudu.Eval.Value (Builtin (..))
import System.IO.Unsafe (unsafePerformIO)

reached :: IORef Bool
reached = unsafePerformIO (newIORef False)
{-# NOINLINE reached #-}

{-| Start watching a run. Runs that are watched take turns. -}
forgetOutside :: IO ()
forgetOutside = writeIORef reached False

noteOutside :: IO ()
noteOutside = writeIORef reached True

reachedOutside :: IO Bool
reachedOutside = readIORef reached

{-| Whether an effect does the same each time a program performs it: writing to
    the program's own two streams, compressing bytes, catching a failure, and
    the cells and locks of a single thread. Starting a thread is not among
    them, since the order threads run in is the machine's, and neither is
    anything that waits for a time. -}
repeatable :: Builtin -> Bool
repeatable builtin = case builtin of
  PrintBuiltin -> True
  PrintErrorBuiltin -> True
  PrintPartBuiltin -> True
  PrintErrorPartBuiltin -> True
  DeflateBuiltin -> True
  InflateBuiltin -> True
  GzipCompressBuiltin -> True
  GzipDecompressBuiltin -> True
  AttemptActionBuiltin -> True
  AttemptTracedBuiltin -> True
  PathSeparatorsBuiltin -> True
  SearchSeparatorBuiltin -> True
  CellOpenBuiltin -> True
  CellGetBuiltin -> True
  CellSwapBuiltin -> True
  CellDisposeBuiltin -> True
  MutexOpenBuiltin -> True
  MutexAcquireBuiltin -> True
  MutexReleaseBuiltin -> True
  MutexDisposeBuiltin -> True
  MutexCloseBuiltin -> True
  AtomicOpenBuiltin -> True
  AtomicLoadBuiltin -> True
  AtomicStoreBuiltin -> True
  AtomicSwapBuiltin -> True
  AtomicFetchAddBuiltin -> True
  AtomicCompareExchangeBuiltin -> True
  AtomicDisposeBuiltin -> True
  RwLockOpenBuiltin -> True
  RwLockReadAcquireBuiltin -> True
  RwLockReadReleaseBuiltin -> True
  RwLockWriteAcquireBuiltin -> True
  RwLockWriteReleaseBuiltin -> True
  RwLockDisposeBuiltin -> True
  _ -> False
