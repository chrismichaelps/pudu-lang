{-| @Test.Eval.SharedArraySpec — an array written in a loop while another name
    may hold it changes for no other name, wherever in the turn it is shared. -}
module Pudu.Eval.SharedArraySpec (sharedArrayProperties) where

import Data.Text (Text)
import Test.QuickCheck (Property, conjoin)

import Pudu.Eval.VmCoverageSpec (agrees)

sharedArrayProperties :: [(String, IO Property)]
sharedArrayProperties =
  [ ("shared arrays: one shared before the loop is copied once and kept apart", conjoin <$> mapM agrees before)
  , ("shared arrays: one shared again in a turn is copied again", conjoin <$> mapM agrees again)
  , ("shared arrays: one made by a call belongs to the turn that made it", conjoin <$> mapM agrees made)
  , ("shared arrays: records and arrays of arrays keep their parts apart", conjoin <$> mapM agrees parts)
  ]

type Program = ([Text], [Text], Text)

zeros, setAt :: Text
zeros = "fn zeros(n: Int) -> Array[Int] { var xs: Array[Int] = []\n for _ in 0..n { xs = xs.push(0) }\n xs }"
setAt = "fn marked(xs: Array[Int], at: Int) -> Array[Int] { var ys = xs\n var i = at\n while i < ys.length() { ys[i] = ys[i] + 10\n if ys[i] > 40 { return ys }\n i = i + 1 }\n ys }"

before :: [Program]
before =
  [ ([], ["let a = [1, 2, 3, 4]", "var out: Array[Int] = []", "for t in 0..3 { var b = a\n for i in 0..4 { b[i] = b[i] * 2 + t }\n out = out.push(b[3] + a[3]) }"], "[out, a]")
  , ([], ["var a = [1, 2, 3, 4]", "var b = a", "for i in 0..4 { b[i] = b[i] + 5\n a[3 - i] = a[3 - i] * 2 }"], "[a, b]")
  , ([], ["var a = [1, 2, 3, 4]", "var b = a", "for i in 0..8 { if i % 3 == 1 { b[i % 4] = 9 } else { a[i % 4] = i } }"], "[a, b]")
  , ([], ["var a = [3, 1, 2]", "var b = a", "var n = 0", "while n < 3 { b[n] = a[n] + b[0]\n n = n + 1 }", "b[0] = 77"], "[a, b]")
  ]

again :: [Program]
again =
  [ ([], ["var a = [0, 0, 0]", "var kept: Array[Array[Int]] = []", "for i in 0..6 { a[i % 3] = a[i % 3] + i\n kept = kept.push(a)\n a[0] = a[0] + 1 }"], "[kept, [a]]")
  , ([], ["var a = [0, 0, 0]", "var b = a", "for i in 0..7 { a[i % 3] = i\n if i % 2 == 0 { b = a }\n a[1] = a[1] + 100\n b[2] = b[2] - 1 }"], "[a, b]")
  , ([], ["var a = [1, 2]", "var b = [3, 4]", "for i in 0..5 { let t = a\n a = b\n b = t\n a[0] = a[0] + 1\n b[1] = b[1] * 2 }"], "[a, b]")
  , ([], ["var a = [0, 0]", "var last = a", "for i in 0..3 { last = a\n for j in 0..4 { a[j % 2] = a[j % 2] + j\n if j == 2 { last = a } } }"], "[a, last]")
  , ([], ["var a = [0, 0]", "var last = a", "for i in 0..9 { a[0] = i\n if i == 4 { last = a\n continue }\n a[1] = a[1] + i\n if i == 7 { break } }", "a[0] = 500"], "[a, last]")
  , ([], ["var a = [0, 0]", "var held = (a, 0)", "for i in 0..5 { a[i % 2] = i\n held = (a, i)\n a[0] = 90 }"], "(held, a)")
  , ([], ["var a = [0, 0]", "var o: Option[Array[Int]] = None", "for i in 0..5 { a[i % 2] = i\n if i == 2 { o = Some(a) }\n a[1] = 70 + i }"], "(o, a)")
  ]

made :: [Program]
made =
  [ ([zeros], ["var rank = zeros(4)", "for t in 0..5 { var next = zeros(4)\n for i in 0..4 { next[i] = 1 }\n for i in 0..4 { next[(i * 3 + 1) % 4] = next[(i * 3 + 1) % 4] + rank[i] }\n rank = next }"], "rank")
  , ([zeros], ["var kept: Array[Array[Int]] = []", "for t in 0..4 { var xs = zeros(3)\n for i in 0..3 { xs[i] = xs[i] + i * t }\n kept = kept.push(xs)\n for i in 0..3 { xs[i] = 0 - 1 } }"], "kept")
  , ([setAt], ["var a = [1, 2, 3, 4, 5]", "var out: Array[Array[Int]] = []", "for i in 0..6 { let b = marked(a, i)\n out = out.push(b)\n a = marked(b, 0) }"], "[out, [a]]")
  , (["fn same(xs: Array[Int]) -> Array[Int] { xs }"], ["var a = [1, 2]", "var b = [0, 0]", "for i in 0..4 { a[0] = a[0] + 1\n b = same(a)\n a[1] = a[1] + 5\n b[0] = 0 }"], "[a, b]")
  , (["fn pick(xs: Array[Int], ys: Array[Int], first: Bool) -> Array[Int] { if first { return xs }\n ys }"], ["var a = [1, 2]", "var b = [3, 4]", "for i in 0..6 { var c = pick(a, b, i % 2 == 0)\n c[0] = c[0] + 10\n a[1] = c[0]\n b = c\n b[1] = i }"], "[a, b]")
  ]

parts :: [Program]
parts =
  [ (["type P = { mut n: Int, mut xs: Array[Int] }"], ["var p = P { n: 0, xs: [1, 2] }", "var q = p", "for i in 0..5 { p.n = p.n + i\n if i == 2 { q = p }\n q.n = q.n + 100\n p.xs[i % 2] = i }"], "(p.n, p.xs, q.n, q.xs)")
  , ([], ["var m = [[1, 2], [3, 4]]", "var w = m", "for i in 0..6 { m[i % 2][0] = i\n if i == 3 { w = m }\n w[1][1] = w[1][1] + 1 }"], "[m, w]")
  , ([], ["var m = [[1, 2], [3, 4]]", "var row = m[0]", "for i in 0..6 { row[i % 2] = i * 7\n if i == 2 { row = m[1] }\n m[1][0] = m[1][0] + 1 }"], "[m, [row]]")
  ]
