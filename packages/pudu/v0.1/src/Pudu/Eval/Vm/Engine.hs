{-# LANGUAGE ForeignFunctionInterface #-}
{-| @Eval.Vm.Engine — Layer 1: the calls into the C register engines, and how
    long each may hold the scheduler.

    A direct call is cheap to enter, but nothing pauses the thread inside it: no
    memory is reclaimed and no other thread that allocates goes on until it
    ends. A region therefore runs first with an allowance, and one that spends it
    runs again from the same inputs in a call the scheduler does not wait for. -}
module Pudu.Eval.Vm.Engine
  ( Allowance (..)
  , runCalls
  , runLoop
  , runTagged
  , startingAllowance
  , stepLimitFault
  ) where

import Control.Concurrent (forkIO)
import Control.Concurrent.MVar (newEmptyMVar, putMVar, readMVar)
import Control.Exception (SomeException, mask, onException, throwIO, try, uninterruptibleMask_)
import qualified Data.ByteString as BS
import Data.Int (Int32, Int64)
import qualified Data.Map.Strict as Map
import qualified Data.Sequence as Seq
import qualified Data.Text as Text
import Data.Word (Word32, Word64, Word8)
import Foreign.Marshal.Alloc (alloca)
import Foreign.Ptr (Ptr, nullPtr)
import Foreign.Storable (poke)
import Pudu.Comptime.Limits (iterationLimit)
import Pudu.Eval.Value (Value (..))

type Loop = Ptr Word64 -> Ptr Int64 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32
type Tagged = Ptr Word64 -> Ptr Word8 -> Word32 -> Ptr Word8 -> Word64 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32
type Calls = Ptr Word64 -> Ptr Int64 -> Word32 -> Word32 -> Word32 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32

foreign import ccall unsafe "pudu_vm_exec" c_loop :: Loop
foreign import ccall safe "pudu_vm_exec" c_loop_watched :: Loop
foreign import ccall unsafe "pudu_vm_exec_tagged" c_tagged :: Tagged
foreign import ccall safe "pudu_vm_exec_tagged" c_tagged_watched :: Tagged
foreign import ccall unsafe "pudu_vm_exec_call" c_calls :: Calls
foreign import ccall safe "pudu_vm_exec_call" c_calls_watched :: Calls

-- | How long a run may go on: a count of back edges and calls, or until stopped.
data Allowance = Steps !Int64 | UntilStopped

-- | The fault a run ends with when its allowance is spent.
stepLimitFault :: Int32
stepLimitFault = 7

-- | Back edges and calls a region gets before it runs in a watched call.
firstSteps :: Int64
firstSteps = 20000

-- | Elements, characters or bytes past which packing an input twice costs more than a watched call.
heavyInput :: Int
heavyInput = 4096

{-| What a region runs with first. A folding run keeps the constant step limit;
    a large input goes straight to the watched call, so it is packed once. -}
startingAllowance :: Bool -> [Value] -> Allowance
startingAllowance limited inputs
  | limited = Steps (fromIntegral iterationLimit)
  | any heavy inputs = UntilStopped
  | otherwise = Steps firstSteps

heavy :: Value -> Bool
heavy value = case value of
  ArrayValue items -> Seq.length items > heavyInput
  OrderedMapValue entries -> Map.size entries > heavyInput
  StrValue text -> Text.compareLength text heavyInput == GT
  BytesValue bytes -> BS.length bytes > heavyInput
  _ -> False

runLoop :: Allowance -> Ptr Word64 -> Ptr Int64 -> Ptr Int32 -> IO Int32
runLoop allowance code registers faultPc =
  bounded allowance
    (\limit running -> c_loop code registers limit running faultPc)
    (\limit running -> c_loop_watched code registers limit running faultPc)

runTagged :: Allowance -> Ptr Word64 -> Ptr Word8 -> Word32 -> Ptr Word8 -> Word64 -> Ptr Int32 -> IO Int32
runTagged allowance code slots slotCount arena arenaSize faultPc =
  bounded allowance
    (\limit running -> c_tagged code slots slotCount arena arenaSize limit running faultPc)
    (\limit running -> c_tagged_watched code slots slotCount arena arenaSize limit running faultPc)

-- | `depth` is the most frames the run may hold, and `arity` how many registers a call passes.
runCalls :: Allowance -> Ptr Word64 -> Ptr Int64 -> Word32 -> Word32 -> Word32 -> Ptr Int32 -> IO Int32
runCalls allowance code registers registerCount depth arity faultPc =
  bounded allowance
    (\limit running -> c_calls code registers registerCount depth arity limit running faultPc)
    (\limit running -> c_calls_watched code registers registerCount depth arity limit running faultPc)

type Entry = Int64 -> Ptr Int32 -> IO Int32

bounded :: Allowance -> Entry -> Entry -> IO Int32
bounded allowance direct patient = case allowance of
  Steps count -> direct count nullPtr
  UntilStopped -> watched (patient (-1))
{-# INLINE bounded #-}

{-| Runs the engine on a helper thread. An interruption of the asking thread
    clears `running` and goes on only once the engine has left, because the
    engine uses memory the asking thread holds. -}
watched :: (Ptr Int32 -> IO Int32) -> IO Int32
watched engine = alloca $ \running -> do
  poke running 1
  finished <- newEmptyMVar
  mask $ \restore -> do
    _ <- forkIO (try (engine running) >>= putMVar finished)
    outcome <- restore (readMVar finished)
      `onException` (poke running 0 >> uninterruptibleMask_ (readMVar finished))
    either (throwIO :: SomeException -> IO a) pure outcome
