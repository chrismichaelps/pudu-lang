{-| @Test.Backend.NumericMethodPrograms — the built-in `Int` and `Float64`
    methods, against `Eval.Builtin.NumericMethod`. -}
module Pudu.Backend.NumericMethodPrograms (numericMethodSuccessPrograms, numericMethodRefusalPrograms) where

import Data.Text (Text)
import qualified Data.Text as Text

numericMethodSuccessPrograms :: [(String, Text, Text)]
numericMethodSuccessPrograms =
  [ ("Int methods convert, compare, bound and raise", program
      [ "fn main() -> Int {"
      , "  let seven = 7", "  let negative = -5", "  let zero = 0", "  let least = -9223372036854775807 - 1"
      , "  print(show(seven.toFloat()) + \" \" + show(negative.toFloat()) + \" \" + show(negative.abs()) + \" \" + show(seven.abs()))"
      , "  print(show(negative.signum()) + \" \" + show(zero.signum()) + \" \" + show(seven.signum()))"
      , "  print(show(seven.min(3)) + \" \" + show(seven.max(30)) + \" \" + show(negative.min(negative)))"
      , "  print(show(seven.clamp(0, 5)) + \" \" + show(negative.clamp(0, 5)) + \" \" + show(seven.clamp(0, 10)) + \" \" + show(seven.clamp(10, 0)))"
      , "  let two = 2", "  let minusTwo = -2", "  let one = 1", "  let minusOne = -1"
      , "  print(show(two.pow(10)) + \" \" + show(seven.pow(0)) + \" \" + show(seven.pow(-2)) + \" \" + show(zero.pow(5)))"
      , "  print(show(minusTwo.pow(63)) + \" \" + show(one.pow(1000)) + \" \" + show(minusOne.pow(1001)) + \" \" + show(minusOne.pow(1000)))"
      , "  let big = 255", "  let ten = 10"
      , "  print(big.toTextRadix(16) + \" \" + negative.toTextRadix(2) + \" \" + big.toTextRadix(36) + \" \" + zero.toTextRadix(7))"
      , "  print(ten.toTextRadix(1) + \" \" + ten.toTextRadix(99) + \" \" + least.toTextRadix(16) + \" \" + least.toTextRadix(10))"
      , "  return 0", "}" ]
    , "7.0 -5.0 5 7\n-1 0 1\n3 30 -5\n5 0 7 10\n1024 1 1 0\n-9223372036854775808 1 -1 1\nff -101 73 0\n1010 a -8000000000000000 -9223372036854775808\n")
  , ("Float methods round, test and format", program
      [ "fn main() -> Int {"
      , "  let a = 2.9", "  let b = -2.9", "  let half = 2.5", "  let minusHalf = -2.5", "  let tiny = -0.5", "  let zero = 0.0"
      , "  let nan = zero / zero", "  let inf = 1.0 / zero", "  let huge = 1.0e19"
      , "  print(show(a.toInt()) + \" \" + show(b.toInt()) + \" \" + show(nan.toInt()) + \" \" + show(huge.toInt()) + \" \" + show(inf.toInt()))"
      , "  print(show(half.roundToInt()) + \" \" + show(minusHalf.roundToInt()) + \" \" + show(nan.roundToInt()) + \" \" + show(huge.roundToInt()))"
      , "  print(show(half.floor()) + \" \" + show(minusHalf.ceil()) + \" \" + show(half.round()) + \" \" + show(minusHalf.round()) + \" \" + show(b.trunc()))"
      , "  let threeHalf = 3.5"
      , "  print(show(half.roundTiesEven()) + \" \" + show(threeHalf.roundTiesEven()) + \" \" + show(tiny.roundTiesEven()) + \" \" + show(minusHalf.abs()) + \" \" + show(inf.abs()))"
      , "  print(show(nan.isNan()) + \" \" + show(a.isNan()) + \" \" + show(inf.isFinite()) + \" \" + show(nan.isFinite()) + \" \" + show(a.isFinite()))"
      , "  let pi = 3.14159", "  let tie = 2.675", "  let eighth = 0.125", "  let small = -0.001", "  let five = 5.0", "  let one = 1.0"
      , "  print(pi.toTextFixed(2) + \" \" + tie.toTextFixed(2) + \" \" + eighth.toTextFixed(2) + \" \" + half.toTextFixed(0) + \" \" + small.toTextFixed(2))"
      , "  print(five.toTextFixed(-3) + \" \" + one.toTextFixed(3) + \" \" + nan.toTextFixed(2) + \" \" + inf.toTextFixed(1) + \" \" + b.toTextFixed(4))"
      , "  return 0", "}" ]
    , "Some(2) Some(-2) None None None\nSome(3) Some(-3) None None\n2.0 -2.0 3.0 -3.0 -2.0\n2.0 4.0 -0.0 2.5 Infinity\ntrue false false false true\n3.14 2.67 0.12 2 -0.00\n5 1.000 NaN Infinity -2.9000\n")
  ]

numericMethodRefusalPrograms :: [(String, Text)]
numericMethodRefusalPrograms =
  [ ("Int.pow refuses a power past Int", program
      [ "fn main() -> Int {", "  let two = 2", "  print(show(two.pow(62)))", "  print(show(two.pow(64)))", "  return 0", "}" ])
  , ("Int.abs refuses the least Int", program
      [ "fn main() -> Int {", "  let least = -9223372036854775807 - 1", "  print(show(least.abs()))", "  return 0", "}" ])
  ]

program :: [Text] -> Text
program body = Text.unlines (["module Main", ""] <> body)
