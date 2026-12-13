{-# LANGUAGE ForeignFunctionInterface #-}
{-| @Eval.Checksum.Module — table-driven C11 checksum kernels for `Std.Checksum`. -}
module Pudu.Eval.Checksum
  ( ChecksumKind (..)
  , checksumKindOf
  , checksumUpdate
  ) where

import qualified Data.ByteString as ByteString
import qualified Data.ByteString.Unsafe as BSU
import Data.Int (Int32, Int64)
import Data.Word (Word64, Word8)
import Foreign.Ptr (Ptr, castPtr)
import System.IO.Unsafe (unsafeDupablePerformIO)

foreign import ccall unsafe "pudu_vm_checksum_update"
  c_pudu_vm_checksum_update :: Int32 -> Word64 -> Ptr Word8 -> Int64 -> IO Word64

{-| The algorithms, in the order of the codes `Std.Checksum` passes. A code
    is used rather than a named sum because a wired-in signature cannot
    mention a type a library module declares. -}
data ChecksumKind
  = Crc32Ieee
  | Crc32Castagnoli
  | Crc64Ecma
  | Fnv1a32
  | Fnv1a64
  deriving (Eq, Show)

checksumKindOf :: Integer -> Maybe ChecksumKind
checksumKindOf code = case code of
  0 -> Just Crc32Ieee
  1 -> Just Crc32Castagnoli
  2 -> Just Crc64Ecma
  3 -> Just Fnv1a32
  4 -> Just Fnv1a64
  _ -> Nothing

checksumKindCode :: ChecksumKind -> Int32
checksumKindCode kind = case kind of
  Crc32Ieee -> 0
  Crc32Castagnoli -> 1
  Crc64Ecma -> 2
  Fnv1a32 -> 3
  Fnv1a64 -> 4

{-| The checksum after `previous` of the bytes, delegated to the table-driven
    C11 kernel in `cbits/vm/pudu_vm_checksum.c`. -}
checksumUpdate :: ChecksumKind -> Word64 -> ByteString.ByteString -> Word64
checksumUpdate kind previous bytes
  | ByteString.null bytes = previous
  | otherwise = unsafeDupablePerformIO $
      BSU.unsafeUseAsCStringLen bytes $ \(ptr, len) ->
        c_pudu_vm_checksum_update (checksumKindCode kind) previous (castPtr ptr) (fromIntegral len)
