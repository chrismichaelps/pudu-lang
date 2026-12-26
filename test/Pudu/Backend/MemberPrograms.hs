{-| @Test.Backend.MemberPrograms — reading an array's items and a tuple's
    parts, and declared methods named like built-in ones. -}
module Pudu.Backend.MemberPrograms (memberSuccessPrograms, memberModulePrograms) where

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
  , ("a declared method answers its own type for a literal and as a value", program
      [ "trait Absolute { fn abs(self: &Self) -> Str }", "impl Absolute for Int { fn abs(self: &Self) -> Str { \"distance\" } }"
      , "trait Trims { fn trim(self: &Self) -> Int }", "impl Trims for Str { fn trim(self: &Self) -> Int { 5 } }"
      , "", "fn main() -> Int {", "  let near = (-7).abs", "  let cut = \" a \".trim"
      , "  print(\"{(-7).abs()} {near()} {cut() + 1}\")", "  0", "}" ]
    , "distance distance 6\n")
  ]

-- | A module that does not see a declared method keeps the built-in one.
memberModulePrograms :: [(String, [(FilePath, Text)], Text, Text)]
memberModulePrograms =
  [ ("a method of a trait the reader does not see leaves the built-in one", [("Sizes.pudu", sizes False)], reader "import Sizes {size}" "n + 1"
    , "3 many\n")
  , ("a method of a trait the reader sees is the one called", [("Sizes.pudu", sizes True)], reader "import Sizes {Size, size}" "n"
    , "many many\n")
  ]
 where
  sizes shown = Text.unlines
    [ "module Sizes", "", (if shown then "export " else "") <> "trait Size { fn length(self: &Self) -> Str }"
    , "export impl Size for Array[Int] { fn length(self: &Self) -> Str { \"many\" } }"
    , "export fn size(xs: &Array[Int]) -> Str { xs.length() }" ]
  reader imported read' = Text.unlines
    [ "module Main", "", imported, "", "fn main() -> Int {", "  let xs = [1, 2]"
    , "  let n = xs.length()", "  print(\"{" <> read' <> "} {size(&xs)}\")", "  0", "}" ]

program :: [Text] -> Text
program body = Text.unlines (["module Main", ""] <> body)
