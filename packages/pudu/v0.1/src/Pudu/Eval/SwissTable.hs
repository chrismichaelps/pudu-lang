{-| Builtin evaluators for high-performance flat hash tables. -}
module Pudu.Eval.SwissTable
  ( callSwissTableEmpty
  , callSwissTableLookup
  , callSwissTableInsert
  , callSwissTableDelete
  , callSwissTableEntries
  , callSwissTableSize
  ) where

import Data.Bits ((.&.), (.|.), complement, shiftL, shiftR)
import qualified Data.IntMap.Strict as IntMap
import qualified Data.Sequence as Seq
import Data.Word (Word8, Word64)
import Pudu.Eval.Env (Evaluator, abortAt)
import Pudu.Eval.Value (Value (..), intOf)
import Pudu.IntegerLiteral (IntegerKind (UnsignedKind))
import qualified Pudu.Runtime.SwissTable as Swiss
import Pudu.Source (Span)

someValue :: Value -> Value
someValue v = VariantValue "Some" [v]

noneValue :: Value
noneValue = VariantValue "None" []

emptyWord64 :: Word64
emptyWord64 = 0xFFFFFFFFFFFFFFFF

readCtrlByte :: IntMap.IntMap Value -> Int -> Word8
readCtrlByte ctrlMap slot =
  let wordIdx = slot `shiftR` 3
      byteIdx = slot .&. 7
      w = case IntMap.lookup wordIdx ctrlMap of
            Just (IntValue _ n) -> fromIntegral n :: Word64
            _ -> emptyWord64
   in fromIntegral ((w `shiftR` (byteIdx * 8)) .&. 0xFF)

writeCtrlByte :: IntMap.IntMap Value -> Int -> Word8 -> IntMap.IntMap Value
writeCtrlByte ctrlMap slot b =
  let wordIdx = slot `shiftR` 3
      byteIdx = slot .&. 7
      w = case IntMap.lookup wordIdx ctrlMap of
            Just (IntValue _ n) -> fromIntegral n :: Word64
            _ -> emptyWord64
      cleared = w .&. complement (0xFF `shiftL` (byteIdx * 8))
      newW = cleared .|. (fromIntegral b `shiftL` (byteIdx * 8))
   in IntMap.insert wordIdx (IntValue (UnsignedKind 64) (toInteger newW)) ctrlMap

decodeTable :: Value -> Maybe Table
decodeTable (RecordValue "Std.FlatMap.FlatMap" fields) = do
  capacity <- whole =<< lookup "capacity" fields
  count <- whole =<< lookup "count" fields
  deleted <- whole =<< lookup "deleted" fields
  ctrl <- stored =<< lookup "ctrl" fields
  slots <- stored =<< lookup "slots" fields
  Just (Table capacity count deleted ctrl slots)
 where
  whole value = case value of IntValue _ n -> Just (fromIntegral n); _ -> Nothing
  stored value = case value of BucketsValue m -> Just m; _ -> Nothing
decodeTable _ = Nothing

encodeTable :: Table -> Value
encodeTable table =
  RecordValue
    "Std.FlatMap.FlatMap"
    [ ("capacity", intOf (fromIntegral (tableCapacity table)))
    , ("count", intOf (fromIntegral (tableCount table)))
    , ("ctrl", BucketsValue (tableCtrl table))
    , ("slots", BucketsValue (tableSlots table))
    , ("deleted", intOf (fromIntegral (tableDeleted table)))
    ]

{-| A flat table: its capacity, its live pairs, its removed slots, the control
    store and the slot store. -}
data Table = Table
  { tableCapacity :: !Int
  , tableCount :: !Int
  , tableDeleted :: !Int
  , tableCtrl :: !(IntMap.IntMap Value)
  , tableSlots :: !(IntMap.IntMap Value)
  }

{-| Where a probe for a key ends: the slot that holds it, or the slot a new
    pair takes (the first removed slot passed, else the empty slot that ended
    the probe) and whether that slot was a removed one. -}
data Probe = Holds !Int | Vacant !Int !Bool | Exhausted

probeFor :: Table -> Word64 -> Probe
probeFor table key = go startSlot 0 Nothing
 where
  capacity = tableCapacity table
  mask = capacity - 1
  h = Swiss.hashWord64 key
  h2 = Swiss.h2Fingerprint h
  startSlot = fromIntegral (h .&. fromIntegral mask)
  go slot step firstRemoved
    | step >= capacity = maybe Exhausted (`Vacant` True) firstRemoved
    | otherwise =
        let c = readCtrlByte (tableCtrl table) slot
            next = go ((slot + 1) .&. mask) (step + 1)
         in if c == Swiss.ctrlEmpty
              then maybe (Vacant slot False) (`Vacant` True) firstRemoved
              else if c == Swiss.ctrlDeleted
                then next (Just (maybe slot id firstRemoved))
                else if c == h2 && holdsKey (IntMap.lookup slot (tableSlots table))
                  then Holds slot
                  else next firstRemoved
  holdsKey found = case found of
    Just (TupleValue [IntValue _ k, _]) -> fromIntegral k == key
    _ -> False

{-| Every live pair placed again, in slot order, into an empty table. -}
rebuild :: Int -> Table -> Table
rebuild capacity table = IntMap.foldl' place (Table capacity (tableCount table) 0 IntMap.empty IntMap.empty) (tableSlots table)
 where
  mask = capacity - 1
  place acc pair@(TupleValue [IntValue _ k, _]) =
    let h = Swiss.hashWord64 (fromIntegral k)
        slot = firstEmpty acc (fromIntegral (h .&. fromIntegral mask))
     in acc { tableCtrl = writeCtrlByte (tableCtrl acc) slot (Swiss.h2Fingerprint h)
            , tableSlots = IntMap.insert slot pair (tableSlots acc) }
  place acc _ = acc
  firstEmpty acc slot
    | readCtrlByte (tableCtrl acc) slot == Swiss.ctrlEmpty = slot
    | otherwise = firstEmpty acc ((slot + 1) .&. mask)

callSwissTableEmpty :: Span -> [Value] -> Evaluator Value
callSwissTableEmpty spanValue arguments = case arguments of
  [IntValue _ cap]
    | cap < 0 -> abortAt (Just spanValue) "E7004" "capacity cannot be negative" Nothing
    | otherwise ->
        let actualCap = max 16 (nextPowerOfTwo (fromIntegral cap))
         in pure (encodeTable (Table actualCap 0 0 IntMap.empty IntMap.empty))
  [_] -> abortAt (Just spanValue) "E7001" "swissTableEmpty expects capacity integer" Nothing
  _ -> abortAt (Just spanValue) "E7003" "swissTableEmpty expects one argument" Nothing
 where
  nextPowerOfTwo n = go 16
   where
    go c = if c >= n then c else go (c * 2)

callSwissTableLookup :: Span -> [Value] -> Evaluator Value
callSwissTableLookup spanValue arguments = case arguments of
  [tableVal, IntValue _ rawKey]
    | rawKey >= 0 && rawKey <= toInteger (maxBound :: Word64) ->
        case decodeTable tableVal of
          Just table
            | tableCount table == 0 -> pure noneValue
            | otherwise -> pure $ case probeFor table (fromIntegral rawKey) of
                Holds slot -> case IntMap.lookup slot (tableSlots table) of
                  Just (TupleValue [_, value]) -> someValue value
                  _ -> noneValue
                _ -> noneValue
          Nothing -> abortAt (Just spanValue) "E7001" "swissTableLookup expects FlatMap" Nothing
    | otherwise -> pure noneValue
  [_, _] -> abortAt (Just spanValue) "E7001" "swissTableLookup expects FlatMap and UInt64 key" Nothing
  _ -> abortAt (Just spanValue) "E7003" "swissTableLookup expects two arguments" Nothing

callSwissTableInsert :: Span -> [Value] -> Evaluator Value
callSwissTableInsert spanValue arguments = case arguments of
  [tableVal, IntValue _ rawKey, val]
    | rawKey >= 0 && rawKey <= toInteger (maxBound :: Word64) ->
        case decodeTable tableVal of
          Just table -> pure (encodeTable (insertPair table (fromIntegral rawKey) val))
          Nothing -> abortAt (Just spanValue) "E7001" "swissTableInsert expects FlatMap" Nothing
    | otherwise -> abortAt (Just spanValue) "E7004" "key out of UInt64 range" Nothing
  [_, _, _] -> abortAt (Just spanValue) "E7001" "swissTableInsert expects FlatMap, UInt64, and value" Nothing
  _ -> abortAt (Just spanValue) "E7003" "swissTableInsert expects three arguments" Nothing

{-| A pair replaces the one its key holds without touching capacity; a new
    key first rebuilds the table when one more would leave too few empty
    slots, then takes the slot its probe ends at. -}
insertPair :: Table -> Word64 -> Value -> Table
insertPair table key value = case probeFor table key of
  Holds slot -> table { tableSlots = IntMap.insert slot pair (tableSlots table) }
  Vacant slot removed
    | not (Swiss.needsRebuild (tableCapacity table) (tableCount table) (tableDeleted table)) -> placed table slot removed
  _ -> case probeFor grown key of
    Vacant slot removed -> placed grown slot removed
    _ -> grown
 where
  pair = TupleValue [IntValue (UnsignedKind 64) (toInteger key), value]
  grown = rebuild (Swiss.rebuiltCapacity (tableCapacity table) (tableCount table)) table
  placed current slot removed = current
    { tableCount = tableCount current + 1
    , tableDeleted = tableDeleted current - (if removed then 1 else 0)
    , tableCtrl = writeCtrlByte (tableCtrl current) slot (Swiss.h2Fingerprint (Swiss.hashWord64 key))
    , tableSlots = IntMap.insert slot pair (tableSlots current)
    }

callSwissTableDelete :: Span -> [Value] -> Evaluator Value
callSwissTableDelete spanValue arguments = case arguments of
  [tableVal, IntValue _ rawKey]
    | rawKey >= 0 && rawKey <= toInteger (maxBound :: Word64) ->
        case decodeTable tableVal of
          Just table -> pure $ encodeTable $ case probeFor table (fromIntegral rawKey) of
            Holds slot | tableCount table > 0 -> table
              { tableCount = tableCount table - 1
              , tableDeleted = tableDeleted table + 1
              , tableCtrl = writeCtrlByte (tableCtrl table) slot Swiss.ctrlDeleted
              , tableSlots = IntMap.delete slot (tableSlots table)
              }
            _ -> table
          Nothing -> abortAt (Just spanValue) "E7001" "swissTableDelete expects FlatMap" Nothing
    | otherwise -> pure tableVal
  [_, _] -> abortAt (Just spanValue) "E7001" "swissTableDelete expects FlatMap and UInt64 key" Nothing
  _ -> abortAt (Just spanValue) "E7003" "swissTableDelete expects two arguments" Nothing

callSwissTableEntries :: Span -> [Value] -> Evaluator Value
callSwissTableEntries spanValue arguments = case arguments of
  [tableVal] -> case decodeTable tableVal of
    Just table -> pure (ArrayValue (Seq.fromList (IntMap.elems (tableSlots table))))
    Nothing -> abortAt (Just spanValue) "E7001" "swissTableEntries expects FlatMap" Nothing
  _ -> abortAt (Just spanValue) "E7003" "swissTableEntries expects one argument" Nothing

callSwissTableSize :: Span -> [Value] -> Evaluator Value
callSwissTableSize spanValue arguments = case arguments of
  [tableVal] -> case decodeTable tableVal of
    Just table -> pure (intOf (fromIntegral (tableCount table)))
    Nothing -> abortAt (Just spanValue) "E7001" "swissTableSize expects FlatMap" Nothing
  _ -> abortAt (Just spanValue) "E7003" "swissTableSize expects one argument" Nothing
