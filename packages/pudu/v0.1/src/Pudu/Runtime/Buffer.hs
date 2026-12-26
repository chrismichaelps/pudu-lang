{-| Low-level unboxed contiguous byte buffer operations, independent of evaluator values. -}
module Pudu.Runtime.Buffer
  ( allocateBuffer
  , bufferSize
  , readWord64LE
  , writeWord64LE
  , readInt64LE
  , writeInt64LE
  , readFloat64LE
  , writeFloat64LE
  , readWord32LE
  , writeWord32LE
  , fillBytes
  , compareBytes
  , copyBytes
  , scanWord64
  , xorRepeating
  ) where

import Data.Bits ((.&.), (.|.), shiftL, shiftR, xor)
import qualified Data.ByteString as BS
import qualified Data.ByteString.Internal as Internal
import qualified Data.ByteString.Unsafe as Unsafe
import Data.Int (Int64)
import Data.Word (Word8, Word32, Word64)
import qualified Foreign.Marshal.Utils as Utils
import Foreign.Ptr (Ptr, castPtr, plusPtr)
import Foreign.Storable (peekByteOff, pokeByteOff)
import GHC.Float (castDoubleToWord64, castWord64ToDouble)

{-| Each byte combined with the key's byte at the same place, the key
    repeating; the bytes themselves when the key is empty. The key is laid along
    the answer first, twice as much each time, so the combining goes a word at a
    time whatever the key's length. -}
xorRepeating :: BS.ByteString -> BS.ByteString -> BS.ByteString
xorRepeating bytes key
  | BS.null key || BS.null bytes = bytes
  | otherwise = Internal.unsafeCreate size $ \out ->
      Unsafe.unsafeUseAsCString bytes $ \from -> Unsafe.unsafeUseAsCString key $ \by -> do
        let first = min size (BS.length key)
        Utils.copyBytes out (castPtr by) first
        lay out first
        combineWords out (castPtr from) 0
 where
  size = BS.length bytes
  lay :: Ptr Word8 -> Int -> IO ()
  lay out laid
    | laid >= size = pure ()
    | otherwise = do
        let more = min laid (size - laid)
        Utils.copyBytes (out `plusPtr` laid) out more
        lay out (laid + more)
  combineWords :: Ptr Word8 -> Ptr Word8 -> Int -> IO ()
  combineWords out from at
    | at + 8 > size = combineBytes out from at
    | otherwise = do
        mine <- peekByteOff out at :: IO Word64
        theirs <- peekByteOff from at
        pokeByteOff out at (mine `xor` theirs)
        combineWords out from (at + 8)
  combineBytes :: Ptr Word8 -> Ptr Word8 -> Int -> IO ()
  combineBytes out from at
    | at >= size = pure ()
    | otherwise = do
        mine <- peekByteOff out at :: IO Word8
        theirs <- peekByteOff from at
        pokeByteOff out at (mine `xor` theirs)
        combineBytes out from (at + 1)

{-| Allocate a zero-initialized contiguous byte buffer of length N. -}
allocateBuffer :: Int -> BS.ByteString
allocateBuffer n
  | n <= 0 = BS.empty
  | otherwise = BS.replicate n 0

{-| The byte length of a buffer. -}
bufferSize :: BS.ByteString -> Int
bufferSize = BS.length

{-| Whether @width@ bytes from @offset@ lie inside @size@ bytes. The bound is
    taken by subtracting from the size, so offsets near the Int maximum cannot
    wrap past it. -}
spanFits :: Int -> Int -> Int -> Bool
spanFits size offset width =
  offset >= 0 && width >= 0 && offset <= size && width <= size - offset

{-| Read an unsigned 64-bit word at a byte offset in little-endian byte order. -}
readWord64LE :: BS.ByteString -> Int -> Maybe Word64
readWord64LE bs offset
  | not (spanFits (BS.length bs) offset 8) = Nothing
  | otherwise =
      let b0 = fromIntegral (BS.index bs offset)
          b1 = fromIntegral (BS.index bs (offset + 1))
          b2 = fromIntegral (BS.index bs (offset + 2))
          b3 = fromIntegral (BS.index bs (offset + 3))
          b4 = fromIntegral (BS.index bs (offset + 4))
          b5 = fromIntegral (BS.index bs (offset + 5))
          b6 = fromIntegral (BS.index bs (offset + 6))
          b7 = fromIntegral (BS.index bs (offset + 7))
       in Just
            ( b0
                .|. (b1 `shiftL` 8)
                .|. (b2 `shiftL` 16)
                .|. (b3 `shiftL` 24)
                .|. (b4 `shiftL` 32)
                .|. (b5 `shiftL` 40)
                .|. (b6 `shiftL` 48)
                .|. (b7 `shiftL` 56)
            )

{-| Write an unsigned 64-bit word at a byte offset in little-endian byte order. -}
writeWord64LE :: BS.ByteString -> Int -> Word64 -> Maybe BS.ByteString
writeWord64LE bs offset val
  | not (spanFits (BS.length bs) offset 8) = Nothing
  | otherwise =
      let (before, rest) = BS.splitAt offset bs
          after = BS.drop 8 rest
          bytes =
            BS.pack
              [ fromIntegral (val .&. 0xFF)
              , fromIntegral ((val `shiftR` 8) .&. 0xFF)
              , fromIntegral ((val `shiftR` 16) .&. 0xFF)
              , fromIntegral ((val `shiftR` 24) .&. 0xFF)
              , fromIntegral ((val `shiftR` 32) .&. 0xFF)
              , fromIntegral ((val `shiftR` 40) .&. 0xFF)
              , fromIntegral ((val `shiftR` 48) .&. 0xFF)
              , fromIntegral ((val `shiftR` 56) .&. 0xFF)
              ]
       in Just (BS.concat [before, bytes, after])

{-| Read a signed 64-bit integer at a byte offset in little-endian order. -}
readInt64LE :: BS.ByteString -> Int -> Maybe Int64
readInt64LE bs offset = fromIntegral <$> readWord64LE bs offset

{-| Write a signed 64-bit integer at a byte offset in little-endian order. -}
writeInt64LE :: BS.ByteString -> Int -> Int64 -> Maybe BS.ByteString
writeInt64LE bs offset val = writeWord64LE bs offset (fromIntegral val)

{-| Read an IEEE-754 64-bit floating point number at a byte offset via hardware register bit-cast. -}
readFloat64LE :: BS.ByteString -> Int -> Maybe Double
readFloat64LE bs offset = castWord64ToDouble <$> readWord64LE bs offset

{-| Write an IEEE-754 64-bit floating point number at a byte offset via hardware register bit-cast. -}
writeFloat64LE :: BS.ByteString -> Int -> Double -> Maybe BS.ByteString
writeFloat64LE bs offset val = writeWord64LE bs offset (castDoubleToWord64 val)

{-| Read an unsigned 32-bit integer at a byte offset in little-endian order. -}
readWord32LE :: BS.ByteString -> Int -> Maybe Word32
readWord32LE bs offset
  | not (spanFits (BS.length bs) offset 4) = Nothing
  | otherwise =
      let b0 = fromIntegral (BS.index bs offset)
          b1 = fromIntegral (BS.index bs (offset + 1))
          b2 = fromIntegral (BS.index bs (offset + 2))
          b3 = fromIntegral (BS.index bs (offset + 3))
       in Just (b0 .|. (b1 `shiftL` 8) .|. (b2 `shiftL` 16) .|. (b3 `shiftL` 24))

{-| Write an unsigned 32-bit integer at a byte offset in little-endian order. -}
writeWord32LE :: BS.ByteString -> Int -> Word32 -> Maybe BS.ByteString
writeWord32LE bs offset val
  | not (spanFits (BS.length bs) offset 4) = Nothing
  | otherwise =
      let (before, rest) = BS.splitAt offset bs
          after = BS.drop 4 rest
          bytes =
            BS.pack
              [ fromIntegral (val .&. 0xFF)
              , fromIntegral ((val `shiftR` 8) .&. 0xFF)
              , fromIntegral ((val `shiftR` 16) .&. 0xFF)
              , fromIntegral ((val `shiftR` 24) .&. 0xFF)
              ]
       in Just (BS.concat [before, bytes, after])

{-| Fill a contiguous slice with a repeated byte value (vectorized memset). -}
fillBytes :: BS.ByteString -> Int -> Int -> Word8 -> Maybe BS.ByteString
fillBytes bs offset len val
  | not (spanFits (BS.length bs) offset len) = Nothing
  | otherwise =
      let (before, rest) = BS.splitAt offset bs
          after = BS.drop len rest
          filled = BS.replicate len val
       in Just (BS.concat [before, filled, after])

{-| Lexicographically compare two byte slices (vectorized memcmp).
    Answers Just (-1) for LT, Just 0 for EQ, Just 1 for GT, or Nothing on out-of-bounds. -}
compareBytes :: BS.ByteString -> Int -> BS.ByteString -> Int -> Int -> Maybe Int
compareBytes bs1 off1 bs2 off2 len
  | not (spanFits (BS.length bs1) off1 len && spanFits (BS.length bs2) off2 len) = Nothing
  | otherwise =
      let s1 = BS.take len (BS.drop off1 bs1)
          s2 = BS.take len (BS.drop off2 bs2)
       in Just (case compare s1 s2 of LT -> -1; EQ -> 0; GT -> 1)

{-| Copy a contiguous range of bytes from source to destination buffer. -}
copyBytes :: BS.ByteString -> Int -> BS.ByteString -> Int -> Int -> Maybe BS.ByteString
copyBytes src srcOff dst dstOff len
  | not (spanFits (BS.length src) srcOff len && spanFits (BS.length dst) dstOff len) = Nothing
  | otherwise =
      let slice = BS.take len (BS.drop srcOff src)
          (before, rest) = BS.splitAt dstOff dst
          after = BS.drop len rest
       in Just (BS.concat [before, slice, after])

{-| Scan up to count 64-bit words starting at byte offset for a needle using 4-word unrolled loops.
    Answers the 0-based word index if found. -}
scanWord64 :: BS.ByteString -> Int -> Int -> Word64 -> Maybe Int
scanWord64 bs startByte count needle
  | startByte < 0 || count < 0 || startByte > BS.length bs = Nothing
  | count > (BS.length bs - startByte) `div` 8 = Nothing
  | otherwise = go 0
 where
  go i
    | i + 3 < count =
        let off0 = startByte + (i * 8)
            off1 = off0 + 8
            off2 = off0 + 16
            off3 = off0 + 24
            w0 = readWord64LE bs off0
            w1 = readWord64LE bs off1
            w2 = readWord64LE bs off2
            w3 = readWord64LE bs off3
         in case (w0, w1, w2, w3) of
              (Just w, _, _, _) | w == needle -> Just i
              (_, Just w, _, _) | w == needle -> Just (i + 1)
              (_, _, Just w, _) | w == needle -> Just (i + 2)
              (_, _, _, Just w) | w == needle -> Just (i + 3)
              _ -> go (i + 4)
    | i >= count = Nothing
    | otherwise =
        let off = startByte + (i * 8)
         in case readWord64LE bs off of
              Just w | w == needle -> Just i
              _ -> go (i + 1)
