{-# LANGUAGE MagicHash #-}
{-# LANGUAGE UnboxedTuples #-}
{-| @Eval.Vm.Tagged.Pack — Layer 2: moving values into the tagged VM's slots
    and back. A slot is a 4-byte kind, a 4-byte length or tag, and an 8-byte
    payload; aggregates point at storage that lives for the region's run. -}
module Pudu.Eval.Vm.Tagged.Pack
  ( constToValue
  , packItems
  , packsWhole
  , peekSlot
  , pointTo
  , pokeConst
  , withPacked
  ) where

import qualified Data.ByteString as BS
import qualified Data.ByteString.Unsafe as ByteString
import Control.Monad.ST (stToIO)
import Data.Foldable (foldlM, toList)
import Data.Int (Int64)
import Data.List (sortOn)
import qualified Data.Map.Strict as Map
import Data.Sequence (Seq)
import qualified Data.Sequence as Seq
import qualified Data.Text.Array as Array
import qualified Data.Text.Encoding as Encoding
import Data.Text.Internal (Text (..))
import Data.Word (Word32, Word64, Word8)
import Foreign.ForeignPtr (ForeignPtr, mallocForeignPtrBytes, withForeignPtr)
import Foreign.Marshal.Alloc (allocaBytes)
import Foreign.Ptr (castPtr, nullPtr, plusPtr)
import Foreign.Storable (peek, poke)
import GHC.Exts (Ptr (Ptr), byteArrayContents#, isByteArrayPinned#, isTrue#, keepAlive#)
import GHC.IO (IO (IO))
import GHC.Float (castDoubleToWord64, castWord64ToDouble)
import Pudu.Eval.Value (OrdValue (..), Value (..))
import Pudu.Eval.Vm.Tagged.Isa
  ( mapHeaderBytes, mapSlotBytes, slotBytes
  , valueArray, valueBool, valueBytes, valueFloat, valueInt, valueMap, valueRecord, valueStr, valueVariant )
import Pudu.Eval.Vm.Tagged.Kind
  (CarriedSums, IntSpec (..), TaggedKind (..), intSpec, isCopiedKind, variantNumbered, variantTagged)
import Pudu.Eval.Vm.Tagged.State (TaggedConst (..))
import Pudu.FloatLiteral (FloatWidth (..))
import Pudu.IntegerLiteral (IntegerKind (..))

writeHeader :: Ptr Word8 -> Word32 -> Word32 -> IO ()
writeHeader slot kind len = do
  poke (castPtr slot :: Ptr Word32) kind
  poke (castPtr (slot `plusPtr` 4) :: Ptr Word32) len

-- | The payload word of a value that fits one slot.
payloadBits :: Value -> Int64
payloadBits value = case value of
  BoolValue b -> if b then 1 else 0
  IntValue _ n -> fromInteger n
  FloatValue _ d -> fromIntegral (castDoubleToWord64 d)
  _ -> 0

-- | Writes a value that needs no storage behind it: a scalar, an Option of one, or a carried sum.
pokeCopied :: CarriedSums -> Ptr Word8 -> Value -> IO ()
pokeCopied sums slot value = do
  let (kind, len, bits) = case value of
        BoolValue _ -> (valueBool, 0, payloadBits value)
        IntValue _ _ -> (valueInt, 0, payloadBits value)
        FloatValue _ _ -> (valueFloat, 0, payloadBits value)
        SumValue "Option" "Some" [payload] -> (valueVariant, 1, payloadBits payload)
        SumValue "Option" "None" [] -> (valueVariant, 0, 0)
        SumValue owner name payload
          | Just (tag, _) <- Map.lookup owner sums >>= (`variantTagged` name) ->
              (valueVariant, fromIntegral tag, foldr (const . payloadBits) 0 payload)
        _ -> (0, 0, 0)
  writeHeader slot kind len
  poke (castPtr (slot `plusPtr` 8) :: Ptr Int64) bits

pokeConst :: Ptr Word8 -> Int -> TaggedConst -> IO ()
pokeConst base idx c = case c of
  CBool b -> pokeCopied Map.empty slot (BoolValue b)
  CInt i -> pokeCopied Map.empty slot (IntValue PlatformSigned (toInteger i))
  CFloat bits -> pokeCopied Map.empty slot (FloatValue Float64Width (castWord64ToDouble bits))
  CStr _ -> pure ()
  CArray _ -> pure ()
 where
  slot = base `plusPtr` (idx * slotBytes)

constToValue :: TaggedConst -> Value
constToValue c = case c of
  CBool b -> BoolValue b
  CInt i -> IntValue PlatformSigned (toInteger i)
  CFloat bits -> FloatValue Float64Width (castWord64ToDouble bits)
  CStr txt -> StrValue txt
  CArray cs -> ArrayValue (Seq.fromList (map constToValue cs))

pointTo :: Ptr Word8 -> Word32 -> Word32 -> Ptr Word8 -> IO ()
pointTo slot kind len target = do
  writeHeader slot kind len
  poke (castPtr (slot `plusPtr` 8) :: Ptr (Ptr Word8)) target

{-| A text's bytes for the length of `action`: where they are when the
    collector does not move them, which long texts never are, and a copy
    otherwise. -}
withTextBytes :: Text -> (Ptr Word8 -> Int -> IO a) -> IO a
withTextBytes text@(Text array@(Array.ByteArray raw) offset len) action
  | isTrue# (isByteArrayPinned# raw) = IO $ \world ->
      let IO run = action (Ptr (byteArrayContents# raw) `plusPtr` offset) len in keepAlive# array world run
  | otherwise = ByteString.unsafeUseAsCStringLen (Encoding.encodeUtf8 text) $ \(cptr, size) -> action (castPtr cptr) size

-- | Whether an array of items of this kind packs into one buffer.
packsWhole :: TaggedKind -> Bool
packsWhole kind = isCopiedKind kind || kind == KindStr

{-| An array's items as slots in one buffer of their own, the bytes of texts
    after them. The items are of one kind for which `packsWhole` holds. -}
packItems :: CarriedSums -> Seq Value -> IO (ForeignPtr Word8)
packItems sums items = do
  buffer <- mallocForeignPtrBytes (slotsEnd + sum [len | StrValue (Text _ _ len) <- toList items])
  withForeignPtr buffer $ \base -> do
    _ <- foldlM (place base) (0, slotsEnd) items
    pure buffer
 where
  slotsEnd = Seq.length items * slotBytes
  place base (at, free) item = case item of
    StrValue (Text array offset len) -> do
      let target = base `plusPtr` free
      stToIO (Array.copyToPointer array offset target len)
      pointTo (base `plusPtr` at) valueStr (fromIntegral len) (if len == 0 then nullPtr else target)
      pure (at + slotBytes, free + len)
    _ -> pokeCopied sums (base `plusPtr` at) item >> pure (at + slotBytes, free)

{-| Packs each value into its slot, keeping the storage behind aggregates
    alive until `action` finishes. -}
withPacked :: CarriedSums -> Ptr Word8 -> [(Int, Value)] -> IO a -> IO a
withPacked _ _ [] action = action
withPacked sums base ((idx, value) : rest) action = case value of
  StrValue txt -> withTextBytes txt $ \cptr len -> do
    pointTo slot valueStr (fromIntegral len) (if len == 0 then nullPtr else cptr)
    continue
  BytesValue bs -> bytes valueBytes bs
  ArrayValue items ->
    let elems = toList items
        n = length elems
     in allocaBytes (max 1 n * slotBytes) $ \buf ->
          withPacked sums buf (zip [0 ..] elems) $ do
            pointTo slot valueArray (fromIntegral n) buf
            continue
  TupleValue elems -> fields (zip [0 ..] elems)
  RecordValue _ named -> fields (zip [0 ..] (map snd named))
  OrderedMapValue entries ->
    let n = Map.size entries
     in allocaBytes mapHeaderBytes $ \header ->
          allocaBytes (max 1 n * mapSlotBytes) $ \slots -> do
            mapM_ (pokeEntry slots) (zip [0 ..] (Map.toAscList entries))
            poke (castPtr header :: Ptr Word32) 0
            poke (castPtr (header `plusPtr` 4) :: Ptr Word32) (fromIntegral n)
            poke (castPtr (header `plusPtr` 8) :: Ptr (Ptr Word8)) slots
            poke (castPtr (header `plusPtr` 16) :: Ptr (Ptr Word8)) nullPtr
            pointTo slot valueMap (fromIntegral n) header
            continue
  _ -> pokeCopied sums slot value >> continue
 where
  slot = base `plusPtr` (idx * slotBytes)
  continue = withPacked sums base rest action
  bytes kind bs = ByteString.unsafeUseAsCStringLen bs $ \(cptr, len) -> do
    pointTo slot kind (fromIntegral len) (if len == 0 then nullPtr else castPtr cptr)
    continue
  fields indexed = allocaBytes (max 1 (length indexed) * slotBytes) $ \buf -> do
    mapM_ (\(i, v) -> pokeCopied sums (buf `plusPtr` (i * slotBytes)) v) indexed
    pointTo slot valueRecord (fromIntegral (length indexed)) buf
    continue
  pokeEntry slots (i, (OrdValue key, v)) = do
    let entry = slots `plusPtr` (i * mapSlotBytes)
    poke (castPtr entry :: Ptr Int64) (payloadBits key)
    poke (castPtr (entry `plusPtr` 8) :: Ptr Int64) 0
    pokeCopied sums (entry `plusPtr` 16) v

-- | Reads a payload word as a value of a scalar kind.
fromBits :: TaggedKind -> Int64 -> Value
fromBits kind bits = case kind of
  KindBool -> BoolValue (bits /= 0)
  KindFloat -> FloatValue Float64Width (castWord64ToDouble (fromIntegral bits))
  KindInt k -> case intSpec k of
    Just IntSpec{specSigned = False, specWidth = 64} -> IntValue k (toInteger (fromIntegral bits :: Word64))
    _ -> IntValue k (toInteger bits)
  _ -> UnitValue

peekSlot :: Ptr Word8 -> Int -> TaggedKind -> IO Value
peekSlot base idx kind = do
  len <- peek (castPtr (slot `plusPtr` 4) :: Ptr Word32)
  bits <- peek (castPtr payload :: Ptr Int64)
  ptr <- peek (castPtr payload :: Ptr (Ptr Word8))
  case kind of
    KindStr -> StrValue . Encoding.decodeUtf8 <$> bytesAt ptr len
    KindBytes -> BytesValue <$> bytesAt ptr len
    KindOption inner
      | len == 0 -> pure (SumValue "Option" "None" [])
      | otherwise -> pure (SumValue "Option" "Some" [fromBits inner bits])
    KindSum owner shape -> pure $ case variantNumbered shape (fromIntegral len) of
      Just (name, held) -> SumValue owner name [fromBits inner bits | Just inner <- [held]]
      Nothing -> UnitValue
    KindArray inner -> ArrayValue . Seq.fromList <$> items ptr len inner
    KindTuple kinds -> TupleValue <$> traverse (\(i, k) -> peekSlot ptr i k) (zip [0 ..] kinds)
    KindRecord owner fields -> do
      let ordered = sortOn (fst . snd) (Map.toList fields)
      values <- traverse (\(name, (i, k)) -> (name,) <$> peekSlot ptr i k) ordered
      pure (RecordValue owner values)
    KindMap keyKind valueKind -> OrderedMapValue . Map.fromList <$> mapEntries ptr keyKind valueKind
    _ -> pure (fromBits kind bits)
 where
  slot = base `plusPtr` (idx * slotBytes)
  payload = slot `plusPtr` 8
  bytesAt ptr len
    | len == 0 || ptr == nullPtr = pure BS.empty
    | otherwise = BS.packCStringLen (castPtr ptr, fromIntegral len)
  items ptr len inner
    | len == 0 || ptr == nullPtr = pure []
    | otherwise = traverse (\i -> peekSlot ptr i inner) [0 .. fromIntegral len - 1]

{-| The entries of a map slot's table: in key order when unindexed, otherwise
    every used slot of the open-addressed table. -}
mapEntries :: Ptr Word8 -> TaggedKind -> TaggedKind -> IO [(OrdValue, Value)]
mapEntries header keyKind valueKind = do
  cap <- peek (castPtr header :: Ptr Word32)
  count <- peek (castPtr (header `plusPtr` 4) :: Ptr Word32)
  slots <- peek (castPtr (header `plusPtr` 8) :: Ptr (Ptr Word8))
  used <- peek (castPtr (header `plusPtr` 16) :: Ptr (Ptr Word8))
  positions <-
    if cap == 0
      then pure [0 .. fromIntegral count - 1]
      else do
        flags <- traverse (\i -> (i,) <$> peek (used `plusPtr` i :: Ptr Word8)) [0 .. fromIntegral cap - 1]
        pure [i | (i, flag) <- flags, flag /= 0]
  traverse (entryAt slots) positions
 where
  entryAt slots i = do
    let entry = slots `plusPtr` (i * mapSlotBytes)
    key <- peek (castPtr entry :: Ptr Int64)
    value <- peekSlot (entry `plusPtr` 16) 0 valueKind
    pure (OrdValue (fromBits keyKind key), value)
