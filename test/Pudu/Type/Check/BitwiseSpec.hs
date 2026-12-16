{-| @Test.Type.Check.BitwiseSpec — `|`, `&` and `^` take two integers of one type -}
module Pudu.Type.Check.BitwiseSpec
  ( bitwiseProperties
  , testBitwiseOperands
  ) where

import Data.Text (Text)
import Test.QuickCheck ((===), Property, conjoin, counterexample)

import Pudu.Type.Check.Common (codes, typeOfIn)

bitwiseProperties :: [(String, IO Property)]
bitwiseProperties =
  [ ("bitwise operators take two integers of one type", testBitwiseOperands)
  ]

-- | A function whose body combines two values of the named type with an operator.
combining :: Text -> Text -> [Text]
combining operandType operator =
  [ "module M"
  , "fn run(a: " <> operandType <> ", b: " <> operandType <> ") -> " <> operandType <> " {"
  , "  a " <> operator <> " b"
  , "}"
  ]

testBitwiseOperands :: IO Property
testBitwiseOperands = do
  integers <- traverse (\(width, operator) -> codes (combining width operator))
    [(width, operator) | width <- ["Int", "UInt8", "Int64", "BigInt"], operator <- ["|", "&", "^"]]
  booleans <- traverse (codes . combining "Bool") ["|", "&", "^"]
  others <- traverse (codes . uncurry combining)
    [ (operandType, operator)
    | operandType <- ["Str", "Float64", "Float32", "Char", "(Int, Int)", "()"]
    , operator <- ["|", "&", "^"] ]
  mixed <- codes
    [ "module M"
    , "fn run(a: Int, b: UInt8) -> Int { a | b }"
    ]
  generic <- codes
    [ "module M"
    , "fn run[T](a: T, b: T) -> T { a | b }"
    ]
  literal <- typeOfIn ["fn run() -> UInt8 {", "  let small: UInt8 = 12", "  small & 10", "}"] "small & 10"
  pure $ conjoin
    [ counterexample "every integer width admits every bitwise operator"
        (integers === replicate 12 [])
    , counterexample "a Bool operand is refused before it reaches a backend"
        (booleans === replicate 3 ["E3119"])
    , counterexample "so is any other non-integer"
        (others === replicate 18 ["E3119"])
    , counterexample "two integers of different types still disagree"
        (mixed === ["E3001"])
    , counterexample "an unconstrained type parameter is left to its use"
        (generic === [])
    , counterexample "the result keeps the operands' integer type"
        (literal === "UInt8")
    ]
