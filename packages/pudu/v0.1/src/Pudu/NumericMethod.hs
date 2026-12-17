{-| @Program.NumericMethod — Layer 0: the built-in methods of `Int` and
    `Float64`, named once.

    The checker, the evaluator and the native lowering read this table, so
    they cannot disagree about which methods exist, what they take or what
    they answer. A method that is a float kernel names that kernel; the rest
    name a primitive the native lowering builds. Implementations live in each
    layer; this module states identity only. -}
module Pudu.NumericMethod
  ( NumericMethod (..)
  , NumericReceiver (..)
  , Operand (..)
  , numericMethod
  , numericMethodName
  , numericMethodNames
  , numericMethodPrimitive
  , numericMethodSignature
  , numericReceiverOf
  ) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Pudu.FloatKernel (FloatKernel (..), floatKernelName)

-- | The scalar types that carry built-in methods.
data NumericReceiver = IntReceiver | FloatReceiver
  deriving stock (Eq, Ord, Show, Enum, Bounded)

data NumericMethod
  = IntToFloat
  | IntAbs
  | IntSignum
  | IntMin
  | IntMax
  | IntClamp
  | IntPow
  | IntToTextRadix
  | FloatToInt
  | FloatRoundToInt
  | FloatFloor
  | FloatCeil
  | FloatRound
  | FloatRoundTiesEven
  | FloatTrunc
  | FloatAbs
  | FloatIsNan
  | FloatIsFinite
  | FloatToTextFixed
  deriving stock (Eq, Ord, Show, Enum, Bounded)

-- | The type of one operand or of the answer.
data Operand = OperandInt | OperandFloat | OperandBool | OperandText | OperandOptionInt
  deriving stock (Eq, Show)

-- | Each method by its receiver and the name a program writes.
methodTable :: Map.Map (NumericReceiver, Text) NumericMethod
methodTable = Map.fromList [((numericReceiverOf method, numericMethodName method), method) | method <- [minBound .. maxBound]]

numericMethod :: NumericReceiver -> Text -> Maybe NumericMethod
numericMethod receiver name = Map.lookup (receiver, name) methodTable

-- | The names a receiver answers, in declaration order.
numericMethodNames :: NumericReceiver -> [Text]
numericMethodNames receiver = [numericMethodName method | method <- [minBound .. maxBound], numericReceiverOf method == receiver]

numericReceiverOf :: NumericMethod -> NumericReceiver
numericReceiverOf method = if method < FloatToInt then IntReceiver else FloatReceiver

numericMethodName :: NumericMethod -> Text
numericMethodName method = case method of
  IntToFloat -> "toFloat"
  IntAbs -> "abs"
  IntSignum -> "signum"
  IntMin -> "min"
  IntMax -> "max"
  IntClamp -> "clamp"
  IntPow -> "pow"
  IntToTextRadix -> "toTextRadix"
  FloatToInt -> "toInt"
  FloatRoundToInt -> "roundToInt"
  FloatFloor -> "floor"
  FloatCeil -> "ceil"
  FloatRound -> "round"
  FloatRoundTiesEven -> "roundTiesEven"
  FloatTrunc -> "trunc"
  FloatAbs -> "abs"
  FloatIsNan -> "isNan"
  FloatIsFinite -> "isFinite"
  FloatToTextFixed -> "toTextFixed"

-- | The arguments after the receiver, and the answer.
numericMethodSignature :: NumericMethod -> ([Operand], Operand)
numericMethodSignature method = case method of
  IntToFloat -> ([], OperandFloat)
  IntAbs -> ([], OperandInt)
  IntSignum -> ([], OperandInt)
  IntMin -> ([OperandInt], OperandInt)
  IntMax -> ([OperandInt], OperandInt)
  IntClamp -> ([OperandInt, OperandInt], OperandInt)
  IntPow -> ([OperandInt], OperandInt)
  IntToTextRadix -> ([OperandInt], OperandText)
  FloatToInt -> ([], OperandOptionInt)
  FloatRoundToInt -> ([], OperandOptionInt)
  FloatIsNan -> ([], OperandBool)
  FloatIsFinite -> ([], OperandBool)
  FloatToTextFixed -> ([OperandInt], OperandText)
  _ -> ([], OperandFloat)

{-| The primitive the native lowering calls with the receiver first. A float
    kernel answers under its prelude name; the others carry a dot, which no
    program can write in a name, so only a method call reaches them. -}
numericMethodPrimitive :: NumericMethod -> Text
numericMethodPrimitive method = case method of
  IntToFloat -> floatKernelName KernelFromInt
  FloatToInt -> floatKernelName KernelToInt
  FloatFloor -> floatKernelName KernelFloor
  FloatCeil -> floatKernelName KernelCeil
  FloatRound -> floatKernelName KernelRound
  FloatRoundTiesEven -> floatKernelName KernelRoundEven
  FloatTrunc -> floatKernelName KernelTrunc
  FloatAbs -> floatKernelName KernelAbs
  _ -> (if numericReceiverOf method == IntReceiver then "int." else "float.") <> numericMethodName method
