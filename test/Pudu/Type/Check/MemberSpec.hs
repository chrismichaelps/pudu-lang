{-| @Test.Type.Check.MemberSpec — members of values whose type settles after they are read -}
module Pudu.Type.Check.MemberSpec
  ( memberProperties
  ) where

import Data.Text (Text)
import Test.QuickCheck ((===), Property, conjoin, counterexample)

import Pudu.Type.Check.Common (codes, typeOfIn)

memberProperties :: [(String, IO Property)]
memberProperties =
  [ ("a function literal's parameters take the callee's input types", testGivenInputs)
  , ("a member read early is typed once its receiver settles", testSettledMembers)
  , ("a wrong use of a member read early is reported", testRefusedMembers)
  , ("join needs text elements", testJoinedElements)
  ]

inMain :: [Text] -> [Text]
inMain body = ["module M", "fn main() -> Int {"] <> body <> ["  0", "}"]

-- | A record with a field, a reading method, and a changing method.
withBox :: [Text] -> [Text]
withBox body =
  [ "module M"
  , "type Box = { mut held: Int }"
  , "trait Holds {"
  , "  fn label(self: &Self, mark: Str) -> Str"
  , "  fn grow(self: &mut Self) -> ()"
  , "}"
  , "impl Holds for Box {"
  , "  fn label(self: &Self, mark: Str) -> Str { self.held.toText() + mark }"
  , "  fn grow(self: &mut Self) -> () { self.held = self.held + 1 }"
  , "}"
  , "fn main() -> Int {"
  ] <> body <> ["  0", "}"]

-- | The type recorded for an expression of a whole module; the helper writes the header.
typeIn :: [Text] -> Text -> IO Text
typeIn = typeOfIn . drop 1

testGivenInputs :: IO Property
testGivenInputs = do
  mapped <- typeIn (inMain ["  let sizes = [\"a\"].map(fn(w) => w.length())"])
    "[\"a\"].map(fn(w) => w.length())"
  nested <- typeIn (inMain ["  let sizes = [[\"a\"]].map(fn(row) => row.map(fn(cell) => cell.length()))"])
    "[[\"a\"]].map(fn(row) => row.map(fn(cell) => cell.length()))"
  accumulated <- codes (inMain
    ["  let total: Str = [\"a\"].reduce(fn(acc, w) => acc.trim() + w.trim(), \"\")"])
  wrong <- codes (inMain ["  let sizes: Array[Str] = [\"a\"].map(fn(w) => w.length())"])
  pure $ conjoin
    [ counterexample "the element type reaches the literal" (mapped === "Array[Int]")
    , counterexample "and a literal inside it" (nested === "Array[Array[Int]]")
    , counterexample "a later argument types the accumulator" (accumulated === [])
    , counterexample "a wrong annotation is refused" (wrong === ["E3001"])
    ]

testSettledMembers :: IO Property
testSettledMembers = do
  builtin <- typeIn (inMain ["  let size = fn(w) => w.length()", "  let found = size(\"abc\")"]) "size(\"abc\")"
  field <- typeIn (withBox ["  let read = fn(b) => b.held", "  let found = read(Box{held: 1})"]) "read(Box{held: 1})"
  method <- typeIn (withBox ["  let name = fn(b) => b.label(\"!\")", "  let found = name(Box{held: 1})"])
    "name(Box{held: 1})"
  chained <- codes (inMain ["  let size = fn(w) => w.trim().length()", "  let found: Int = size(\" a \")"])
  number <- codes (inMain ["  let size = fn(n) => n.abs()", "  let found: Int = size(3)"])
  pure $ conjoin
    [ counterexample "a built-in method" (builtin === "Int")
    , counterexample "a field" (field === "Int")
    , counterexample "a trait method" (method === "Str")
    , counterexample "a member of a queued member" (chained === [])
    , counterexample "a receiver settled by an integer literal" (number === [])
    ]

testRefusedMembers :: IO Property
testRefusedMembers = do
  result <- codes (inMain ["  let size = fn(w) => w.length()", "  let found: Str = size(\"abc\")"])
  missing <- codes (inMain ["  let size = fn(w) => w.missing()", "  let found: Int = size(\"abc\")"])
  arity <- codes (inMain ["  let size = fn(w) => w.length(3)", "  let found: Int = size(\"abc\")"])
  open <- codes ["module M", "fn size(w) { w.length() }"]
  changing <- codes (withBox ["  let grow = fn(b) => b.grow()", "  grow(Box{held: 1})"])
  pure $ conjoin
    [ counterexample "the result disagrees" (result === ["E3001"])
    , counterexample "the type has no such member" (missing === ["E3005"])
    , counterexample "the arguments disagree" (arity === ["E3003"])
    , counterexample "a receiver that never settles" (open === ["E3120"])
    , counterexample "a method that changes its receiver" (changing === ["E3083"])
    ]

testJoinedElements :: IO Property
testJoinedElements = do
  text <- typeIn (inMain ["  let joined = [\"a\"].join(\",\")"]) "[\"a\"].join(\",\")"
  rendered <- codes (inMain ["  let joined: Str = [1].map(fn(n) => n.toText()).join(\",\")"])
  empty <- codes (inMain ["  let joined: Str = [].join(\",\")"])
  numbers <- codes (inMain ["  let xs = [1, 2]", "  let joined = xs.join(\",\")"])
  generic <- codes ["module M", "fn glue[T](xs: Array[T]) -> Str { xs.join(\",\") }"]
  typedEmpty <- codes (inMain ["  let xs: Array[Int] = []", "  let joined = xs.join(\",\")"])
  dynamicText <- codes
    [ "module M", "trait Marked { fn mark(self: &Self) -> Int }"
    , "fn glue(xs: Array[dynamic Marked]) -> Str { xs.join(\",\") }" ]
  separator <- codes (inMain ["  let joined = [\"a\"].join(3)"])
  pure $ conjoin
    [ counterexample "text joins to text" (text === "Str")
    , counterexample "elements turned into text join" (rendered === [])
    , counterexample "an empty array joins" (empty === [])
    , counterexample "numbers do not" (numbers === ["E3121"])
    , counterexample "nor does a type parameter" (generic === ["E3121"])
    , counterexample "nor does an empty array of numbers" (typedEmpty === ["E3121"])
    , counterexample "a dynamic element is decided when it runs" (dynamicText === [])
    , counterexample "the separator is text" (separator === ["E3001"])
    ]
