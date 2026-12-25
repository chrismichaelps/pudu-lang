{-| @Eval.Vm.Tagged.Convert — Layer 3: `convertInteger[T](value)`. Every
    integer kind keeps its value in the slot, extended to 64 bits, so a
    conversion copies the slot and answers whether the value stands in the
    range of `T`. A conversion whose range holds every value of the source
    has nothing to test. -}
module Pudu.Eval.Vm.Tagged.Convert (emitConvert) where

import Data.Word (Word16)
import Pudu.Eval.Env (Evaluator, lookupName)
import Pudu.Eval.Value (Builtin (ConvertIntegerBuiltin), Value (BuiltinValue))
import Pudu.Eval.Vm.Tagged.Isa (opBitAnd, opCmpLe, opJz, opMov)
import Pudu.Eval.Vm.Tagged.Kind (IntSpec (..), TaggedKind (..), intSpec)
import Pudu.Eval.Vm.Tagged.Reason (convertName)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Eval.Vm.Tagged.Variant (emitNone, someOf)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Expression)
import Pudu.IntegerLiteral (IntegerKind)
import Pudu.Source (Span)

{-| The conversion of `argument`, while the name still holds the built-in. A
    value that does not fit answers `None`. -}
emitConvert :: Emitter -> Layout -> Span -> IntegerKind -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitConvert em layout sp target argument st = do
  found <- lookupName convertName
  case found of
    Just value@(BuiltinValue ConvertIntegerBuiltin) -> do
      emitted <- emExpr em layout argument (relying (Held convertName value) st)
      pure (emitted >>= converted)
    _ -> pure Nothing
 where
  converted (r, kind, st1) = case kind of
    KindInt source -> do
      from <- intSpec source
      to <- intSpec target
      let some = someOf sp (r, KindInt target)
      case testsOf (rangeOf from) (rangeOf to) of
        [] -> some st1
        tests -> do
          (rNone, _, st2) <- emitNone sp st1
          (rDst, st3) <- tAlloc st2
          (rFits, st4) <- fits r tests (tEmit Nothing opMov rDst rNone 0 st3)
          let leaving = tPc st4
          (rSome, held, st5) <- some (tEmit Nothing opJz 0 rFits 0 st4)
          let st6 = tEmit Nothing opMov rDst rSome 0 st5
          pure (rDst, held, tPatchJump leaving opJz rFits (tPc st6) st6)
    _ -> Nothing

-- | A bound a value is tested against, as a signed 64-bit comparison.
data Test = AtLeast !Integer | AtMost !Integer

{-| What tells a value of one range from those outside another, read from a
    slot as a signed number. An unsigned 64-bit value past the signed range
    reads as a negative one, so the lower test turns it away. -}
testsOf :: (Integer, Integer) -> (Integer, Integer) -> [Test]
testsOf (fromLow, fromHigh) (toLow, toHigh) =
  [AtLeast 0 | wraps && toHigh < fromHigh]
    <> [AtLeast toLow | not wraps, toLow > fromLow]
    <> [AtMost toHigh | toHigh < min fromHigh signedHigh]
 where
  wraps = fromHigh > signedHigh
  signedHigh = snd (rangeOf (IntSpec 64 True Nothing))

rangeOf :: IntSpec -> (Integer, Integer)
rangeOf spec
  | specSigned spec = (negate (2 ^ (width - 1)), 2 ^ (width - 1) - 1)
  | otherwise = (0, 2 ^ width - 1)
 where
  width = fromIntegral (specWidth spec) :: Int

-- | A register holding whether the value passes every test.
fits :: Word16 -> [Test] -> TState -> Maybe (Word16, TState)
fits r tests st = do
  (answers, st1) <- each tests st
  case answers of
    [only] -> Just (only, st1)
    [low, high] -> do
      (rBoth, st2) <- tAlloc st1
      pure (rBoth, tEmit Nothing opBitAnd rBoth low high st2)
    _ -> Nothing
 where
  each [] cur = Just ([], cur)
  each (test : rest) cur = do
    (rBound, cur1) <- tConst (CInt (fromInteger (bound test))) cur
    (rHolds, cur2) <- tAlloc cur1
    let (a, b) = case test of
          AtLeast _ -> (rBound, r)
          AtMost _ -> (r, rBound)
    (others, cur3) <- each rest (tEmit Nothing opCmpLe rHolds a b cur2)
    pure (rHolds : others, cur3)
  bound test = case test of
    AtLeast low -> low
    AtMost high -> high
