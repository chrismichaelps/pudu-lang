{-| @Test.Eval.NestedValuesSpec — arrays, records and tuples that hold one
    another run in a loop as the evaluator runs them, whichever of them two
    names share. -}
module Pudu.Eval.NestedValuesSpec (nestedValuesProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Gen, Property, choose, conjoin, elements, forAll, frequency, ioProperty, vectorOf, withMaxSuccess)

import Pudu.Eval.VmCoverageSpec (agrees)

nestedValuesProperties :: [(String, IO Property)]
nestedValuesProperties =
  [ ("nested values: reads match the evaluator", conjoin <$> mapM agrees reads')
  , ("nested values: values built in a loop match the evaluator", conjoin <$> mapM agrees building)
  , ("nested values: long values carried through a loop come back whole", conjoin <$> mapM agrees carried)
  , ("nested values: random programs over shared values match the evaluator", pure randomPrograms)
  ]

type Program = ([Text], [Text], Text)

user :: [Text]
user = ["type User = { mut name: Str, mut scores: Array[Int], mut at: (Int, Int) }"]

ann :: Text
ann = "User{name: \"ann\", scores: [1, 2], at: (3, 4)}"

reads' :: [Program]
reads' =
  [ ([], ["let grid = [[1, 2], [3, 4], [5, 6]]", "var n = 0", "for i in 0..3 { for j in 0..2 { n = n * 3 + grid[i][j] } }"], "n")
  , (user, users, "(n, last)")
  , (user, ["let u = " <> ann, "var n = 0", "for i in 0..2 { for s in u.scores { n = n + s * u.at[1] }\n n = n + u.name.length() }"], "n")
  , ([], ["let pairs = [(\"a\", [1]), (\"bb\", []), (\"ccc\", [4, 5])]", "var n = 0", "for p in pairs { n = n + p[0].length() * 10 + p[1].length() }"], "n")
  , ([], ["let grid = [[1, 2], [3, 4]]", "var n = 0", "for i in 0..3 { n = n + grid[i][0] }"], "n")
  ]
 where
  users =
    [ "let us = [" <> ann <> ", User{name: \"bob\", scores: [], at: (5, 6)}]", "var n = 0", "var last = \"\""
    , "for u in us { n = n + u.scores.length() + u.at[0]\n last = u.name }"
    ]

building :: [Program]
building =
  [ ([], ["var grid: Array[Array[Int]] = []", "for i in 0..4 { var row: Array[Int] = []\n for j in 0..i { row = row.push(i * j) }\n grid = grid.push(row) }"], "grid")
  , (user, ["var us: Array[User] = []", "for i in 0..4 { us = us.push(User{name: \"u{i}\", scores: [i, i + 1], at: (i, 0)}) }"], "us")
  , (user, ["var u = " <> ann, "for i in 0..4 { u.scores = [i]\n u.at = (i, u.at[0])\n u.name = \"{u.name}{i}\" }"], "u")
  , ([], ["var row = [0, 0]", "var kept: Array[Array[Int]] = []", "for i in 0..3 { row[0] = i\n kept = kept.push(row) }"], "(row, kept)")
  , ([], ["var best = [0]", "for i in 0..4 { best = if i % 2 == 0 { [i, i] } else { best } }"], "best")
  , (user <> ["fn older(u: User) -> User { User{name: u.name, scores: u.scores, at: (u.at[0] + 1, u.at[1])} }"], ["var u = " <> ann, "for i in 0..3 { u = older(u) }"], "u")
  , ([], ["var parts: Array[Array[Str]] = []", "for i in 0..3 { parts = parts.push([\"a{i}\", \"\"]) }"], "parts")
  ]

carried :: [Program]
carried =
  [ (state, ["var s = " <> held, "for i in 0..3 { s.pos = s.pos + s.items[i] + s.text.length() }"], "s")
  , (state, ["var s = " <> held, "var out: Array[Int] = []", "for i in 0..3 { out = s.items\n s.pos = out.length() }"], "(s, out)")
  , (state, ["var s = " <> held, "var out = s.items", "for i in 0..3 { out[i] = 7 }"], "(s, out)")
  , (state, ["var s = " <> held, "for i in 0..3 { s.items = [i]\n s.pos = s.pos + 1 }"], "s")
  , (state, ["let s = " <> held, "var all: Array[State] = []", "for i in 0..40 { all = all.push(s) }", "var n = 0", "for a in all { n = n + a.items[n % 40] }"], "(n, all)")
  ]
 where
  state = ["type State = { mut text: Str, mut items: Array[Int], mut pos: Int }"]
  held = "State{text: \"" <> Text.replicate 60 "héllo " <> "\", items: [" <> Text.intercalate ", " (map (Text.pack . show) [1 .. 60 :: Int]) <> "], pos: 0}"

{-| Statements over a few names that keep passing arrays and records to one
    another, some in an inner loop, a branch or a called body. -}
randomPrograms :: Property
randomPrograms = withMaxSuccess 60 $ forAll program (ioProperty . agrees)
 where
  program :: Gen Program
  program = do
    count <- choose (1, 7)
    body <- Text.intercalate "\n " <$> vectorOf count statement
    pure (declared, start <> ["for i in 0..5 { " <> body <> " }"], "(a, b, grid, u, v, us, n)")
  declared = user <> ["fn same(xs: Array[Int]) -> Array[Int] { xs }", "fn renamed(u: User) -> User { User{name: \"new\", scores: u.scores, at: u.at} }"]
  start =
    [ "var a = [1, 2, 3]", "var b = [4, 5, 6]", "var grid = [[1, 2, 3], [4, 5, 6], [7, 8, 9]]", "var n = 0"
    , "var u = " <> ann, "var v = User{name: \"bob\", scores: [7, 8], at: (0, 1)}", "var us = [u, v, u]" ]
  statement = frequency
    [ (8, elements simple)
    , (1, (\s -> "if i % 2 == 0 { " <> s <> " }") <$> elements simple)
    , (1, (\s -> "for k in 0..2 { " <> s <> " }") <$> elements simple)
    ]
  simple =
    [ "a[i % 3] = n", "b[0] = i", "a = b", "b = a", "a = grid[i % 3]", "grid[i % 3] = a", "grid[0] = b", "b = same(a)"
    , "grid = grid.push(a)", "a = a.push(i)", "if n >= 0 { let c = a\n b = c }", "u.scores = a", "a = u.scores", "b = v.scores.push(i)", "v = u", "u = v"
    , "us[i % 3] = u", "u = us[(i + 1) % 3]", "u.name = \"{u.name}{i}\"", "v.at = (n, i)", "v = renamed(u)", "u.at = v.at"
    , "n = n + a[0] + grid[i % 3][1] + us[0].at[0]", "n = n + u.scores.length() + u.name.length()", "a = [n, i, 2]", "b = [0, 0, 0]"
    , "a = if n % 2 == 0 { b } else { u.scores }"
    ]
