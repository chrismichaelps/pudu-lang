{-| @Test.Backend.OperandPrograms — operators that fail on the value a type parameter holds.

    The checker refuses an operator on a type it is not defined on, so the
    runtime failure is reached through a type parameter, whose use decides. -}
module Pudu.Backend.OperandPrograms
  ( operandRefusalPrograms ) where

import Data.Text (Text)
import qualified Data.Text as Text

-- | A value of each kind some operator refuses, by the name of its kind.
heldValues :: [(String, Text)]
heldValues =
  [ ("unit", "()"), ("Bool", "true"), ("Char", "'a'"), ("text", "\"a\""), ("empty text", "\"\"")
  , ("Float64", "1.5"), ("Float32", "1.5f32"), ("Decimal", "1.5d")
  , ("tuple", "(1, 2)"), ("record", "Point{x: 1}"), ("empty record", "Empty{}")
  , ("array", "[1]"), ("range", "2..9"), ("bytes", "\"a\".toBytes()"), ("map", "mapOf([(1, 2)])")
  , ("option", "Some(1)"), ("result", "print(\"held\")"), ("variant", "Circle(1)")
  , ("builtin", "print"), ("function", "named")
  ]

-- | One operator of each family, with the kinds of value it is defined on.
operations :: [(Text, [String])]
operations =
  [ ("left + right", numbers <> ["text", "empty text"])
  , ("left * right", numbers)
  , ("left % right", [])
  , ("left &+ right", [])
  , ("left < right", numbers <> ["Bool", "Char", "text", "empty text", "tuple"])
  , ("-left", numbers)
  , ("~left", [])
  , ("left << 1", [])
  ]
 where
  numbers = ["Float64", "Float32", "Decimal"]

operandRefusalPrograms :: [(String, Text)]
operandRefusalPrograms =
  [ (Text.unpack operation <> " over a " <> kind, applying operation value value)
  | (operation, defined) <- operations, (kind, value) <- heldValues, kind `notElem` defined
  ] <>
  [ ("a tuple holding a function is not ordered", applying "left < right" "(1, named)" "(2, named)")
  , ("a tuple holding a builtin is not ordered", applying "left <= right" "(print, 1)" "(print, 2)")
  , ("operands finish in order before the refusal", program
      [ "fn apply[T](left: T, right: T) {"
      , "  let _ = { print(\"left\")\n left } - { print(\"right\")\n right }"
      , "}"
      , "fn main() -> Int { apply((), ())\n return 0 }"
      ])
  , ("an operand failure precedes the operator refusal", program
      [ "fn failed[T](value: T) -> T { 1 / 0\n value }"
      , "fn apply[T](left: T, right: T) { let _ = failed(left) + { print(\"later\")\n right } }"
      , "fn main() -> Int { apply((), ())\n return 0 }"
      ])
  , ("a refusal inside an expanded macro", program
      [ "macro joined(left: expr, right: expr) = left + right"
      , "fn apply[T](left: T, right: T) { let _ = joined!(left, right) }"
      , "fn main() -> Int { apply((), ())\n return 0 }"
      ])
  , ("a refusal after a wide name and a tab", program
      [ "fn λ[T](left: T, right: T) {"
      , "\tlet _ = left + right"
      , "}"
      , "fn main() -> Int { λ((), ())\n return 0 }"
      ])
  , ("a refusal through a borrow", program
      [ "fn wrong[T](value: &T) { let _ = -*value }"
      , "fn main() -> Int { print(\"before\")\n wrong(&false)\n return 0 }"
      ])
  ]

applying :: Text -> Text -> Text -> Text
applying operation left right = program
  [ "type Point = { x: Int }"
  , "type Empty = {}"
  , "type Shape = Circle(Int) | Dot"
  , "fn named(value: Int) -> Int { value }"
  , "fn apply[T](left: T, right: T) { let _ = " <> operation <> " }"
  , "fn main() -> Int {"
  , "  print(\"start\")"
  , "  apply(" <> left <> ", " <> right <> ")"
  , "  return 0"
  , "}"
  ]

program :: [Text] -> Text
program body = Text.unlines (["module Main", ""] <> body)
