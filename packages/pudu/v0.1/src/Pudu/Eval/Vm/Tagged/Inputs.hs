{-| @Eval.Vm.Tagged.Inputs — Layer 3: the arrays a run enters regions with,
    kept packed between entries. A short loop over a long array is entered
    many times, and would otherwise copy the whole array each time. -}
module Pudu.Eval.Vm.Tagged.Inputs
  ( heldInputs
  , inputKind
  , keptItems
  ) where

import Data.Foldable (foldlM)
import Data.IORef (IORef, atomicModifyIORef', newIORef, readIORef, writeIORef)
import Data.List (find)
import Data.Sequence (Seq)
import qualified Data.Sequence as Seq
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Unique (Unique)
import Data.Word (Word8)
import Foreign.ForeignPtr (ForeignPtr)
import Pudu.Eval.Env (Env, Eval (..), Evaluator (..), envCarriedSums, envVmRun)
import Pudu.Eval.Value (Value (..))
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), classifyValue, isNested, joinKind, recordKind)
import Pudu.Eval.Vm.Tagged.Pack (packItems, storageOf)
import System.IO.Unsafe (unsafePerformIO)
import System.Mem.StableName (StableName, eqStableName, makeStableName)

{-| One array a region was entered with: which array it is, the kind it is
    carried as, if any, and its items once an entry packed them. -}
data Held = Held
  { heldArray :: !(StableName (Seq Value))
  , heldKind :: !(Maybe TaggedKind)
  , heldBytes :: !Int
  , heldItems :: !(IORef (Maybe (ForeignPtr Word8)))
  }

-- | Shorter arrays are packed at each entry; keeping them would cost as much.
heldLength :: Int
heldLength = 32

-- | How many arrays one run keeps, and the most their packed items may take.
heldArrays, heldCeiling :: Int
heldArrays = 32
heldCeiling = 64 * 1024 * 1024

store :: IORef (Maybe (Unique, [Held]))
store = unsafePerformIO (newIORef Nothing)
{-# NOINLINE store #-}

-- | The kind a value is carried as, worked out once for a long array.
inputKind :: Value -> Evaluator (Maybe TaggedKind)
inputKind value = Evaluator $ \env -> (`Done` env) <$> kindIn env value

{-| A value's kind, reading a long array inside it only the first time. An
    array too short to keep is read each time, and what it holds likewise. -}
kindIn :: Env -> Value -> IO (Maybe TaggedKind)
kindIn env value = case value of
  RecordValue owner fields -> do
    kinds <- traverse (\(name, field) -> fmap (name,) <$> within field) fields
    pure (sequence kinds >>= recordKind owner)
  TupleValue items | not (null items) -> fmap KindTuple . sequence <$> traverse within items
  ArrayValue items | Seq.length items < heldLength -> fmap KindArray <$> foldlM joined (Just KindPending) items
  _ -> maybe (classifyValue (envCarriedSums env) value) heldKind <$> heldFor env value
 where
  within item = (>>= \kind -> if isNested kind then Just kind else Nothing) <$> kindIn env item
  joined Nothing _ = pure Nothing
  joined (Just kind) item = (>>= joinKind kind) <$> within item

-- | The packed items of a long array the run keeps, for one inside another value.
keptItems :: Env -> Seq Value -> IO (Maybe (ForeignPtr Word8))
keptItems env items = heldFor env (ArrayValue items) >>= maybe (pure Nothing) (packedOnce env items)

packedOnce :: Env -> Seq Value -> Held -> IO (Maybe (ForeignPtr Word8))
packedOnce env items held = case heldKind held of
  Nothing -> pure Nothing
  Just _ -> readIORef (heldItems held) >>= maybe (Just <$> pack) (pure . Just)
 where
  pack = do
    buffer <- packItems (envCarriedSums env) items
    writeIORef (heldItems held) (Just buffer)
    pure buffer

{-| The inputs whose packed items are kept, and the rest. An input in
    `written` is always among the rest: a region writes in place to the arrays
    it owns, and the next entry would read the change. -}
heldInputs :: Env -> Set Int -> [Value] -> IO ([(Int, Seq Value, ForeignPtr Word8)], [(Int, Value)])
heldInputs env written = go . zip [0 ..]
 where
  go [] = pure ([], [])
  go ((position, value) : rest) = do
    kept <- if Set.member position written then pure Nothing else itemsOf value
    (held, others) <- go rest
    pure $ case kept of
      Just (items, buffer) -> ((position, items, buffer) : held, others)
      Nothing -> (held, (position, value) : others)
  itemsOf value = case value of
    ArrayValue items -> fmap (items,) <$> keptItems env items
    _ -> pure Nothing

-- | The run's record of a long array, made and kept when it has none.
heldFor :: Env -> Value -> IO (Maybe Held)
heldFor env value = case (envVmRun env, value) of
  (Just run, ArrayValue items) | Seq.length items >= heldLength -> do
    name <- items `seq` makeStableName items
    kept <- readIORef store
    case kept of
      Just (owner, held) | owner == run, Just known <- find (eqStableName name . heldArray) held -> pure (Just known)
      _ | size <- storageOf value, size <= heldCeiling -> do
        unpacked <- newIORef Nothing
        let made = Held name (classifyValue (envCarriedSums env) value) size unpacked
        atomicModifyIORef' store $ \current ->
          let others = case current of
                Just (owner, held) | owner == run -> held
                _ -> []
           in (Just (run, within heldCeiling (take heldArrays (made : others))), ())
        pure (Just made)
      _ -> pure Nothing
  _ -> pure Nothing
 where
  within _ [] = []
  within room (held : rest)
    | heldBytes held > room = []
    | otherwise = held : within (room - heldBytes held) rest
