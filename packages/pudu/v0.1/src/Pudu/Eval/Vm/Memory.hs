{-| @Eval.Vm.Memory — Layer 1: the working memory of engine runs, kept
    between them.

    A block belongs to one run at a time: taking it removes it from what is
    kept, and it is put back once the run has ended. A run that ends by an
    exception does not put its block back, and the collector frees it. -}
module Pudu.Eval.Vm.Memory (withMemory) where

import Data.IORef (IORef, atomicModifyIORef', newIORef)
import Data.List (insertBy)
import Data.Ord (Down (..), comparing)
import Data.Word (Word8)
import Foreign.ForeignPtr (ForeignPtr, mallocForeignPtrBytes, withForeignPtr)
import Foreign.Ptr (Ptr)
import System.IO.Unsafe (unsafePerformIO)

-- | Memory no run is using, with its size in bytes.
data Block = Block
  { blockBytes :: !Int
  , blockStart :: !(ForeignPtr Word8)
  }

-- | The largest block kept after its run, and how many are kept.
keptBytes, keptBlocks :: Int
keptBytes = 4 * 1024 * 1024
keptBlocks = 16

-- | The blocks kept, largest first.
store :: IORef [Block]
store = unsafePerformIO (newIORef [])
{-# NOINLINE store #-}

{-| Runs `action` with at least `wanted` bytes, and with how many there are. The
    largest kept block is given, so a loop entered again has the room that
    its last run grew to. Nothing in the memory is cleared. -}
withMemory :: Int -> (Int -> Ptr Word8 -> IO a) -> IO a
withMemory wanted action = do
  kept <- atomicModifyIORef' store taken
  block <- maybe (Block wanted <$> mallocForeignPtrBytes wanted) pure kept
  answer <- withForeignPtr (blockStart block) (action (blockBytes block))
  if blockBytes block > keptBytes then pure () else atomicModifyIORef' store (\blocks -> (returned block blocks, ()))
  pure answer
 where
  taken (largest : rest) | blockBytes largest >= wanted = (rest, Just largest)
  taken blocks = (blocks, Nothing)
  returned block = take keptBlocks . insertBy (comparing (Down . blockBytes)) block
