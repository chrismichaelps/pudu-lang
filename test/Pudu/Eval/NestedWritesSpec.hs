{-| @Test.Eval.NestedWritesSpec — a write or a push into an array or record that
    stands inside another changes that place alone, whichever other names,
    fields or elements were given the same value before. -}
module Pudu.Eval.NestedWritesSpec (nestedWritesProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Gen, Property, choose, conjoin, elements, forAll, frequency, ioProperty, vectorOf, withMaxSuccess)

import Pudu.Eval.VmCoverageSpec (agrees)

nestedWritesProperties :: [(String, IO Property)]
nestedWritesProperties =
  [ ("nested writes: an element or field deep in a value matches the evaluator", conjoin <$> mapM agrees writes)
  , ("nested writes: an array growing inside a value matches the evaluator", conjoin <$> mapM agrees growing)
  , ("nested writes: a value given away before the write keeps what it held", conjoin <$> mapM agrees shared)
  , ("nested writes: random programs over shared places match the evaluator", pure randomPrograms)
  ]

type Program = ([Text], [Text], Text)

types :: [Text]
types = ["type Spot = { mut xs: Array[Int], mut n: Int }", "type World = { mut spots: Array[Spot], mut main: Spot }"]

world :: Text
world = "var w = World { spots: [Spot { xs: [1, 2, 3], n: 0 }, Spot { xs: [4, 5, 6], n: 1 }], main: Spot { xs: [7, 8, 9], n: 2 } }"

writes :: [Program]
writes =
  [ ([], ["var g = [[0, 0, 0], [0, 0, 0]]", "for i in 0..12 { g[i % 2][i % 3] = g[(i + 1) % 2][i % 3] + i }"], "g")
  , (types, [world, "for i in 0..12 { w.spots[i % 2].xs[i % 3] = i\n w.main.xs[0] = w.main.xs[0] + w.spots[0].xs[1]\n w.spots[1].n = i\n w.main.n = w.main.n + 1 }"], "w")
  , ([], ["var g = [[[1], [2]], [[3], [4]]]", "for i in 0..8 { g[i % 2][i / 2 % 2][0] = i * 10 }"], "g")
  , ([], ["var g: Array[Array[Int]] = [[], []]", "for i in 0..4 { g[i % 2] = [i, i]\n g[i % 2][1] = 9 }"], "g")
  , ([], ["var g = [[1, 2], [3, 4]]", "for i in 0..6 { g[i % 2][i] = i }"], "g")
  , ([], ["var g = [[1, 2], [3, 4]]", "for i in 0..6 { g[i][0] = i }"], "g")
  , ([], ["var g = [[\"a\", \"b\"], [\"c\", \"d\"]]", "for i in 0..6 { g[i % 2][1] = \"{g[i % 2][0]}{i}\" }"], "g")
  ]

growing :: [Program]
growing =
  [ (types, [world, "for i in 0..40 { w.main.xs = w.main.xs.push(i)\n w.spots[i % 2].xs = w.spots[i % 2].xs.push(i * 2) }"], "w")
  , (types, ["var s = Spot { xs: [], n: 0 }", "for i in 0..40 { s.xs = s.xs.push(i)\n s.n = s.n + s.xs.length() }"], "s")
  , (types, ["var s = Spot { xs: [], n: 0 }", "var kept = [0]", "for i in 0..20 { if i == 9 { kept = s.xs }\n s.xs = s.xs.push(i)\n s.xs[0] = i }"], "(s, kept)")
  , ([], ["var g: Array[Array[Int]] = [[], [], []]", "for i in 0..30 { g[i % 3] = g[i % 3].push(i) }"], "g")
  , (types, ["var s = Spot { xs: [1, 2, 3, 4], n: 0 }", "for i in 0..6 { s.xs = s.xs.pop()\n s.n = s.n * 10 + s.xs.length() }"], "s")
  ]

shared :: [Program]
shared =
  [ ([], ["var g = [[1, 2], [3, 4]]", "var row = [0]", "for i in 0..6 { row = g[0]\n g[0][i % 2] = i + 10 }"], "(g, row)")
  , ([], ["var g = [[1, 2], [3, 4]]", "var h = g", "for i in 0..6 { if i == 2 { h = g }\n g[i % 2][0] = i }"], "(g, h)")
  , ([], ["var g = [[1, 2], [3, 4]]", "for i in 0..6 { g[i % 2] = g[(i + 1) % 2]\n g[0][0] = i }"], "g")
  , ([], ["var g = [[1, 2], [3, 4]]", "var all: Array[Array[Array[Int]]] = []", "for i in 0..4 { g[0][0] = i\n all = all.push(g)\n g[0][1] = i * 100 }"], "(g, all)")
  , (types, [world, "var old = w.main", "for i in 0..6 { w.main.xs[1] = i\n if i == 3 { old = w.main }\n w.spots[0] = w.main\n w.spots[0].xs[2] = i * 7 }"], "(w, old)")
  , (types, [world, "var o: Option[Spot] = None", "for i in 0..6 { w.main.xs[0] = i\n if i == 2 { o = Some(w.main) } }"], "(w, o)")
  , ([], ["var g = [[1, 2], [3, 4]]", "var n = 0", "for i in 0..4 { for r in g { g[1][0] = g[1][0] + 1\n n = n * 7 % 10007 + r[0] } }"], "(g, n)")
  , (types <> ["fn bump(s: Spot, k: Int) -> Spot { var d = s\n d.xs[k % 3] = d.xs[k % 3] + 1\n d }"], ["var s = Spot { xs: [0, 0, 0], n: 0 }", "var old = s", "var n = 0", "for i in 0..9 { s = bump(s, i)\n n = n + old.xs[0] * 3 + s.xs[0]\n old = s }"], "(s, old, n)")
  , (types, [world, "var n = 0", "for i in 0..4 { match w.main { case Spot { xs, n: k } => { w.main.xs[0] = xs[0] + 1\n n = n + xs[0] + k } } }"], "(w, n)")
  ]

{-| Statements that write, grow and give away places of one grid and one
    record, some in an inner loop or a branch. -}
randomPrograms :: Property
randomPrograms = withMaxSuccess 100 $ forAll program (ioProperty . agrees)
 where
  program :: Gen Program
  program = do
    count <- choose (1, 8)
    body <- Text.intercalate "\n " <$> vectorOf count statement
    pure (types, start <> ["for i in 0..7 { " <> body <> " }"], "(g, h, row, w, s, all, n)")
  start = ["var g = [[1, 2, 3], [4, 5, 6]]", "var h = g", "var row = [7, 8, 9]", world, "var s = w.main", "var all = [row]", "var n = 0"]
  statement = frequency
    [ (8, elements simple)
    , (1, (\s -> "if i % 2 == 0 { " <> s <> " }") <$> elements simple)
    , (1, (\s -> "for k in 0..2 { " <> s <> " }") <$> elements simple)
    ]
  simple =
    [ "g[i % 2][i % 3] = i", "g[0][1] = n % 100", "h[1][0] = i * 3", "g = h", "h = g", "row = g[i % 2]", "g[1] = row", "row[0] = i", "row = h[0]"
    , "w.main.xs[i % 3] = i", "w.spots[i % 2].xs[0] = i * 5", "w.spots[0] = w.main", "w.main = w.spots[1]", "w.main = s", "s = w.main", "s = w.spots[i % 2]"
    , "s.xs[2] = i", "s.n = i", "w.spots[i % 2].n = n % 50", "w.main.xs = row", "row = w.main.xs", "row = s.xs", "g[0] = s.xs"
    , "all = all.push(row)", "all[0][0] = i", "all[0] = g[1]", "s.xs = s.xs.push(i)", "g[i % 2] = g[i % 2].push(i)", "w.main.xs = w.main.xs.push(n % 9)"
    , "n = n + g[0][0] + h[1][1] + row[0] + s.xs[1] + w.main.xs[2]", "n = n + s.xs.length() + g[1].length() + all.length()"
    ]
