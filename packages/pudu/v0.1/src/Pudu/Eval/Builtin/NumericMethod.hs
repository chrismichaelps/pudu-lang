{-| @Eval.Builtin.NumericMethod — Layer 2: the built-in methods of `Int` and
    `Float64`, applied. A method that is a float kernel runs that kernel; the
    integer methods report overflow as checked arithmetic does. -}
module Pudu.Eval.Builtin.NumericMethod
  ( callNumericMethod
  , fixedDigits
  , radixText
  ) where

import Data.Char (intToDigit)
import Data.Text (Text)
import qualified Data.Text as Text
import Numeric (showIntAtBase)

import Pudu.Diagnostic.Arithmetic (CheckedOperation (..))
import Pudu.Eval.Builtin.Numeric (callFloatKernel)
import Pudu.Eval.Env (Evaluator, abortAt)
import Pudu.Eval.Operator (checkedResult)
import Pudu.Eval.Value (Value (..))
import Pudu.FloatKernel (FloatKernel (..))
import Pudu.FloatLiteral (FloatWidth (Float64Width))
import Pudu.NumericMethod (NumericMethod (..), numericMethodName)
import Pudu.Runtime.FloatKernel (applyFloatUnary)
import Pudu.Source (Span)

-- | The widest fraction `toTextFixed` writes.
maxFixedDigits :: Integer
maxFixedDigits = 64

callNumericMethod :: Span -> NumericMethod -> Value -> [Value] -> Evaluator Value
callNumericMethod spanValue method receiver arguments = case (method, receiver, arguments) of
  (IntToFloat, IntValue _ _, []) -> kernel KernelFromInt
  (IntAbs, IntValue kind number, []) -> checkedResult spanValue kind CheckedNegate (abs number)
  (IntSignum, IntValue kind number, []) -> pure (IntValue kind (signum number))
  (IntMin, IntValue kind number, [IntValue _ other]) -> pure (IntValue kind (min number other))
  (IntMax, IntValue kind number, [IntValue _ other]) -> pure (IntValue kind (max number other))
  (IntClamp, IntValue kind number, [IntValue _ lower, IntValue _ upper]) ->
    pure (IntValue kind (if number < lower then lower else min number upper))
  (IntPow, IntValue kind number, [IntValue _ power']) -> power kind number power'
  (IntToTextRadix, IntValue _ number, [IntValue _ radix]) -> pure (StrValue (radixText radix number))
  (FloatToInt, FloatValue _ _, []) -> kernel KernelToInt
  (FloatRoundToInt, FloatValue _ x, []) ->
    callFloatKernel spanValue KernelToInt [FloatValue Float64Width (applyFloatUnary KernelRound x)]
  (FloatFloor, FloatValue _ _, []) -> kernel KernelFloor
  (FloatCeil, FloatValue _ _, []) -> kernel KernelCeil
  (FloatRound, FloatValue _ _, []) -> kernel KernelRound
  (FloatRoundTiesEven, FloatValue _ _, []) -> kernel KernelRoundEven
  (FloatTrunc, FloatValue _ _, []) -> kernel KernelTrunc
  (FloatAbs, FloatValue _ _, []) -> kernel KernelAbs
  (FloatIsNan, FloatValue _ x, []) -> pure (BoolValue (isNaN x))
  (FloatIsFinite, FloatValue _ x, []) -> pure (BoolValue (not (isNaN x || isInfinite x)))
  (FloatToTextFixed, FloatValue _ x, [IntValue _ digits]) -> pure (StrValue (fixedDigits digits x))
  _ -> abortAt (Just spanValue) "E7012" ("wrong arguments for the method " <> numericMethodName method) Nothing
 where
  kernel which = callFloatKernel spanValue which [receiver]
  -- A base of magnitude two or more overflows past exponent 63, so the
  -- power is only formed when it can be held.
  power kind number times
    | times <= 0 = pure (IntValue kind 1)
    | abs number >= 2 && times > 63 = checkedResult spanValue kind CheckedMultiply (2 ^ (128 :: Int))
    | otherwise = checkedResult spanValue kind CheckedMultiply (number ^ times)

{-| The integer in `radix`, clamped to 2 through 36, with lower-case digits and
    a leading minus for a negative value. -}
radixText :: Integer -> Integer -> Text
radixText radix number =
  (if number < 0 then "-" else "") <> Text.pack (showIntAtBase base intToDigit (abs number) "")
 where
  base = max 2 (min 36 radix)

{-| The float with exactly `digits` fraction digits, clamped to 0 through 64:
    the exact binary value rounded half to even, so the text agrees with a
    platform formatter. A negative value keeps its sign even when it rounds to
    zero. NaN and the infinities are written as `show` writes them. -}
fixedDigits :: Integer -> Double -> Text
fixedDigits digits x
  | isNaN x = "NaN"
  | isInfinite x = if x > 0 then "Infinity" else "-Infinity"
  | otherwise = sign <> whole <> fraction
 where
  places = fromInteger (max 0 (min maxFixedDigits digits)) :: Int
  sign = if x < 0 || isNegativeZero x then "-" else ""
  scaled = round (toRational (abs x) * 10 ^ places) :: Integer
  shown = Text.pack (show scaled)
  padded = Text.replicate (places + 1 - Text.length shown) "0" <> shown
  (whole, rest) = Text.splitAt (Text.length padded - places) padded
  fraction = if places == 0 then "" else "." <> rest
