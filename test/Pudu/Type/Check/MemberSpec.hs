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
  , ("a read of an open value is typed by a later declaration", testLaterDeclarations)
  , ("elements of an open value are typed once it settles", testOpenElements)
  , ("a literal's hint decides nothing its call would decide otherwise", testHintsAreHints)
  , ("a queued read is judged where it was written", testReadInPlace)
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
  unused <- codes (inMain ["  let size = fn(w) => w.length()"])
  changing <- codes (withBox ["  let grow = fn(b) => b.grow()", "  grow(Box{held: 1})"])
  uncalled <- codes (withBox ["  let grow = fn(b) => b.grow", "  let held = grow(Box{held: 1})"])
  pure $ conjoin
    [ counterexample "the result disagrees" (result === ["E3001"])
    , counterexample "the type has no such member" (missing === ["E3005"])
    , counterexample "the arguments disagree" (arity === ["E3003"])
    , counterexample "a receiver that never settles" (open === ["W3008"])
    , counterexample "a function literal nothing calls" (unused === ["W3008"])
    , counterexample "a method that changes its receiver" (changing === ["E3078"])
    , counterexample "one read without a call" (uncalled === ["E3122"])
    ]

testJoinedElements :: IO Property
testJoinedElements = do
  text <- typeIn (inMain ["  let joined = [\"a\"].join(\",\")"]) "[\"a\"].join(\",\")"
  rendered <- codes (inMain ["  let joined: Str = [1].map(fn(n) => n.toText()).join(\",\")"])
  empty <- codes (inMain ["  let joined: Str = [].join(\",\")"])
  numbers <- codes (inMain ["  let xs = [1, 2]", "  let joined = xs.join(\",\")"])
  borrowed <- codes (inMain ["  let glue = fn(xs) => xs.join(\",\")", "  let word = \"a\"", "  let joined: Str = glue([&word])"])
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
    , counterexample "borrowed text joins" (borrowed === [])
    , counterexample "numbers do not" (numbers === ["E3121"])
    , counterexample "nor does a type parameter" (generic === ["E3121"])
    , counterexample "nor does an empty array of numbers" (typedEmpty === ["E3121"])
    , counterexample "a dynamic element is decided when it runs" (dynamicText === [])
    , counterexample "the separator is text" (separator === ["E3001"])
    ]

testLaterDeclarations :: IO Property
testLaterDeclarations = do
  result <- codes ["module M", "fn main() -> Int { names().length() }", "fn names() { [\"a\"] }"]
  constant <- codes ["module M", "fn main() -> Int { NAMES.length() }", "const NAMES = [\"a\"]"]
  parameter <- codes ["module M", "fn size(w) -> Int { w.length() }", "fn main() -> Int { size(\"abc\") }"]
  wrong <- codes ["module M", "fn main() -> Int { NAMES.missing() }", "const NAMES = [\"a\"]"]
  after <- codes (inMain ["  let first: Option[Int] = 1", "  let size = fn(w) => w.length()"])
  pure $ conjoin
    [ counterexample "an unwritten result" (result === [])
    , counterexample "a constant" (constant === [])
    , counterexample "an unwritten parameter" (parameter === [])
    , counterexample "a wrong member is still reported" (wrong === ["E3005"])
    , counterexample "an open receiver after another error is not" (after === ["E3001"])
    ]

testOpenElements :: IO Property
testOpenElements = do
  element <- codes (inMain ["  let read = fn(xs) => xs[0].length()", "  let found: Int = read([\"abc\"])"])
  slice <- codes (inMain ["  let read = fn(xs) => xs[0..1].length()", "  let found: Int = read([\"abc\"])"])
  position <- codes (inMain ["  let read = fn(pair) => pair[1].length()", "  let found: Int = read((1, \"abc\"))"])
  loop <- codes (inMain
    [ "  let read = fn(xs) => {", "    var total = 0", "    for x in xs { total = total + x.length() }"
    , "    total", "  }", "  let found: Int = read([\"abc\"])" ])
  wrong <- codes (inMain ["  let read = fn(xs) => xs[0]", "  let found: Str = read([1])"])
  pure $ conjoin
    [ counterexample "an element" (element === [])
    , counterexample "a slice" (slice === [])
    , counterexample "a tuple position" (position === [])
    , counterexample "what a loop binds" (loop === [])
    , counterexample "a wrong element type is refused" (wrong === ["E3001"])
    ]

testHintsAreHints :: IO Property
testHintsAreHints = do
  exclusive <- codes
    [ "module M", "fn change[T](x: T, g: fn(Int) -> Int) -> Int { g(1) }"
    , "fn main() -> Int {", "  var n = 1", "  change(&mut n, fn(i) => i + 1)", "}" ]
  widened <- codes
    [ "module M"
    , "trait Named { fn name(self: &Self) -> Str }"
    , "type A = { n: Int }"
    , "type B = { n: Int }"
    , "impl Named for A { fn name(self: &Self) -> Str { \"a\" } }"
    , "impl Named for B { fn name(self: &Self) -> Str { \"b\" } }"
    , "fn asNamed(n: Int) -> dynamic Named { A{n: n} }"
    , "fn pick[T](f: fn(Int) -> T, fallback: T, use: Bool) -> T { if use { f(1) } else { fallback } }"
    , "fn main() -> Int {"
    , "  let p = pick(fn(i) => asNamed(i), B{n: 2}, false)"
    , "  print(p.name())"
    , "  0"
    , "}" ]
  pure $ conjoin
    [ counterexample "an exclusive reference still needs a &mut parameter" (exclusive === ["E3084"])
    , counterexample "a result still widens" (widened === [])
    ]

testReadInPlace :: IO Property
testReadInPlace = do
  let raw = ["module M", "type R = { poke: unsafe(raw) fn(Int) -> Int }", "unsafe(raw) fn next(n: Int) -> Int { n + 1 }"
        , "fn main() -> Int {"]
  inside <- codes (raw <> ["  let read = fn(x) => unsafe(raw) { x.poke(1) }", "  read(R{poke: next})", "}"])
  outside <- codes (raw <> ["  let read = fn(x) => x.poke(1)", "  read(R{poke: next})", "}"])
  local <- codes (withBox
    ["  let grown = fn(b) => {", "    var own = b", "    own.grow()", "    own.held", "  }"
    , "  let found: Int = grown(Box{held: 1})"])
  captured <- codes (withBox
    ["  var own = Box{held: 1}", "  let grow = fn(by) => own.grow()", "  grow(1)"])
  wide <- codes
    [ "module M", "type W = { n: Int64 }", "fn main() -> Int {"
    , "  let next = fn(w) => { let ok = if w.n == 1 { w.n + 2 } else { 5 }", "    ok }"
    , "  let shown = next(W{n: 1}).toText()", "  shown.length()", "}" ]
  pure $ conjoin
    [ counterexample "inside its unsafe region" (inside === [])
    , counterexample "outside one" (outside === ["E3023"])
    , counterexample "a local declared with var may change" (local === [])
    , counterexample "a captured one may not" (captured === ["E3076"])
    , counterexample "literals beside it take its type" (wide === [])
    ]
