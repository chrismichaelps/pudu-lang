{-# LANGUAGE ForeignFunctionInterface #-}
{-| @Eval.Vm.Tagged.Run — Layer 3: runs a planned region on `pudu_vm_exec_tagged`
    and turns its outcome into written-back bindings or the evaluator's
    diagnostic for the fault. -}
module Pudu.Eval.Vm.Tagged.Run (executeTaggedRegion) where

import Data.Int (Int32, Int64)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Data.Word (Word32, Word64, Word8)
import Foreign.Marshal.Alloc (alloca, allocaBytes)
import Foreign.Marshal.Array (withArray)
import Foreign.Ptr (Ptr)
import Foreign.Storable (peek)
import Pudu.Comptime.Limits (iterationLimit)
import Pudu.Diagnostic.Arithmetic
  ( CheckedOperation (..), divideByZeroCode, divideByZeroMessage, overflowCode, overflowHelp, overflowMessage
  , negativeShiftHelp, negativeShiftMessage, shiftCode, wideShiftHelp, wideShiftMessage )
import Pudu.Eval.Env (Env, Eval, Evaluator (..), abortAt)
import Pudu.Eval.Value (Value)
import Pudu.Eval.Vm.Tagged.Isa
  ( faultDivideByZero, faultIndex, faultOutOfMemory, faultOverflowAdd, faultOverflowDivide, faultOverflowMultiply
  , faultOverflowNegate, faultOverflowSubtract, faultRange, faultShiftNegative, faultShiftWide, slotBytes )
import Pudu.Eval.Vm.Tagged.Pack (constToValue, peekSlot, pokeConst, withPacked)
import Pudu.Eval.Vm.Tagged.State (TaggedConst (..), TaggedRegion (..))
import Pudu.IntegerLiteral (IntegerKind (..))
import Pudu.Source (Span)

foreign import ccall unsafe "pudu_vm_exec_tagged"
  c_pudu_vm_exec_tagged
    :: Ptr Word64 -> Ptr Word8 -> Word32 -> Ptr Word8 -> Word64 -> Int64 -> Ptr Int32 -> IO Int32

-- | Arena a region that allocates starts with, and the most it may grow to.
arenaStart, arenaCeiling :: Int
arenaStart = 1024 * 1024
arenaCeiling = 1024 * 1024 * 1024

{-| Runs the region from `initial`. A region that runs out of arena runs again
    from the same inputs with twice the arena, since nothing it did is visible
    until it finishes; past the ceiling the answer is `Nothing` and the caller
    runs the loop the ordinary way. -}
executeTaggedRegion
  :: TaggedRegion -> Env -> [Value] -> Bool -> IO (Maybe (Either (Eval Value) [(Text, Value)]))
executeTaggedRegion region env initial limited =
  attempt (if trNeedsArena region then arenaStart else 64)
 where
  regCount = max 1 (max (length initial) (trRegCount region))
  packedConsts =
    [ (i, constToValue c)
    | (i, c) <- trConsts region
    , case c of CStr _ -> True; CArray _ -> True; _ -> False
    ]
  limit = if limited then fromIntegral iterationLimit else (-1 :: Int64)
  attempt arenaSize = do
    outcome <- runOnce arenaSize
    case outcome of
      Nothing
        | arenaSize * 2 <= arenaCeiling -> attempt (arenaSize * 2)
        | otherwise -> pure Nothing
      Just answer -> pure (Just answer)
  runOnce arenaSize =
    withArray (trCode region) $ \codePtr ->
      allocaBytes (regCount * slotBytes) $ \valPtr ->
        allocaBytes arenaSize $ \arenaPtr ->
          alloca $ \faultPcPtr ->
            withPacked valPtr (zip [0 ..] initial ++ packedConsts) $ do
              mapM_ (\(i, c) -> pokeConst valPtr i c) (trConsts region)
              fault <- c_pudu_vm_exec_tagged codePtr valPtr (fromIntegral regCount) arenaPtr (fromIntegral arenaSize) limit faultPcPtr
              if fault == 0
                then Just . Right <$> mapM (\(pos, nm, k) -> (nm,) <$> peekSlot valPtr pos k) (trWritten region)
                else
                  if fault == faultOutOfMemory
                    then pure Nothing
                    else do
                      fpc <- fromIntegral <$> peek faultPcPtr
                      Just . Left <$> faultToEval env region fpc fault

faultToEval :: Env -> TaggedRegion -> Int -> Int32 -> IO (Eval Value)
faultToEval env region pc code =
  let Evaluator run = case Map.lookup code faultReports of
        Just report -> report (Map.lookup pc (trChecks region)) sp
        Nothing ->
          abortAt (Just sp) "E7002" "loop exceeded the evaluation step limit"
            (Just "a constant is folded while the compiler runs; restructure the loop")
   in run env
 where
  sp = Map.findWithDefault (trSpan region) pc (trSpans region)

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
