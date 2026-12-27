{-| @Test.Type.Check.OperandSpec — each operator takes the operands it is defined on -}
module Pudu.Type.Check.OperandSpec
  ( operandProperties
  , testOperandClasses
  , testOperandInference
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck ((===), Property, conjoin, counterexample)

import Pudu.Type.Check.Common (codes, typeOfIn)

operandProperties :: [(String, IO Property)]
operandProperties =
  [ ("each operator takes the operand types it is defined on", testOperandClasses)
  , ("an operand is judged by the type inference gives it", testOperandInference)
  ]

integers, numbers :: [Text]
integers = ["Int", "UInt8", "Int64", "Int128", "BigInt"]
numbers = integers <> ["Float32", "Float64", "Decimal"]

-- | One operand type of each kind the language has.
everyType :: [Text]
everyType = numbers <>
  [ "Str", "Char", "Bool", "(Int, Str)", "(Int, fn(Int) -> Int)", "()", "Array[Int]"
  , "Option[Int]", "fn(Int) -> Int", "Point" ]

-- | Operators with the operand types each of them admits.
binaryClasses :: [([Text], [Text])]
binaryClasses =
  [ (["+"], numbers <> ["Str"])
  , (["-", "*", "/"], numbers)
  , (["%", "&", "|", "^", "&+", "&-", "&*", "+|", "-|", "*|"], integers)
  , (["<", "<=", ">", ">="], numbers <> ["Str", "Char", "Bool", "(Int, Str)"])
  , (["==", "!="], everyType)
  ]

unaryClasses :: [(Text, [Text])]
unaryClasses = [("-", numbers), ("~", integers)]

using :: Text -> Text -> [Text]
using operandType expression =
  [ "module M"
  , "type Point = { x: Int }"
  , "fn run(a: " <> operandType <> ", b: " <> operandType <> ") { let _ = " <> expression <> " }"
  ]

testOperandClasses :: IO Property
testOperandClasses = do
  binary <- sequence
    [ judged operandType ("a " <> operator <> " b") (operandType `elem` admitted)
    | (operators, admitted) <- binaryClasses, operator <- operators, operandType <- everyType ]
  shifts <- sequence
    [ judged operandType ("a " <> operator <> " 1") (operandType `elem` integers)
    | operator <- ["<<", ">>"], operandType <- everyType ]
  unary <- sequence
    [ judged operandType (operator <> "a") (operandType `elem` admitted)
    | (operator, admitted) <- unaryClasses, operandType <- everyType ]
  pure (conjoin (binary <> shifts <> unary))
 where
  judged operandType expression admitted = do
    found <- codes (using operandType expression)
    pure $ counterexample (Text.unpack (expression <> " over " <> operandType))
      (found === ["E3119" | not admitted])

testOperandInference :: IO Property
testOperandInference = do
  mixed <- codes ["module M", "fn run(a: Int, b: UInt8) -> Int { a | b }"]
  generic <- codes ["module M", "fn run[T](a: T, b: T) -> T { a + b }"]
  later <- codes
    [ "module M"
    , "fn run() -> Bool {"
    , "  let less = |a, b| a - b"
    , "  less(true, false)"
    , "}" ]
  laterNumber <- codes
    [ "module M"
    , "fn run() -> Int {"
    , "  let less = |a, b| a - b"
    , "  less(3, 2)"
    , "}" ]
  borrowed <- codes ["module M", "fn run(a: &Int, b: &Int) -> Bool { a < b }"]
  compound <- codes ["module M", "fn run() { var on = true", "  on += false }"]
  once <- codes ["module M", "fn run() -> Int { (true + false) * 2 }"]
  literal <- typeOfIn ["fn run() -> UInt8 {", "  let small: UInt8 = 12", "  small + 10", "}"] "small + 10"
  pure $ conjoin
    [ counterexample "two numbers of different types still disagree" (mixed === ["E3001"])
    , counterexample "a type parameter is left to its use" (generic === [])
    , counterexample "a type settled after the operator is refused" (later === ["E3119"])
    , counterexample "a type settled after the operator is admitted" (laterNumber === [])
    , counterexample "a borrow is judged as what it borrows" (borrowed === [])
    , counterexample "a compound assignment is judged as its operator" (compound === ["E3119"])
    , counterexample "one mistake is reported once" (once === ["E3119"])
    , counterexample "a literal takes the type beside it" (literal === "UInt8")
    ]
