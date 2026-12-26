{-| @Eval.Vm.Tagged.Numeric — Layer 4: the float kernels and the built-in
    methods of `Int` and `Float64`. A kernel the machine rounds exactly is one
    instruction; the others name the math library's function. Each kernel and
    each method has its lowering in a table keyed by it. -}
module Pudu.Eval.Vm.Tagged.Numeric (emitKernel, emitNumericMethod, kernelNamed, numericMethodOf) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Data.Word (Word16, Word8)
import GHC.Float (castDoubleToWord64)
import Pudu.Diagnostic.Arithmetic (CheckedOperation (CheckedNegate))
import Pudu.Eval.Env (Evaluator, lookupName)
import Pudu.Eval.Value (Builtin (FloatKernelBuiltin), Value (BuiltinValue))
import Pudu.Eval.Vm.Tagged.Call (emitArgs)
import Pudu.Eval.Vm.Tagged.Isa
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), platformInt)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Eval.Vm.Tagged.Variant (someWhen)
import Pudu.FloatKernel (FloatKernel (..), floatKernelName, floatKernels)
import Pudu.Frontend.Syntax.Located (Located)
import Pudu.Frontend.Syntax.Tree (Expression)
import Pudu.IntegerLiteral (IntegerKind (..))
import Pudu.NumericMethod (NumericMethod (..), NumericReceiver (..), numericMethod)
import Pudu.Source (Span)

-- | An answer made from operands already in registers.
type Lowering = Span -> [Word16] -> TState -> Maybe Emitted

-- | What the operands must be, and the answer made from them.
data Recipe = Recipe ![TaggedKind] !Lowering

-- | The kernel a prelude name stands for.
kernelNamed :: Text -> Maybe FloatKernel
kernelNamed name = Map.lookup name kernelNames

kernelNames :: Map Text FloatKernel
kernelNames = Map.fromList [(floatKernelName kernel, kernel) | kernel <- floatKernels, Map.member kernel kernelRecipes]

-- | A call of a kernel, while its name still holds the built-in.
emitKernel :: Emitter -> Layout -> Span -> Text -> FloatKernel -> [Located Expression] -> TState -> Evaluator (Maybe Emitted)
emitKernel em layout sp name kernel args st = do
  found <- lookupName name
  case (found, Map.lookup kernel kernelRecipes) of
    (Just value@(BuiltinValue (FloatKernelBuiltin held)), Just recipe) | held == kernel -> do
      emitted <- emitArgs em layout args (relying (Held name value) st)
      pure (emitted >>= uncurry (follow sp recipe))
    _ -> pure Nothing

numericMethodOf :: TaggedKind -> Text -> Maybe NumericMethod
numericMethodOf kind name = do
  method <- receiver >>= (`numericMethod` name)
  if Map.member method methodRecipes then Just method else Nothing
 where
  receiver = case kind of
    KindInt PlatformSigned -> Just IntReceiver
    KindFloat -> Just FloatReceiver
    _ -> Nothing

-- | A built-in method of a number held in a register across its arguments.
emitNumericMethod :: Emitter -> Layout -> Span -> NumericMethod -> (Word16, TaggedKind) -> [Located Expression] -> TState -> Evaluator (Maybe Emitted)
emitNumericMethod em layout sp method received args st = do
  emitted <- emitArgs em layout args st
  pure $ do
    (operands, st1) <- emitted
    recipe <- Map.lookup method methodRecipes
    follow sp recipe (received : operands) st1

follow :: Span -> Recipe -> [(Word16, TaggedKind)] -> TState -> Maybe Emitted
follow sp (Recipe wanted lowering) operands st
  | map snd operands == wanted = lowering sp (map fst operands) st
  | otherwise = Nothing

kernelRecipes :: Map FloatKernel Recipe
kernelRecipes =
  Map.fromList $
    [ (KernelSqrt, Recipe [KindFloat] (one KindFloat opFsqrt))
    , (KernelAbs, Recipe [KindFloat] (one KindFloat opFabs))
    , (KernelFromInt, Recipe [platformInt] (one KindFloat opIntToFloat))
    , (KernelToInt, Recipe [KindFloat] whole)
    , (KernelToBits, Recipe [KindFloat] (one word64 opFloatBits))
    , (KernelFromBits, Recipe [word64] (one KindFloat opBitsFloat))
    ]
      <> [(kernel, Recipe [KindFloat] (rounded way)) | (kernel, way) <- roundings]
      <> [(kernel, Recipe [KindFloat] (library number)) | (kernel, number) <- zip unaryKernels [0 ..]]
      <> [(kernel, Recipe [KindFloat, KindFloat] (library number)) | (kernel, number) <- zip binaryKernels [unaryCount ..]]
 where
  word64 = KindInt (UnsignedKind 64)
  unaryCount = fromIntegral (length unaryKernels)

-- | The way each rounding kernel rounds, as ROUND numbers them.
roundings :: [(FloatKernel, Word16)]
roundings = [(KernelFloor, 0), (KernelCeil, 1), (KernelTrunc, roundZero), (KernelRound, roundAway), (KernelRoundEven, 4)]

roundZero, roundAway :: Word16
roundZero = 2
roundAway = 3

-- | The library's functions in the order MATH numbers them.
unaryKernels, binaryKernels :: [FloatKernel]
unaryKernels =
  [ KernelCbrt, KernelSin, KernelCos, KernelTan, KernelAsin, KernelAcos, KernelAtan
  , KernelExp, KernelLn, KernelLog2, KernelLog10, KernelSinh, KernelCosh, KernelTanh ]
binaryKernels = [KernelAtan2, KernelPow, KernelHypot]

methodRecipes :: Map NumericMethod Recipe
methodRecipes =
  Map.fromList $
    [ (IntAbs, Recipe [platformInt] magnitude)
    , (IntSignum, Recipe [platformInt] signOf)
    , (IntMin, Recipe [platformInt, platformInt] least)
    , (IntMax, Recipe [platformInt, platformInt] greatest)
    , (IntClamp, Recipe [platformInt, platformInt, platformInt] clamped)
    , (FloatRoundToInt, Recipe [KindFloat] (\sp rs st -> rounded roundAway sp rs st >>= \(r, _, st1) -> whole sp [r] st1))
    , (FloatIsNan, Recipe [KindFloat] notNumber)
    , (FloatIsFinite, Recipe [KindFloat] finite)
    ]
      <> [ (method, recipe)
         | (method, kernel) <- kernelMethods
         , Just recipe <- [Map.lookup kernel kernelRecipes]
         ]
 where
  kernelMethods =
    [ (IntToFloat, KernelFromInt), (FloatToInt, KernelToInt), (FloatFloor, KernelFloor), (FloatCeil, KernelCeil)
    , (FloatRound, KernelRound), (FloatRoundTiesEven, KernelRoundEven), (FloatTrunc, KernelTrunc), (FloatAbs, KernelAbs) ]

make :: TaggedKind -> Word8 -> Word16 -> Word16 -> TState -> Maybe Emitted
make kind op a b st = do
  (rDst, st1) <- tAlloc st
  pure (rDst, kind, tEmit Nothing op rDst a b st1)

one :: TaggedKind -> Word8 -> Lowering
one kind op _ rs st = case rs of
  [r] -> make kind op r 0 st
  _ -> Nothing

rounded :: Word16 -> Lowering
rounded way _ rs st = case rs of
  [r] -> make KindFloat opRound r way st
  _ -> Nothing

-- | A function of one value reads it as both operands.
library :: Word8 -> Lowering
library number _ rs st = case rs of
  [r] -> called r r
  [a, b] -> called a b
  _ -> Nothing
 where
  called a b = (\(r, kind, st1) -> (r, kind, tNumbered number st1)) <$> make KindFloat opMath a b st

{-| The whole part of a float, or `None` for one that is not a number or whose
    whole part no `Int` holds. Every float from the least `Int` up to, but not
    at, the power above the greatest has one. -}
whole :: Lowering
whole sp rs st = case rs of
  [r] -> do
    (rLow, st1) <- tConst (CFloat (castDoubleToWord64 (-wordLimit))) st
    (rHigh, st2) <- tConst (CFloat (castDoubleToWord64 wordLimit)) st1
    (rFrom, _, st3) <- make KindBool opFcmpLe rLow r st2
    (rBelow, _, st4) <- make KindBool opFcmpLt r rHigh st3
    (rHolds, _, st5) <- make KindBool opBitAnd rFrom rBelow st4
    someWhen sp rHolds (make platformInt opFloatToInt r 0) st5
  _ -> Nothing
 where
  wordLimit = 9223372036854775808 :: Double

{-| `held`, or `other` when the register `test` is true. -}
select :: Word16 -> Word16 -> Word16 -> TState -> Maybe Emitted
select test held other st = do
  (rDst, _, st1) <- make platformInt opMov held 0 st
  let st2 = tEmit Nothing opMov rDst other 0 (tEmit Nothing opJz 0 test 0 st1)
  pure (rDst, platformInt, tPatchJump (tPc st1) opJz test (tPc st2) st2)

least, greatest, clamped, magnitude, signOf :: Lowering
least _ rs st = case rs of
  [a, b] -> make KindBool opCmpLt b a st >>= \(test, _, st1) -> select test a b st1
  _ -> Nothing
greatest _ rs st = case rs of
  [a, b] -> make KindBool opCmpLt a b st >>= \(test, _, st1) -> select test a b st1
  _ -> Nothing
clamped sp rs st = case rs of
  [r, low, high] -> do
    (rBelow, _, st1) <- least sp [r, high] st
    (test, _, st2) <- make KindBool opCmpLt r low st1
    select test rBelow low st2
  _ -> Nothing
magnitude sp rs st = case rs of
  [r] -> do
    (rZero, st1) <- tConst (CInt 0) st
    (test, _, st2) <- make KindBool opCmpLt r rZero st1
    (rDst, _, st3) <- make platformInt opMov r 0 st2
    let st4 = tChecked sp PlatformSigned CheckedNegate opNeg rDst r 0 (tEmit Nothing opJz 0 test 0 st3)
    pure (rDst, platformInt, tPatchJump (tPc st3) opJz test (tPc st4) st4)
  _ -> Nothing
signOf _ rs st = case rs of
  [r] -> do
    (rZero, st1) <- tConst (CInt 0) st
    (rAbove, _, st2) <- make KindBool opCmpLt rZero r st1
    (rBelow, _, st3) <- make KindBool opCmpLt r rZero st2
    make platformInt opSub rAbove rBelow st3
  _ -> Nothing

notNumber, finite :: Lowering
notNumber _ rs st = case rs of
  [r] -> make KindBool opFcmpEq r r st >>= \(rSame, _, st1) -> make KindBool opNot rSame 0 st1
  _ -> Nothing
finite _ rs st = case rs of
  [r] -> do
    (rMost, st1) <- tConst (CFloat (castDoubleToWord64 greatestFinite)) st
    (rSize, _, st2) <- make KindFloat opFabs r 0 st1
    make KindBool opFcmpLe rSize rMost st2
  _ -> Nothing
 where
  greatestFinite = 1.7976931348623157e308 :: Double
