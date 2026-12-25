{-# LANGUAGE ForeignFunctionInterface #-}
{-| @Test.Eval.EnginePauseSpec — a run in a register engine ends at its bound,
    stops when it is interrupted, and does not hold other threads up. -}
module Pudu.Eval.EnginePauseSpec (enginePauseProperties) where

import Control.Concurrent (forkIO, killThread, threadDelay)
import Control.Exception (finally)
import Control.Monad (foldM)
import Data.Bits (shiftL, (.|.))
import Data.Int (Int32, Int64)
import Data.Text (Text)
import qualified Data.Text as Text
import Data.Word (Word16, Word32, Word64, Word8)
import Foreign.Marshal.Alloc (alloca)
import Foreign.Marshal.Array (peekArray, withArray)
import Foreign.Marshal.Utils (with)
import Foreign.Ptr (Ptr, nullPtr)
import Foreign.Storable (peek, poke)
import GHC.Clock (getMonotonicTimeNSec)
import System.Mem (performGC)
import System.Timeout (timeout)
import Test.QuickCheck (Property, choose, conjoin, counterexample, forAll, ioProperty, (.&&.), (===))

import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Common (outcomeOf)
import Pudu.Eval.Render (renderValue)
import Pudu.Eval.VmCoverageSpec (withVm)
import Pudu.Eval.Vm.Engine (Allowance (..), runLoop, stepLimitFault)

type Loop = Ptr Word64 -> Ptr Int64 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32
type Calls = Ptr Word64 -> Ptr Int64 -> Word32 -> Word32 -> Word32 -> Int64 -> Ptr Int32 -> Ptr Int32 -> IO Int32

foreign import ccall unsafe "pudu_vm_exec" compiledLoop :: Loop
foreign import ccall unsafe "pudu_vm_exec_interp" interpretedLoop :: Loop
foreign import ccall unsafe "pudu_vm_exec_call" compiledCalls :: Calls
foreign import ccall unsafe "pudu_vm_exec_call_interp" interpretedCalls :: Calls

enginePauseProperties :: [(String, IO Property)]
enginePauseProperties =
  [ ("engine pause: a counted loop ends at the same step in both engines", countedLoops)
  , ("engine pause: a counted call ends at the same step in both engines", countedCalls)
  , ("engine pause: a cleared running word ends a run at once", clearedWord)
  , ("engine pause: an interrupted run ends", interruptedRun)
  , ("engine pause: a timeout stops endless programs", endlessPrograms)
  , ("engine pause: other threads go on beside an endless loop", othersGoOn)
  , ("engine pause: a run past its first allowance keeps its answer", longAnswers)
  ]

instruction :: Word8 -> Word16 -> Word16 -> Word16 -> Word64
instruction op dst first second =
  fromIntegral op
    .|. (fromIntegral dst `shiftL` 8)
    .|. (fromIntegral first `shiftL` 24)
    .|. (fromIntegral second `shiftL` 40)

{-| `while r0 < r1 { r0 = r0 + 1 }` over the machine-word engine. -}
countingLoop :: [Word64]
countingLoop =
  [ instruction 1 2 0 0, 1
  , instruction 9 3 0 1
  , instruction 16 0 3 6
  , instruction 3 0 0 2
  , instruction 19 0 0 2
  , instruction 0 0 0 0
  ]

{-| `down(r0, r1, r2) = if r0 <= r1 { r2 } else { down(r0 - 1, r1, r2) }`. Three
    arguments keep it out of the memo table, so every call is made. -}
countingCall :: [Word64]
countingCall =
  [ instruction 10 3 0 1
  , instruction 16 0 3 3
  , instruction 36 0 2 0
  , instruction 1 4 0 0, 1
  , instruction 4 callee 0 4
  , instruction 2 (callee + 1) 1 0
  , instruction 2 (callee + 2) 2 0
  , instruction 34 5 callee 0
  , instruction 36 0 5 0
  ]
 where
  callee = fromIntegral callStride

callStride, callDepth, callRegisters :: Int
callStride = 8
callDepth = 200
callRegisters = callStride * (callDepth + 2)

-- | The fault, the program counter it was raised at, and register 0.
type Ended = (Int32, Int32, Int64)

loopOnce :: Loop -> Int64 -> Int64 -> Ptr Int32 -> IO Ended
loopOnce engine end limit running =
  withArray countingLoop $ \code -> withArray [0, end, 0, 0] $ \registers -> alloca $ \faultPc -> do
    poke faultPc (-1)
    fault <- engine code registers limit running faultPc
    held <- peekArray 1 registers
    at <- peek faultPc
    pure (fault, at, if fault == 0 then sum held else 0)

callOnce :: Calls -> Int64 -> Int64 -> Ptr Int32 -> IO Ended
callOnce engine depth limit running =
  withArray countingCall $ \code -> withArray (depth : 0 : 77 : replicate callRegisters 0) $ \registers -> alloca $ \faultPc -> do
    poke faultPc (-1)
    fault <- engine code registers (fromIntegral callRegisters) (fromIntegral callDepth) 3 limit running faultPc
    held <- peekArray 1 registers
    at <- peek faultPc
    pure (fault, at, if fault == 0 then sum held else 0)

countedLoops :: IO Property
countedLoops = pure $ forAll (choose (0, 300)) $ \end -> forAll (choose (0, 300)) $ \limit -> ioProperty $ do
  compiled <- loopOnce compiledLoop end limit nullPtr
  interpreted <- loopOnce interpretedLoop end limit nullPtr
  let expected = if end <= limit then (0, -1, end) else (stepLimitFault, 5, 0)
  pure ((compiled, interpreted) === (expected, expected))

countedCalls :: IO Property
countedCalls = pure $ forAll (choose (0, 150)) $ \depth -> forAll (choose (0, 150)) $ \limit -> ioProperty $ do
  compiled <- callOnce compiledCalls depth limit nullPtr
  interpreted <- callOnce interpretedCalls depth limit nullPtr
  let expected = if depth <= limit then (0, -1, 77) else (stepLimitFault, 8, 0)
  pure ((compiled, interpreted) === (expected, expected))

clearedWord :: IO Property
clearedWord = do
  stopped <- with 0 everyEngine
  allowed <- with 1 everyEngine
  pure $
    (stopped === [(stepLimitFault, 5, 0), (stepLimitFault, 5, 0), (stepLimitFault, 8, 0), (stepLimitFault, 8, 0)])
      .&&. (allowed === [(0, -1, 90), (0, -1, 90), (0, -1, 77), (0, -1, 77)])
 where
  everyEngine running =
    sequence
      [ loopOnce compiledLoop 90 (-1) running
      , loopOnce interpretedLoop 90 (-1) running
      , callOnce compiledCalls 90 (-1) running
      , callOnce interpretedCalls 90 (-1) running
      ]

interruptedRun :: IO Property
interruptedRun = do
  outcome <-
    withArray countingLoop $ \code -> withArray [0, maxBound, 0, 0] $ \registers -> alloca $ \faultPc ->
      timeout 50000 (runLoop UntilStopped code registers faultPc)
  pure (outcome === Nothing)

type Program = ([Text], [Text], Text)

endlessLoop :: Program
endlessLoop = ([], ["var n = 0", "while n >= 0 { n = n + 1 }"], "n")

endlessPrograms :: IO Property
endlessPrograms = conjoin <$> mapM stops programs
 where
  stops (declarations, statements, result) = do
    ended <- timeout 200000 (outcomeOf declarations statements result)
    pure (counterexample (show (statements, result)) (fmap outcomeValue ended === Nothing))
  programs =
    [ endlessLoop
    , ([], ["var n = 0", "while n >= 0 {", "n = (n + 1) % 1000", "if n >= 0 { continue }", "n = 5", "}"], "n")
    , ([], ["let word = \"abc\"", "var n = 0", "while word.length() == 3 { n = (n + 1) % 1000 }"], "n")
    , ( ["fn walk(a: Int, b: Int, c: Int) -> Int { if a <= 0 { c } else { walk(a - 1, b, c) + walk(a - 1, c, b) } }"]
      , []
      , "walk(200, 1, 2)"
      )
    ]

-- | The longest gap between two turns of an allocating thread beside the loop.
othersGoOn :: IO Property
othersGoOn = do
  busy <- forkIO (() <$ evaluated endlessLoop)
  threadDelay 100000
  worst <- foldM turn 0 [1 .. 20 :: Int] `finally` killThread busy
  pure (counterexample ("longest pause " <> show worst <> " ms") (worst < longestPause))
 where
  turn worst _ = do
    before <- getMonotonicTimeNSec
    performGC
    after <- getMonotonicTimeNSec
    pure (max worst ((after - before) `div` 1000000))
  longestPause = 2000
  evaluated (declarations, statements, result) = outcomeOf declarations statements result

longAnswers :: IO Property
longAnswers = conjoin <$> mapM agrees programs
 where
  agrees program = do
    reference <- withVm "off" (answer program)
    checked <- withVm "on" (answer program)
    pure (counterexample (show reference) (checked === reference))
  answer (declarations, statements, result) =
    maybe Text.empty renderValue . outcomeValue <$> outcomeOf declarations statements result
  programs =
    [ ([], ["var n = 0", "var total = 0", "while n < 60000 {", "total = total + n % 7", "n = n + 1", "}"], "total")
    , ([], ["var kept: [Int] = []", "for i in 0..30000 { kept.push(i * 2) }", "var total = 0", "for k in kept { total = total + k }"], "total")
    , ( ["fn walk(a: Int, b: Int, c: Int) -> Int { if a <= 0 { c } else { walk(a - 1, b, c) + walk(a - 1, c, b) } }"]
      , []
      , "walk(15, 1, 2)"
      )
    ]
