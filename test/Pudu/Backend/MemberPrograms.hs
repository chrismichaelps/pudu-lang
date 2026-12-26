{-| @Test.Backend.MemberPrograms — reading an array's items and a tuple's
    parts, and declared methods named like built-in ones. -}
module Pudu.Backend.MemberPrograms (memberSuccessPrograms) where

import Data.Text (Text)
import qualified Data.Text as Text

memberSuccessPrograms :: [(String, Text, Text)]
memberSuccessPrograms =
  [ ("items of an array read past both ends", program
      [ "type Pin = { name: Str, spot: (Int, Int) }", "", "fn main() -> Int {"
      , "  let xs = [4, 5, 6]", "  let none: Array[Str] = []"
      , "  print(\"{xs.first()} {xs.last()} {xs.at(1)} {xs.at(3)} {xs.at(-1)}\")"
      , "  print(\"{none.first()} {none.last()} {none.at(0)} {[[1, 2], []].last()}\")"
      , "  let pins = [Pin{name: \"a\", spot: (1, 2)}]"
      , "  print(\"{pins.first()} {pins[0].spot.second}\")", "  0", "}" ]
    , "Some(4) Some(6) Some(5) None None\nNone None None Some([])\nSome(Pin{name: \"a\", spot: (1, 2)}) 2\n")
  , ("a part of a tuple that is a function is called", program
      [ "fn main() -> Int {", "  let held = (|n: Int| n + 1, \"b\")"
      , "  print(\"{held.first(4)} {held.second}\")", "  0", "}" ]
    , "5 b\n")
  , ("a declared method wins over a built-in one, called and read as a value", program
      [ "trait Size { fn length(self: &Self) -> Int }", "impl Size for Array[Int] { fn length(self: &Self) -> Int { 77 } }"
      , "trait Absolute { fn abs(self: &Self) -> Int }", "impl Absolute for Int { fn abs(self: &Self) -> Int { 44 } }"
      , "trait Head { fn first(self: &Self) -> Str }", "impl Head for Array[Bool] { fn first(self: &Self) -> Str { \"mine\" } }"
      , "", "fn main() -> Int {", "  let xs = [1, 2]", "  let size = xs.length"
      , "  print(\"{xs.length()} {size()} {(5).abs()} {[true].first()}\")", "  0", "}" ]
    , "77 77 44 mine\n")
  ]

program :: [Text] -> Text
program body = Text.unlines (["module Main", ""] <> body)
