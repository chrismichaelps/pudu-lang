{-| @Eval.Vm.Tagged.Run — Layer 3: runs a planned region on the tagged engine
    and turns its outcome into written-back bindings or the evaluator's
    diagnostic for the fault. -}
module Pudu.Eval.Vm.Tagged.Run (executeTaggedFunction, executeTaggedRegion) where

import Data.Int (Int32)
import Data.IORef (newIORef, readIORef)
import qualified Data.IntMap.Strict as IntMap
import qualified Data.ByteString.Unsafe as ByteString
import qualified Data.Map.Strict as Map
import Data.Sequence (Seq)
import qualified Data.Sequence as Seq
import qualified Data.Set as Set
import Data.Text (Text)
import Data.Word (Word8)
import Foreign.Marshal.Alloc (alloca, allocaBytes)
import Foreign.ForeignPtr (ForeignPtr)
import Foreign.Ptr (Ptr, castPtr, plusPtr)
import Foreign.Storable (peek)
import Pudu.Diagnostic.Arithmetic
  ( CheckedOperation (..), divideByZeroCode, divideByZeroMessage, overflowCode, overflowHelp, overflowMessage
  , negativeShiftHelp, negativeShiftMessage, shiftCode, wideShiftHelp, wideShiftMessage )
import Pudu.Eval.Env (Env, Eval, Evaluator (..), abortAt, envCarriedSums, within)
import Pudu.Eval.Value (Value (..))
import Pudu.Eval.Vm.Engine (Allowance (..), runTagged, startingAllowance, stepLimitFault)
import Pudu.Eval.Vm.Memory (withMemory)
import Pudu.Eval.Vm.Tagged.Isa
  ( faultDivideByZero, faultIndex, faultOutOfMemory, faultOverflowAdd, faultOverflowDivide, faultOverflowMultiply
  , faultOverflowNegate, faultOverflowSubtract, faultRange, faultShiftNegative, faultShiftWide, faultStackOverflow
  , slotBytes )
import Pudu.Eval.Vm.Tagged.Inputs (heldInputs, keptItems)
import Pudu.Eval.Vm.Tagged.Pack (Known, Packing (..), constToValue, peekSlot, pokeConst, withKept, withPacked)
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..))
import Pudu.Eval.Vm.Tagged.State (Returned (..), TaggedConst (..), TaggedRegion (..))
import Pudu.IntegerLiteral (IntegerKind (..))
import Pudu.Source (Span)

-- | Arena a region that allocates starts with, and the most it may grow to.
arenaStart, arenaCeiling :: Int
arenaStart = 32 * 1024
arenaCeiling = 1024 * 1024 * 1024

{-| The arena to run again with after one ran short. Growing eightfold keeps
    the work of the runs that fell short a small part of the last one's. -}
largerArena :: Int -> Maybe Int
largerArena size
  | size >= arenaCeiling = Nothing
  | otherwise = Just (min arenaCeiling (size * 8))

{-| Runs the region from `initial`: the names it wrote, and what it returned
    from its function with, when it did. A region that runs out of arena runs again
    from the same inputs with a larger arena, since nothing it did is visible
    until it finishes; past the ceiling the answer is `Nothing` and the caller
    runs the loop the ordinary way. One that spends its allowance runs again
    until it ends, unless it is folding, where the allowance is the limit. -}
executeTaggedRegion
  :: TaggedRegion -> Env -> [Value] -> Bool -> IO (Maybe (Either (Eval Value) ([(Text, Value)], Maybe Value)))
executeTaggedRegion region env initial limited = do
  given <- givenTo region env initial
  attempt given (startingAllowance limited (map snd (givenPacked given))) (firstArena region initial)
 where
  regCount = max 1 (max (length initial) (trRegCount region))
  written known valPtr = mapM (\(pos, nm, k) -> (nm,) <$> peekSlot known valPtr pos k) (trWritten region)
  -- What the loop returned from its function with, when a `return` ended it.
  returned known valPtr = case trReturned region of
    Nothing -> pure Nothing
    Just (Returned did held kind) -> do
      reached <- peekSlot known valPtr did KindBool
      if reached == BoolValue True then Just <$> maybe (pure UnitValue) (peekSlot known valPtr held) kind else pure Nothing
  attempt given allowance arenaSize = do
    outcome <- runCode env region regCount arenaSize given allowance (\known valPtr -> (,) <$> written known valPtr <*> returned known valPtr)
    case outcome of
      Finished finals -> pure (Just (Right finals))
      Faulted pc fault -> Just . Left <$> faultToEval env region pc fault
      NeedsArena -> maybe (pure Nothing) (attempt given allowance) (largerArena arenaSize)
      NeedsFrames -> pure Nothing
      NeedsTime pc
        | limited -> Just . Left <$> faultToEval env region pc stepLimitFault
        | otherwise -> attempt given UntilStopped arenaSize

{-| Runs a function region on `args`, with room for `firstFrames` frames at
    first. A run that needs more frames runs again with four times as many,
    up to `maxFrames`; past that, or past the arena ceiling, the answer is
    `Nothing` and the caller runs the call the ordinary way, which reports
    the depth the way every call does. A folding run that spends its allowance
    answers `Nothing` too, because calls count toward it and the evaluator
    limits only loops. -}
executeTaggedFunction
  :: TaggedRegion -> TaggedKind -> Int -> Env -> [Value] -> Bool -> IO (Maybe (Either (Eval Value) Value))
executeTaggedFunction region kind maxFrames env args limited = do
  given <- givenTo region env args
  attempt given (startingAllowance limited (map snd (givenPacked given))) (firstArena region args) (min firstFrames maxFrames)
 where
  stride = max 1 (trRegCount region)
  attempt given allowance arenaSize frames = do
    outcome <- runCode env region (stride * (frames + 1)) arenaSize given allowance (\known valPtr -> peekSlot known valPtr 0 kind)
    case outcome of
      Finished answer -> pure (Just (Right answer))
      Faulted pc fault -> Just . Left <$> faultToEval env region pc fault
      NeedsArena -> maybe (pure Nothing) (\larger -> attempt given allowance larger frames) (largerArena arenaSize)
      NeedsFrames
        | frames < maxFrames -> attempt given allowance arenaSize (min maxFrames (frames * 4))
        | otherwise -> pure Nothing
      NeedsTime _
        | limited -> pure Nothing
        | otherwise -> attempt given UntilStopped arenaSize frames

{-| What a region is entered with, by register: arrays whose packed items the
    run keeps, with the arrays, and values packed for this entry. -}
data Given = Given
  { givenHeld :: ![(Int, Seq Value, ForeignPtr Word8)]
  , givenPacked :: ![(Int, Value)]
  }

givenTo :: TaggedRegion -> Env -> [Value] -> IO Given
givenTo region env = fmap (uncurry Given) . heldInputs env (Set.fromList [position | (position, _, _) <- trWritten region])

-- | Frames a function region starts with.
firstFrames :: Int
firstFrames = 64

{-| Room for twice the longest array the region is given: one that builds an
    array of that length then does not run again for want of room. -}
firstArena :: TaggedRegion -> [Value] -> Int
firstArena region given
  | trNeedsArena region = min arenaCeiling (maximum (arenaStart : map room given))
  | otherwise = 64
 where
  room value = case value of
    ArrayValue items -> 2 * slotBytes * Seq.length items
    _ -> 0

-- | How one run ended: its answer, a fault the program reports, or a want of room or time.
data Outcome a = Finished a | Faulted Int Int32 | NeedsArena | NeedsFrames | NeedsTime Int

{-| One run over `regCount` registers and at least `arenaSize` bytes of arena, with
    `given` in its first registers. Nothing it did is visible until `answer`
    reads it, so a run short of room can simply run again with more. -}
runCode :: Env -> TaggedRegion -> Int -> Int -> Given -> Allowance -> (Known -> Ptr Word8 -> IO a) -> IO (Outcome a)
runCode env region regCount arenaSize given allowance answer = do
  known <- newIORef IntMap.empty
  let packing = Packing (envCarriedSums env) (keptItems env) known
  ByteString.unsafeUseAsCString (trProgram region) $ \code ->
    allocaBytes (regCount * slotBytes) $ \valPtr ->
      room $ \roomSize arenaPtr ->
        alloca $ \faultPcPtr ->
          withHeld packing valPtr (givenHeld given) $ withPacked packing valPtr (givenPacked given ++ packedConsts) $ do
            mapM_ (\(i, c) -> pokeConst valPtr i c) (trConsts region)
            fault <- runTagged allowance (castPtr code) valPtr (fromIntegral regCount) arenaPtr (fromIntegral roomSize) faultPcPtr
            case Map.lookup fault roomFaults of
              _ | fault == 0 -> Finished <$> (readIORef known >>= \seen -> answer seen valPtr)
              Just short -> pure short
              _ | fault == stepLimitFault -> NeedsTime . fromIntegral <$> peek faultPcPtr
              Nothing -> (\pc -> Faulted (fromIntegral pc) fault) <$> peek faultPcPtr
 where
  -- A region that allocates nothing has no use for kept memory.
  room action
    | trNeedsArena region = withMemory arenaSize action
    | otherwise = allocaBytes arenaSize (action arenaSize)
  withHeld _ _ [] action = action
  withHeld packing base ((position, items, buffer) : rest) action =
    withKept packing (base `plusPtr` (position * slotBytes)) items buffer (withHeld packing base rest action)
  packedConsts =
    [ (i, constToValue c)
    | (i, c) <- trConsts region
    , case c of CStr _ -> True; CArray _ -> True; _ -> False
    ]

-- | The faults that only say the run was given too little room, by code.
roomFaults :: Map.Map Int32 (Outcome a)
roomFaults = Map.fromList [(faultOutOfMemory, NeedsArena), (faultStackOverflow, NeedsFrames)]

faultToEval :: Env -> TaggedRegion -> Int -> Int32 -> IO (Eval Value)
faultToEval env region pc code =
  let Evaluator run = within calls $ case Map.lookup code faultReports of
        Just report -> report (Map.lookup pc (trChecks region)) sp
        Nothing ->
          abortAt (Just sp) "E7002" "loop exceeded the evaluation step limit"
            (Just "a constant is folded while the compiler runs; restructure the loop")
   in run env
 where
  (sp, calls) = Map.findWithDefault (trSpan region, []) pc (trSpans region)

type FaultReport = Maybe (IntegerKind, CheckedOperation) -> Span -> Evaluator Value

-- | The diagnostic each fault code stands for, keyed by the code.
faultReports :: Map.Map Int32 FaultReport
faultReports =
  Map.fromList
    [ (faultDivideByZero, \_ sp -> abortAt (Just sp) divideByZeroCode divideByZeroMessage Nothing)
    , (faultOverflowAdd, overflow CheckedAdd)
    , (faultOverflowSubtract, overflow CheckedSubtract)
    , (faultOverflowMultiply, overflow CheckedMultiply)
    , (faultOverflowDivide, overflow CheckedDivide)
    , (faultOverflowNegate, overflow CheckedNegate)
    , (faultRange, overflow CheckedAdd)
    , (faultIndex, \_ sp -> abortAt (Just sp) "E7004" "index out of range" Nothing)
    , (faultShiftNegative, \_ sp -> abortAt (Just sp) shiftCode negativeShiftMessage (Just negativeShiftHelp))
    , (faultShiftWide, \check sp ->
        abortAt (Just sp) shiftCode (wideShiftMessage (maybe PlatformSigned fst check)) (Just wideShiftHelp))
    ]
 where
  overflow fallback check sp =
    let (kind, operation) = maybe (PlatformSigned, fallback) id check
     in abortAt (Just sp) overflowCode (overflowMessage kind operation) (Just overflowHelp)
