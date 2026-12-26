{-| @Test.Eval.LoopMemorySpec — a turn gives back the arrays and records made in
    it, and whatever outlives the turn keeps its own. -}
module Pudu.Eval.LoopMemorySpec (loopMemoryProperties) where

import Data.Text (Text)
import Test.QuickCheck (Property, conjoin)

import Pudu.Eval.VmCoverageSpec (agrees)

loopMemoryProperties :: [(String, IO Property)]
loopMemoryProperties =
  [ ("loop memory: an array made in a turn is read before the turn ends", conjoin <$> mapM agrees within)
  , ("loop memory: what a turn hands to a longer-lived name stays whole", conjoin <$> mapM agrees handed)
  , ("loop memory: a name of the turn that holds an outer value leaves it alone", conjoin <$> mapM agrees outer)
  , ("loop memory: many turns that each build a long array finish", conjoin <$> mapM agrees many)
  , ("loop memory: an array handed to a function and assigned its answer", conjoin <$> mapM agrees through)
  ]

type Program = ([Text], [Text], Text)

row, squares :: Text
row = "type Row = { mut name: Str, mut cells: Array[Int] }"
squares = "fn squares(n: Int) -> Array[Int] { var xs: Array[Int] = []\n for i in 0..n { xs = xs.push(i * i) }\n xs }"

within :: [Program]
within =
  [ ([], ["var t = 0", "for r in 0..9 { var xs: Array[Int] = []\n for i in 0..20 { xs = xs.push(i * r) }\n xs[3] = 100\n t = t + xs[3] + xs[19] }"], "t")
  , ([row], ["var t = 0", "for r in 0..9 { var w = Row { name: \"r\", cells: [r] }\n for i in 0..12 { w.cells = w.cells.push(i + r) }\n w.cells[2] = 50\n w.name = w.name + \"x{r}\"\n t = t + w.cells[2] + w.cells[12] + w.name.length() }"], "t")
  , ([], ["var t = 0", "for r in 0..6 { var g = [[r, 1], [2, 3]]\n g[1][0] = r * 2\n g[0] = g[0].push(r)\n t = t + g[1][0] + g[0][2] }"], "t")
  , ([squares], ["var t = 0", "var r = 0", "while r < 8 { r = r + 1\n if r == 5 { continue }\n var xs = squares(r)\n xs = xs.push(7)\n t = t * 3 + xs[0] + xs[xs.length() - 1] }"], "t")
  , ([], ["var t = 0", "for r in 0..5 { var words: Array[Str] = []\n for i in 0..10 { words = words.push(\"w{i * r}\") }\n t = t + words[9].length() }"], "t")
  ]

handed :: [Program]
handed =
  [ ([], ["var kept: Array[Array[Int]] = []", "for r in 0..9 { var xs: Array[Int] = []\n for i in 0..r { xs = xs.push(i * r) }\n kept = kept.push(xs) }"], "kept")
  , ([], ["var last: Array[Int] = []", "for r in 0..9 { var xs = [r, r]\n xs = xs.push(r * 2)\n if r % 4 == 0 { last = xs }\n xs[0] = 99 }"], "last")
  , ([row], ["var w = Row { name: \"\", cells: [] }", "for r in 0..7 { var xs = [r]\n xs = xs.push(r + 1)\n w.cells = xs\n w.name = \"n{r}\" }"], "(w.name, w.cells)")
  , ([], ["var grid = [[0], [0], [0]]", "for r in 0..9 { var xs = [r]\n xs = xs.push(r)\n grid[r % 3] = xs }"], "grid")
  , ([], ["var text = \"\"", "for r in 0..9 { var parts: Array[Str] = []\n parts = parts.push(\"p{r}\")\n text = text + parts[0] }"], "text")
  , ([], ["var o: Option[Array[Int]] = None", "for r in 0..9 { var xs = [r]\n xs = xs.push(r)\n if r == 6 { o = Some(xs) } }"], "o")
  , ([], ["var a = [0]", "var b = [1]", "for r in 0..9 { var xs = [r]\n xs = xs.push(r)\n a = b\n b = xs }"], "[a, b]")
  ]

outer :: [Program]
outer =
  [ ([], ["let a = [1, 2, 3, 4, 5, 6, 7, 8, 9]", "var t = 0", "for r in 0..6 { var ys = a\n ys = ys.push(r)\n ys[0] = r\n t = t + ys[0] + ys[9] + a[0] }"], "([t], a)")
  , ([], ["var a = [1, 2, 3]", "var t = 0", "for r in 0..6 { a = a.push(r)\n var ys = a\n ys[1] = 40 + r\n ys = ys.push(8)\n t = t + ys[1] + a[1] + ys.length() }"], "([t], a)")
  , ([], ["var g = [[1, 2], [3, 4]]", "var t = 0", "for r in 0..6 { var ys = g[r % 2]\n ys[0] = ys[0] + 10\n ys = ys.push(r)\n t = t + ys[0] + ys[2]\n g[1][1] = g[1][1] + 1 }"], "([[t]], g)")
  , ([row], ["let w = Row { name: \"w\", cells: [1, 2] }", "var t = 0", "for r in 0..6 { var v = w\n v.cells[0] = v.cells[0] + r\n v.cells = v.cells.push(r)\n v.name = v.name + \"!\"\n t = t + v.cells[0] + v.cells[2] + v.name.length() }"], "(t, w.name, w.cells)")
  ]

many :: [Program]
many =
  [ ([], ["var t = 0", "for r in 0..2000 { var xs: Array[Int] = []\n for i in 0..300 { xs = xs.push(i + r) }\n t = t + xs[299] }"], "t") ]

add, grow, cut, shadow, twice, count :: Text
add = "fn add(xs: Array[Int], v: Int) -> Array[Int] { xs.push(v) }"
grow = "fn grow(v: Int, xs: Array[Int]) -> Array[Int] { let n = xs.length()\n if v % 3 == 0 { xs } else if v % 3 == 1 { xs.push(n) } else { [v, n] } }"
cut = "fn cut(xs: Array[Int], v: Int) -> Array[Int] { if v > 3 { return [v] }\n xs.push(v) }"
shadow = "fn shadow(xs: Array[Int], v: Int) -> Array[Int] { let ys = xs\n if v % 2 == 0 { let xs = ys.push(v)\n xs } else { ys.push(0 - v) } }"
twice = "fn twice(xs: Array[Int], v: Int) -> Array[Int] { add(add(xs, v), v + 1) }"
count = "fn count(m: Map[Int, Int], k: Int) -> Map[Int, Int] { m.insert(k, 1) }"

through :: [Program]
through =
  [ ([add], ["var xs: Array[Int] = []", "for i in 0..40 { xs = add(xs, i) }"], "xs")
  , ([add], ["var xs = [1, 2]", "var kept = xs", "for i in 0..12 { if i == 5 { kept = xs }\n xs = add(xs, i)\n xs[0] = i }"], "[xs, kept]")
  , ([add], ["var xs = [4]", "for i in 0..12 { xs = add(xs, xs[0] + xs.length()) }"], "xs")
  , ([add], ["var g = [[1], [2]]", "for i in 0..9 { var r = g[i % 2]\n r = add(r, i)\n g[(i + 1) % 2] = r\n r = add(r, 100) }"], "g")
  , ([grow], ["var xs = [1]", "for i in 0..20 { xs = grow(i, xs) }"], "xs")
  , ([cut], ["var xs = [1]", "for i in 0..6 { xs = cut(xs, i) }"], "xs")
  , ([shadow], ["var xs = [1]", "for i in 0..9 { xs = shadow(xs, i) }"], "xs")
  , ([add, twice], ["var xs = [1]", "let first = xs", "for i in 0..9 { xs = twice(xs, i) }"], "[xs, first]")
  , ([count], ["var m: Map[Int, Int] = mapOf([])", "var old = m", "for i in 0..9 { if i == 4 { old = m }\n m = count(m, i % 6) }"], "(m, old)")
  , ([add], ["let a = [1, 2, 3]", "var t = 0", "for i in 0..9 { var xs = a\n xs = add(xs, i)\n xs = add(xs, i)\n t = t + xs.length() + xs[4] }"], "([t], a)")
  ]
