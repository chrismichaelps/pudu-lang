{-# LANGUAGE MagicHash #-}
{-# LANGUAGE UnboxedTuples #-}
{-| @Eval.Vm.Tagged.Pack — Layer 2: moving values into the tagged VM's slots
    and back. A slot is a 4-byte kind, a 4-byte length or tag, and an 8-byte
    payload; aggregates point at storage that lives for the region's run. -}
module Pudu.Eval.Vm.Tagged.Pack
  ( Known
  , Packing (..)
  , constToValue
  , packItems
  , peekSlot
  , pokeConst
  , storageOf
  , withKept
  , withPacked
  ) where

import qualified Data.ByteString as BS
import qualified Data.ByteString.Unsafe as ByteString
import Control.Monad (when)
import Control.Monad.ST (stToIO)
import Data.Bits ((.&.))
import Data.Char (chr, ord)
import Data.Foldable (foldlM, toList)
import Data.Int (Int64)
import Data.IORef (IORef, modifyIORef')
import Data.IntMap.Strict (IntMap)
import qualified Data.IntMap.Strict as IntMap
import Data.List (sortOn)
import qualified Data.Map.Strict as Map
import Data.Maybe (isNothing)
import Data.Sequence (Seq)
import qualified Data.Sequence as Seq
import qualified Data.Text.Array as Array
import qualified Data.Text.Foreign as Foreign
import qualified Data.Text.Encoding as Encoding
import Data.Text.Internal (Text (..))
import Data.Word (Word32, Word64, Word8)
import Foreign.ForeignPtr (ForeignPtr, mallocForeignPtrBytes, withForeignPtr)
import Foreign.Marshal.Alloc (allocaBytes)
import Foreign.Marshal.Utils (copyBytes)
import Foreign.Ptr (castPtr, minusPtr, nullPtr, plusPtr)
import Foreign.Storable (peek, poke)
import GHC.Exts (Ptr (Ptr), byteArrayContents#, isByteArrayPinned#, isTrue#, keepAlive#)
import GHC.IO (IO (IO))
import GHC.Float (castDoubleToWord64, castWord64ToDouble)
import Pudu.Eval.Value (OrdValue (..), Value (..))
import Pudu.Eval.Vm.Tagged.Isa
  ( mapHeaderBytes, mapSlotBytes, slotBytes
  , valueArray, valueBool, valueBytes, valueFloat, valueInt, valueMap, valueRecord, valueStr, valueVariant )
import Pudu.Eval.Vm.Tagged.Kind
  (CarriedSums, IntSpec (..), TaggedKind (..), flatKindOf, intSpec, isInline, shapeOf, variantNumbered, variantTagged, variantTags)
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
  CharValue c -> fromIntegral (ord c)
  _ -> 0

-- | Writes a value that needs no storage behind it: a scalar, an Option of one, or a carried sum.
pokeCopied :: CarriedSums -> Ptr Word8 -> Value -> IO ()
pokeCopied sums slot value = do
  let (kind, len, bits) = case value of
        BoolValue _ -> (valueBool, 0, payloadBits value)
        IntValue _ _ -> (valueInt, 0, payloadBits value)
        FloatValue _ _ -> (valueFloat, 0, payloadBits value)
        CharValue _ -> (valueInt, 0, payloadBits value)
        SumValue owner name payload -> (valueVariant, tagOf sums owner name, foldr (const . payloadBits) 0 payload)
        _ -> (0, 0, 0)
  writeHeader slot kind len
  poke (castPtr (slot `plusPtr` 8) :: Ptr Int64) bits

-- | The tag a variant's slot carries.
tagOf :: CarriedSums -> Text -> Text -> Word32
tagOf sums owner name
  | owner == "Option" = if name == "Some" then 1 else 0
  | otherwise = maybe 0 (fromIntegral . fst) (shapeOf sums owner >>= (`variantTagged` name))

-- | Whether what a variant holds stands behind its slot, as `isInline` says of kinds.
standsBehind :: [Value] -> Bool
standsBehind payload = case payload of
  [] -> False
  [held] -> isNothing (flatKindOf held)
  _ -> True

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

-- | The bytes a value takes behind its slot when everything in it is copied.
storageOf :: Value -> Int
storageOf value = case value of
  StrValue (Text _ _ len) -> aligned len
  BytesValue bytes -> aligned (BS.length bytes)
  ArrayValue items -> foldl' (\total item -> total + slotBytes + storageOf item) 0 items
  TupleValue items -> foldl' (\total item -> total + slotBytes + storageOf item) 0 items
  RecordValue _ fields -> foldl' (\total (_, field) -> total + slotBytes + storageOf field) 0 fields
  SumValue _ _ payload | standsBehind payload -> foldl' (\total item -> total + slotBytes + storageOf item) 0 payload
  _ -> 0

-- | A size rounded up so that the slots after it stay aligned.
aligned :: Int -> Int
aligned size = (size + slotBytes - 1) .&. negate slotBytes

{-| Writes a value into its slot and everything behind it from `free` on,
    answering where the next storage may go. -}
place :: CarriedSums -> Ptr Word8 -> Ptr Word8 -> Value -> IO (Ptr Word8)
place sums slot free value = case value of
  StrValue (Text array offset len) -> do
    stToIO (Array.copyToPointer array offset free len)
    pointTo slot valueStr (fromIntegral len) (if len == 0 then nullPtr else free)
    pure (free `plusPtr` aligned len)
  BytesValue bytes -> ByteString.unsafeUseAsCStringLen bytes $ \(source, len) -> do
    copyBytes free (castPtr source) len
    pointTo slot valueBytes (fromIntegral len) (if len == 0 then nullPtr else free)
    pure (free `plusPtr` aligned len)
  ArrayValue items -> block valueArray (Seq.length items) (Seq.length items) items
  TupleValue items -> block valueRecord (length items) (length items) items
  RecordValue _ fields -> block valueRecord (length fields) (length fields) (map snd fields)
  SumValue owner name payload | standsBehind payload -> block valueVariant (fromIntegral (tagOf sums owner name)) (length payload) payload
  _ -> free <$ pokeCopied sums slot value
 where
  -- A slot of `kind` with `mark` as its length or tag, over `count` items.
  block :: Foldable t => Word32 -> Int -> Int -> t Value -> IO (Ptr Word8)
  block kind mark count items = do
    pointTo slot kind (fromIntegral mark) free
    placeAll sums free (free `plusPtr` (count * slotBytes)) items

placeAll :: Foldable t => CarriedSums -> Ptr Word8 -> Ptr Word8 -> t Value -> IO (Ptr Word8)
placeAll sums first free items = snd <$> foldlM step (first, free) items
 where
  step (slot, next) item = (slot `plusPtr` slotBytes,) <$> place sums slot next item

-- | An array's items as slots in one buffer of their own, all behind them after them.
packItems :: CarriedSums -> Seq Value -> IO (ForeignPtr Word8)
packItems sums items = do
  buffer <- mallocForeignPtrBytes (max 1 (storageOf (ArrayValue items)))
  withForeignPtr buffer $ \base -> buffer <$ placeAll sums base (base `plusPtr` (Seq.length items * slotBytes)) items

{-| The values a run was given whose storage nothing in it writes, by where
    that storage is, each with its length. Reading one back answers the value
    itself, so a run that only carries a long value does not rebuild it. -}
type Known = IntMap (Int, Value)

-- | What packing one entry needs besides the values.
data Packing = Packing
  { packSums :: !CarriedSums
  , packKept :: !(Seq Value -> IO (Maybe (ForeignPtr Word8)))
  -- ^ The kept items of a long array, when the run keeps that array.
  , packKnown :: !(IORef Known)
  }

-- | Shorter texts and arrays are read back as fast as they are looked up.
knownText, knownItems :: Int
knownText = 256
knownItems = 32

-- | Remembers that the storage at `target` is `value`'s.
remember :: Packing -> Ptr Word8 -> Int -> Value -> IO ()
remember packing target count value = modifyIORef' (packKnown packing) (IntMap.insert (addressOf target) (count, value))

addressOf :: Ptr a -> Int
addressOf target = target `minusPtr` nullPtr

{-| Packs each value into its slot, keeping the storage behind aggregates
    alive until `action` finishes. An array here may be written in place, so
    it is always copied; one inside another value never is. -}
withPacked :: Packing -> Ptr Word8 -> [(Int, Value)] -> IO a -> IO a
withPacked = withPackedAt False

withPackedAt :: Bool -> Packing -> Ptr Word8 -> [(Int, Value)] -> IO a -> IO a
withPackedAt _ _ _ [] action = action
withPackedAt inside packing base ((idx, value) : rest) action = case value of
  StrValue txt -> withTextBytes txt $ \cptr len -> do
    pointTo slot valueStr (fromIntegral len) (if len == 0 then nullPtr else cptr)
    when (len >= knownText) (remember packing cptr len value)
    continue
  BytesValue bs -> bytes valueBytes bs
  ArrayValue items
    | Seq.length items < knownItems -> fields valueArray (Seq.length items) (toList items)
    | inside -> packKept packing items >>= maybe (copied items) (shared items)
    | otherwise -> copied items
  TupleValue elems -> fields valueRecord (length elems) elems
  RecordValue _ named -> fields valueRecord (length named) (map snd named)
  SumValue owner name payload | standsBehind payload -> fields valueVariant (fromIntegral (tagOf sums owner name)) payload
  OrderedMapValue entries -> do
    let n = Map.size entries
        behindEntry (OrdValue key, held) = storageOf key + storageOf held
    buffer <- mallocForeignPtrBytes (mapHeaderBytes + slotBytes + n * mapSlotBytes + sum (map behindEntry (Map.toAscList entries)))
    withForeignPtr buffer $ \header -> do
      let slots = header `plusPtr` aligned mapHeaderBytes
          entrySlots = concat [[key, held] | (OrdValue key, held) <- Map.toAscList entries]
      _ <- placeAll sums slots (slots `plusPtr` (n * mapSlotBytes)) entrySlots
      poke (castPtr header :: Ptr Word32) 0
      poke (castPtr (header `plusPtr` 4) :: Ptr Word32) (fromIntegral n)
      poke (castPtr (header `plusPtr` 8) :: Ptr (Ptr Word8)) slots
      poke (castPtr (header `plusPtr` 16) :: Ptr (Ptr Word8)) nullPtr
      pointTo slot valueMap (fromIntegral n) header
      continue
  _ -> pokeCopied sums slot value >> continue
 where
  sums = packSums packing
  slot = base `plusPtr` (idx * slotBytes)
  continue = withPackedAt inside packing base rest action
  bytes kind bs = ByteString.unsafeUseAsCStringLen bs $ \(cptr, len) -> do
    pointTo slot kind (fromIntegral len) (if len == 0 then nullPtr else castPtr cptr)
    when (len >= knownText) (remember packing (castPtr cptr) len value)
    continue
  fields kind mark items =
    allocaBytes (max 1 (length items) * slotBytes) $ \buf ->
      withPackedAt True packing buf (zip [0 ..] items) $ do
        pointTo slot kind (fromIntegral mark) buf
        continue
  copied items = do
    buffer <- packItems sums items
    withForeignPtr buffer $ \target -> do
      pointTo slot valueArray (fromIntegral (Seq.length items)) target
      continue
  shared items buffer = withKept packing slot items buffer continue

{-| Points a slot at the kept items of an array nothing in the run writes. -}
withKept :: Packing -> Ptr Word8 -> Seq Value -> ForeignPtr Word8 -> IO a -> IO a
withKept packing slot items buffer action = withForeignPtr buffer $ \target -> do
  remember packing target (Seq.length items) (ArrayValue items)
  pointTo slot valueArray (fromIntegral (Seq.length items)) target
  action

-- | Reads a payload word as a value of a scalar kind.
fromBits :: TaggedKind -> Int64 -> Value
fromBits kind bits = case kind of
  KindBool -> BoolValue (bits /= 0)
  KindChar -> CharValue (chr (fromIntegral bits))
  KindFloat -> FloatValue Float64Width (castWord64ToDouble (fromIntegral bits))
  KindInt k -> case intSpec k of
    Just IntSpec{specSigned = False, specWidth = 64} -> IntValue k (toInteger (fromIntegral bits :: Word64))
    _ -> IntValue k (toInteger bits)
  _ -> UnitValue

-- | Reads a slot back as a value of its kind; storage in `known` answers the value it is of.
peekSlot :: Known -> Ptr Word8 -> Int -> TaggedKind -> IO Value
peekSlot known base idx kind = readerOf known kind (base `plusPtr` (idx * slotBytes))

{-| How a slot of this kind is read, worked out once for every slot of the
    kind an array holds. -}
readerOf :: Known -> TaggedKind -> Ptr Word8 -> IO Value
readerOf known kind = case kind of
  KindStr -> \slot -> do
    (len, target) <- behind slot
    recalled target len knownText (StrValue <$> Foreign.fromPtr target (fromIntegral len))
  KindBytes -> \slot -> do
    (len, target) <- behind slot
    recalled target len knownText (BytesValue <$> BS.packCStringLen (castPtr target, len))
  KindOption inner ->
    let held = heldBy [inner]
     in \slot -> do
          tag <- lengthAt slot
          if tag == 0 then pure (SumValue "Option" "None" []) else SumValue "Option" "Some" <$> held slot
  KindSum owner shape ->
    let variants = IntMap.fromList [(tag, (name, heldBy kinds)) | tag <- variantTags shape, Just (name, kinds) <- [variantNumbered shape tag]]
     in \slot -> do
          tag <- lengthAt slot
          case IntMap.lookup tag variants of
            Just (name, held) -> SumValue owner name <$> held slot
            Nothing -> pure UnitValue
  KindArray inner ->
    let item = readerOf known inner
     in \slot -> do
          (len, target) <- behind slot
          recalled target len knownItems (ArrayValue . Seq.fromList <$> traverse (\at -> item (target `plusPtr` (at * slotBytes))) [0 .. len - 1])
  KindTuple kinds ->
    let items = zip [0 ..] (map (readerOf known) kinds)
     in \slot -> do
          (_, target) <- behind slot
          TupleValue <$> traverse (\(at, item) -> item (target `plusPtr` (at * slotBytes))) items
  KindRecord owner fields ->
    let ordered = [(name, at * slotBytes, readerOf known held) | (name, (at, held)) <- sortOn (fst . snd) (Map.toList fields)]
     in \slot -> do
          (_, target) <- behind slot
          RecordValue owner <$> traverse (\(name, at, field) -> (name,) <$> field (target `plusPtr` at)) ordered
  KindMap keyKind valueKind -> \slot -> do
    (_, target) <- behind slot
    OrderedMapValue . Map.fromList <$> mapEntries target (readerOf known keyKind) (readerOf known valueKind)
  _ -> fmap (fromBits kind) . bitsAt
 where
  -- What a variant holds, beside its tag or in the storage its slot points at.
  heldBy :: [TaggedKind] -> Ptr Word8 -> IO [Value]
  heldBy kinds
    | isInline kinds = \slot -> (\bits -> [fromBits inner bits | inner <- kinds]) <$> bitsAt slot
    | otherwise =
        let items = zip [0 ..] (map (readerOf known) kinds)
         in \slot -> do
              (_, target) <- behind slot
              traverse (\(at, item) -> item (target `plusPtr` (at * slotBytes))) items
  behind :: Ptr Word8 -> IO (Int, Ptr Word8)
  behind slot = (,) <$> lengthAt slot <*> peek (castPtr (slot `plusPtr` 8))
  bitsAt :: Ptr Word8 -> IO Int64
  bitsAt slot = peek (castPtr (slot `plusPtr` 8))
  lengthAt :: Ptr Word8 -> IO Int
  lengthAt slot = fromIntegral <$> peek (castPtr (slot `plusPtr` 4) :: Ptr Word32)
  recalled target len least rebuilt
    | len >= least, Just (count, value) <- IntMap.lookup (addressOf target) known, count == len = pure value
    | otherwise = rebuilt

{-| The entries of a map slot's table: in key order when unindexed, otherwise
    every used slot of the open-addressed table. -}
mapEntries :: Ptr Word8 -> (Ptr Word8 -> IO Value) -> (Ptr Word8 -> IO Value) -> IO [(OrdValue, Value)]
mapEntries header readKey readValue = do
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
    key <- readKey entry
    value <- readValue (entry `plusPtr` slotBytes)
    pure (OrdValue key, value)
