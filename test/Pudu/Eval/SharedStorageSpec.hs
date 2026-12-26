{-| @Test.Eval.SharedStorageSpec — two names a loop leaves on one array or
    record never see each other's writes, however the sharing came about and
    whichever turn it was made in; and a name filled late in a turn is read as
    what it holds from the next one on. -}
module Pudu.Eval.SharedStorageSpec (sharedStorageProperties) where

import Data.Text (Text)
import Test.QuickCheck (Property, conjoin)

import Pudu.Eval.VmCoverageSpec (agrees)

sharedStorageProperties :: [(String, IO Property)]
sharedStorageProperties =
  [ ("shared storage: a called body's answer may be its argument", conjoin <$> mapM agrees answered)
  , ("shared storage: sharing made late in a turn holds from the next one's start", conjoin <$> mapM agrees late)
  , ("shared storage: a kind filled late in a turn holds from the next one's start", conjoin <$> mapM agrees filled)
  ]

type Program = ([Text], [Text], Text)

answered :: [Program]
answered =
  [ (same, numbers <> turns "let b = same(a)\n a[0] = a[0] + 10\n sum = sum + b[0]", "(sum, a)")
  , (named, numbers <> turns "let b = named(a)\n a[0] = a[0] + 10\n sum = sum + b[0]", "(sum, a)")
  , (same, numbers <> turns "let b = same(same(a))\n a = a.push(i)\n a[0] = i\n sum = sum + b[0]", "(sum, a)")
  , (point, ["var p = Point{x: 1, y: 2}", "var sum = 0"] <> turns "let q = whole(p)\n p.x = p.x + 10\n sum = sum + q.x", "(sum, p)")
  , (["fn first(xs: Array[Int]) -> Int { xs[0] }"], numbers <> turns "sum = sum + first(a)\n a[0] = a[0] + 10", "(sum, a)")
  ]
 where
  same = ["fn same(xs: Array[Int]) -> Array[Int] { xs }"]
  named = ["fn named(xs: Array[Int]) -> Array[Int] { let ys = xs\n ys }"]
  point = ["type Point = { mut x: Int, mut y: Int }", "fn whole(p: Point) -> Point { p }"]

late :: [Program]
late =
  [ (same, rows <> turns "row[0] = 50 + i\n row = same(a)", "(a, row)")
  , (same, rows <> turns "for j in 0..2 { row[j] = 50 + i }\n row = same(a)", "(a, row)")
  , (same, rows <> turns "for j in 0..2 { row[j] = 50 + i\n row = same(a) }\n a[2] = i", "(a, row)")
  , ([], rows <> turns "row[0] = 50 + i\n row = a", "(a, row)")
  , (same, rows <> ["var n = 0", "while n < 3 { row[0] = 50 + n\n if n == 1 { row = same(a) }\n n = n + 1 }"], "(a, row)")
  ]
 where
  same = ["fn same(xs: Array[Int]) -> Array[Int] { xs }"]
  rows = ["var a = [1, 2, 3]", "var row = [0, 0, 0]"]

filled :: [Program]
filled =
  [ ([], ["var last: Option[Int] = None", "var before: Option[Int] = None"] <> turns "before = last\n last = Some(i)", "(last, before)")
  , ([], ["var a: Array[Int] = []", "var out: Array[Int] = []"] <> turns "out = a\n a = a.push(i)", "(a, out)")
  , ([], chain <> turns "x = y\n y = z\n z = Some(i)", "(x, y, z)")
  , ([], chain <> turns "for j in 0..2 { x = y\n y = z }\n z = Some(i)", "(x, y, z)")
  , (["type Held = { mut last: Option[Int] }"], ["var held = Held{last: None}", "var out: Option[Int] = None"] <> turns "out = held.last\n held.last = Some(i)", "(held, out)")
  ]
 where
  chain = ["var x: Option[Int] = None", "var y: Option[Int] = None", "var z: Option[Int] = None"]

numbers :: [Text]
numbers = ["var a = [1, 2, 3]", "var sum = 0"]

turns :: Text -> [Text]
turns body = ["for i in 0..3 { " <> body <> " }"]
