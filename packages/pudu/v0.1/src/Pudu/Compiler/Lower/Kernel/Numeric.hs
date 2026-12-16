{-| @Compiler.Lower.Kernel.Numeric — the built-in `Int` and `Float64` methods
    that are not a float kernel, as primitives keyed by the name
    `Pudu.NumericMethod` gives them. Overflow refuses through a guard with
    the words checked arithmetic uses. -}
module Pudu.Compiler.Lower.Kernel.Numeric (numericPrimitives) where

import Data.Text (Text)
import Pudu.Compiler.Lower.Kernel.Shape
import Pudu.Core
import Pudu.Diagnostic.Arithmetic (CheckedOperation (..), overflowCode, overflowHelp, overflowMessage)
import Pudu.FloatLiteral (FloatWidth (..))
import Pudu.IntegerLiteral (IntegerKind (..))
import Pudu.NumericMethod (NumericMethod (..), numericMethodPrimitive)

numericPrimitives :: [(Text, Primitive)]
numericPrimitives =
  [ (numericMethodPrimitive method, primitive) | (method, primitive) <- table ]
 where
  table =
    [ (IntAbs, Primitive [int] int [overflow "int_abs_fits" 1 CheckedNegate] (Plain (host "int_abs" 1)))
    , (IntSignum, Primitive [int] int [] (Plain (host "int_signum" 1)))
    , (IntMin, Primitive [int, int] int [] (Plain (host "int_min" 2)))
    , (IntMax, Primitive [int, int] int [] (Plain (host "int_max" 2)))
    , (IntClamp, Primitive [int, int, int] int [] (Plain (host "int_clamp" 3)))
    , (IntPow, Primitive [int, int] int [overflow "int_pow_fits" 2 CheckedMultiply] (Plain (host "int_pow" 2)))
    , (IntToTextRadix, Primitive [int, int] CoreTextType [] (Plain (host "int_radix" 2)))
    , (FloatRoundToInt, Primitive [f64] (option int) [] (Optional (host "float_round_whole" 1) (host "float_round_to_int" 1)))
    , (FloatIsNan, Primitive [f64] CoreBoolType [] (Plain (host "float_is_nan" 1)))
    , (FloatIsFinite, Primitive [f64] CoreBoolType [] (Plain (host "float_is_finite" 1)))
    , (FloatToTextFixed, Primitive [f64, int] CoreTextType [] (Plain (host "float_fixed" 2)))
    ]
  overflow test count operation =
    HelpedGuard (Unless (host test count)) overflowCode (overflowMessage PlatformSigned operation) overflowHelp

host :: Text -> Int -> Call
host name count = Call (KernelHost name) [] [0 .. count - 1]

int, f64 :: CoreType
int = CoreIntegerType PlatformSigned
f64 = CoreFloatType Float64Width

option :: CoreType -> CoreType
option kind = CoreSumType "Option" [kind]
