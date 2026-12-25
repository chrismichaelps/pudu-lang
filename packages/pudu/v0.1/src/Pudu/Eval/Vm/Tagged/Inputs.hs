{-| @Eval.Vm.Tagged.Inputs — Layer 3: the arrays a run enters regions with,
    kept packed between entries. A short loop over a long array is entered
    many times, and would otherwise copy the whole array each time. -}
module Pudu.Eval.Vm.Tagged.Inputs
  ( heldInputs
  , inputKind
  ) where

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
import Pudu.Eval.Vm.Tagged.Isa (slotBytes)
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), classifyValue)
import Pudu.Eval.Vm.Tagged.Pack (packItems, packsWhole)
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
heldArrays = 8
heldCeiling = 64 * 1024 * 1024

store :: IORef (Maybe (Unique, [Held]))
store = unsafePerformIO (newIORef Nothing)
{-# NOINLINE store #-}

-- | The kind a value is carried as, worked out once for a long array.
inputKind :: Value -> Evaluator (Maybe TaggedKind)
inputKind value = Evaluator $ \env -> do
  held <- heldFor env value
  pure (Done (maybe (classifyValue (envCarriedSums env) value) heldKind held) env)

{-| The inputs whose packed items are kept, and the rest. An input in
    `written` is always among the rest: a region writes in place to the arrays
    it owns, and the next entry would read the change. -}
heldInputs :: Env -> Set Int -> [Value] -> IO ([(Int, Int, ForeignPtr Word8)], [(Int, Value)])
heldInputs env written = go . zip [0 ..]
 where
  go [] = pure ([], [])
  go ((position, value) : rest) = do
    kept <- if Set.member position written then pure Nothing else heldFor env value >>= maybe (pure Nothing) (itemsOf value)
    (held, others) <- go rest
    pure $ case kept of
      Just (count, items) -> ((position, count, items) : held, others)
      Nothing -> (held, (position, value) : others)
  itemsOf value held = case (value, heldKind held) of
    (ArrayValue items, Just (KindArray element)) | packsWhole element -> do
      packed <- readIORef (heldItems held)
      buffer <- maybe (pack held items) pure packed
      pure (Just (Seq.length items, buffer))
    _ -> pure Nothing
  pack held items = do
    buffer <- packItems (envCarriedSums env) items
    writeIORef (heldItems held) (Just buffer)
    pure buffer

-- | The run's record of a long array, made and kept when it has none.
heldFor :: Env -> Value -> IO (Maybe Held)
heldFor env value = case (envVmRun env, value) of
  (Just run, ArrayValue items) | Seq.length items >= heldLength, bytesOf items <= heldCeiling -> do
    name <- items `seq` makeStableName items
    kept <- readIORef store
    case kept of
      Just (owner, held) | owner == run, Just known <- find (eqStableName name . heldArray) held -> pure (Just known)
      _ -> do
        unpacked <- newIORef Nothing
        let made = Held name (classifyValue (envCarriedSums env) value) (bytesOf items) unpacked
        atomicModifyIORef' store $ \current ->
          let others = case current of
                Just (owner, held) | owner == run -> held
                _ -> []
           in (Just (run, within heldCeiling (take heldArrays (made : others))), ())
        pure (Just made)
  _ -> pure Nothing
 where
  bytesOf items = Seq.length items * slotBytes
  within _ [] = []
  within room (held : rest)
    | heldBytes held > room = []
    | otherwise = held : within (room - heldBytes held) rest
