{-| @Runtime.SwissTable — the flat table's shared identity: the key hash, the
    control bytes and the rule that decides when a table is rebuilt.

    The evaluator applies these in `Pudu.Eval.SwissTable` and the native
    runtime states the same rule in `Backend.Runtime.Kernel.Swiss`, so a
    program places every pair in the same slot on both paths. -}
module Pudu.Runtime.SwissTable
  ( ctrlEmpty
  , ctrlDeleted
  , h2Fingerprint
  , hashWord64
  , needsRebuild
  , rebuiltCapacity
  ) where

import Data.Bits ((.&.), shiftR, xor)
import Data.Word (Word8, Word64)

ctrlEmpty :: Word8
ctrlEmpty = 0xFF

ctrlDeleted :: Word8
ctrlDeleted = 0xFE

h2Fingerprint :: Word64 -> Word8
h2Fingerprint h = fromIntegral ((h `shiftR` 57) .&. 0x7F)

hashWord64 :: Word64 -> Word64
hashWord64 w =
  let w1 = (w `xor` (w `shiftR` 30)) * 0xBF58476D1CE4E5B9
      w2 = (w1 `xor` (w1 `shiftR` 27)) * 0x94D049BB133111EB
   in w2 `xor` (w2 `shiftR` 31)

{-| Whether placing one more new key would leave fewer than a quarter of the
    slots empty. Removed slots count as used: a probe passes over them, and a
    table whose empty slots are all gone can no longer end a probe. -}
needsRebuild :: Int -> Int -> Int -> Bool
needsRebuild capacity count deleted = (count + deleted + 1) * 4 > capacity * 3

{-| The capacity a rebuild places the live pairs into: double when they would
    fill more than half the table, otherwise the same, which only clears the
    removed slots. The answer is a power of two of at least sixteen, so a
    table built by hand with any other capacity becomes a sound one. -}
rebuiltCapacity :: Int -> Int -> Int
rebuiltCapacity capacity count = atLeast 16
 where
  wanted = if (count + 1) * 2 > capacity then capacity * 2 else capacity
  atLeast c = if c >= wanted then c else atLeast (c * 2)
