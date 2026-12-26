{-| @Test.Eval.FloatFunctionSpec — float functions and the built-in methods of
    numbers in a loop answer what they answer outside one, at the edges of
    their ranges and for values that are not numbers. -}
module Pudu.Eval.FloatFunctionSpec (floatFunctionProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Property, conjoin)

import Pudu.Eval.VmCoverageSpec (agrees)
import Pudu.FloatKernel (KernelShape (..), floatKernelName, floatKernelShape, floatKernels)

floatFunctionProperties :: [(String, IO Property)]
floatFunctionProperties =
  [ ("float functions: every function of one value matches the evaluator", conjoin <$> mapM (agrees . single) (shaped (FloatArguments 1)))
  , ("float functions: every function of two values matches the evaluator", conjoin <$> mapM (agrees . double) (shaped (FloatArguments 2)))
  , ("float functions: bits, whole parts and conversions match the evaluator", conjoin <$> mapM agrees converted)
  , ("float functions: the methods of numbers match the evaluator", conjoin <$> mapM agrees methods)
  , ("float functions: a method that overflows reports the evaluator's diagnostic", conjoin <$> mapM agrees faults)
  , ("float functions: a name declared again is the declared one", agrees redeclared)
  ]

type Program = ([Text], [Text], Text)

shaped :: KernelShape -> [Text]
shaped shape = [floatKernelName kernel | kernel <- floatKernels, floatKernelShape kernel == shape]

-- | Halves, zeros of both signs, the limits of whole numbers, and values that are not numbers.
values :: Text
values =
  "let xs = [0.0, -0.0, 0.5, -0.5, 1.5, 2.5, -2.5, 0.49999999999999994, 1.0, -1.0, 3.7, 1.0e-300, 700.0, 1.0e300, 4503599627370497.5, "
    <> "9223372036854774784.0, 9223372036854775808.0, -9223372036854775808.0, -9223372036854777856.0, 1.0 / 0.0, -1.0 / 0.0, 0.0 / 0.0]"

-- | The answers by their bits, so two zeros differ; not a number has one form.
single, double :: Text -> Program
single name = ([], [values, "var out: Array[UInt64] = []", "for x in xs { let y = " <> name <> "(x)\n out = out.push(if y != y { 1u64 } else { floatToBits(y) }) }"], "out")
double name =
  ( []
  , [values, "var out: Array[UInt64] = []", "for x in xs { for z in xs { let y = " <> name <> "(x, z)\n out = out.push(if y != y { 1u64 } else { floatToBits(y) }) } }"]
  , "out"
  )

converted :: [Program]
converted =
  [ ([], [values, "var out: Array[Option[Int]] = []", "for x in xs { out = out.push(floatToInt(x)) }"], "out")
  , ([], ["let ns = [0, 1, -1, 9007199254740993, 9223372036854775807, -9223372036854775807]", "var out: Array[Float] = []", "for n in ns { out = out.push(floatFromInt(n)) }"], "out")
  , ([], [values, "var out: Array[Float] = []", "for x in xs { out = out.push(floatFromBits(floatToBits(x)) * 0.5) }"], "out")
  , ([], ["var a = 1", "var z = 0.0", "for i in 0..40 { let r = floatSqrt(floatFromInt(a))\n z = z + floatExp(0.0 - r) * floatSin(z)\n a = a + i * 3 }"], "(a, z)")
  ]

methods :: [Program]
methods =
  [ ([], [ints, "var out: Array[Int] = []", "for n in ns { out = out.push(" <> call <> ") }"], "out")
  | call <- ["n.signum()", "n.min(3)", "n.max(3)", "n.clamp(-2, 5)", "n.clamp(5, -2)", "(n / 2).abs()"]
  ]
    <> [ ([], [values, "var out: Array[" <> answer <> "] = []", "for x in xs { out = out.push(x." <> name <> "()) }"], "out")
       | (name, answer) <- [("toInt", "Option[Int]"), ("roundToInt", "Option[Int]"), ("isNan", "Bool"), ("isFinite", "Bool"), ("floor", "Float"), ("ceil", "Float"), ("round", "Float"), ("roundTiesEven", "Float"), ("trunc", "Float"), ("abs", "Float")]
       ]
    <> [([], [ints, "var z = 0.0", "for n in ns { z = z + n.toFloat() }"], "z")]
 where
  ints = "let ns = [0, 1, -1, 4, -7, 9223372036854775807, -9223372036854775807]"

faults :: [Program]
faults = [([], ["var n = -9223372036854775806", "var t = 0", "for i in 0..4 { t = n.abs()\n n = n - 1 }"], "t")]

redeclared :: Program
redeclared =
  ( ["fn floatSqrt(x: Float) -> Float { x + 100.0 }"]
  , ["var z = 0.0", "for i in 0..5 { z = z + floatSqrt(4.0) }"]
  , Text.pack "z"
  )
