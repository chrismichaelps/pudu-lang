{-| @Test.Eval.VariantValuesSpec — variants holding several parts, parts of any
    kind, `Result`, the `?` operator, and every pattern a loop may test them
    with run as the evaluator runs them. -}
module Pudu.Eval.VariantValuesSpec (variantValuesProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Gen, Property, choose, conjoin, elements, forAll, ioProperty, vectorOf, withMaxSuccess)

import Pudu.Eval.VmCoverageSpec (agrees)

variantValuesProperties :: [(String, IO Property)]
variantValuesProperties =
  [ ("variant values: several parts match the evaluator", conjoin <$> mapM agrees parts)
  , ("variant values: Result and ? match the evaluator", conjoin <$> mapM agrees results)
  , ("variant values: characters, text and ranges in patterns match the evaluator", conjoin <$> mapM agrees patterns)
  , ("variant values: values that hold their own type match the evaluator", conjoin <$> mapM agrees recursive)
  , ("variant values: random programs over variants match the evaluator", pure randomPrograms)
  ]

type Program = ([Text], [Text], Text)

token :: [Text]
token = ["type Tok = Num(Int) | Word(Str) | Pair(Int, Float) | Row(Array[Int], Str) | End"]

toks :: Text
toks = "let toks = [Num(4), Word(\"héy\"), Pair(2, 1.5), Row([1, 2], \"r\"), End]"

parts :: [Program]
parts =
  [ (token, [toks, "var n = 0", "for i in 0..10 { n = n * 3 + (match toks[i % 5] { case Num(k) => k\n case Word(w) => w.length()\n case Pair(k, f) => if f > 1.0 { k } else { 0 }\n case Row(xs, s) => xs[1] + s.length()\n case End => 9 }) }"], "n")
  , (token, ["var out: Array[Tok] = []", "for i in 0..8 { let t = if i % 4 == 0 { Num(i) } else if i % 4 == 1 { Word(\"w{i}\") } else if i % 4 == 2 { Pair(i, 0.5) } else { Row([i], \"\") }\n out = out.push(t) }"], "out")
  , (token, ["var last = End", "var n = 0", "for i in 0..9 { match last { case Row(xs, _) => { n = n + xs.length() }\n case Pair(2, _) => { n = n + 50 }\n case Pair(k, _) => { n = n + k }\n case _ => { n = n + 100 } }\n if i > 5 { last = Row([i, i], \"x\") } else if i > 1 { last = Pair(i, 2.0) } }"], "(n, last)")
  , (token, [toks, "var kept = End", "for i in 0..5 { if i == 3 { kept = toks[i] } }"], "(kept, toks)")
  , (token, ["var xs = [1, 2, 3]", "var held = End", "for i in 0..3 { if i == 0 { held = Row(xs, \"k\") }\n xs[i] = 9 }"], "(xs, held)")
  , ([], ["var best: Option[Array[Int]] = None", "for i in 0..4 { best = match best { case Some(xs) => Some(xs.push(i))\n case None => Some([i]) } }"], "best")
  , ([], ["let ps = [(1, \"a\"), (2, \"b\")]", "var n = 0", "for i in 0..9 { match (i % 3, ps[i % 2]) { case (0, (k, \"a\")) => { n = n + k }\n case (_, (k, _)) => { n = n + k * 10 } } }"], "n")
  , (["fn split(n: Int) -> (Int, Str) { (n % 3, \"s{n}\") }"], ["var n = 0", "var s = \"\"", "for i in 0..7 { let (d, t) = split(i)\n n = n * 2 + d\n if d == 1 { s = s + t } }"], "(n, s)")
  ]

results :: [Program]
results =
  [ (chained, ["var good = 0", "var bad = \"\"", "for i in 0..40 { match chain(i) { case Ok(v) => { good = good + v }\n case Err(why) => { bad = bad + why } } }"], "(good, bad)")
  , (chained, ["var all: Array[Result[Int, Str]] = []", "for i in 0..12 { all = all.push(chain(i)) }"], "all")
  , (optional, ["let xs = [3, 1, 9, 0]", "var n = 0", "for i in 0..12 { match first(xs, i % 6) { case Some(v) => { n = n + v }\n case None => { n = n - 1 } } }"], "n")
  , ([], ["var r: Result[Array[Int], Str] = Err(\"none\")", "for i in 0..5 { r = match r { case Ok(ys) => Ok(ys.push(i))\n case Err(_) => Ok([i]) } }"], "r")
  ]
 where
  chained =
    [ "fn half(n: Int) -> Result[Int, Str] { if n % 7 == 0 { return Err(\"bad {n}\") }\n Ok(n / 2) }"
    , "fn chain(n: Int) -> Result[Int, Str] { let a = half(n)?\n let b = half(a + 1)?\n Ok(a + b) }" ]
  optional =
    [ "fn look(xs: Array[Int], at: Int) -> Option[Int] { if at < xs.length() { Some(xs[at]) } else { None } }"
    , "fn first(xs: Array[Int], at: Int) -> Option[Int] { let a = look(xs, at)?\n let b = look(xs, a)?\n Some(a + b) }" ]

patterns :: [Program]
patterns =
  [ (["fn score(w: Str) -> Int { match w { case \"if\" => 1\n case \"else\" => 2\n case \"while\" | \"loop\" => 3\n case _ => 0 } }"], ["let ws = [\"if\", \"x\", \"loop\", \"else\", \"while\", \"\"]", "var n = 0", "for i in 0..12 { n = n * 3 + score(ws[i % 6]) }"], "n")
  , (["fn kind(c: Char) -> Int { match c { case 'a'..='z' => 1\n case '0'..='9' => 2\n case ' ' => 3\n case 'é' => 4\n case _ => 0 } }"], ["let cs = ['a', 'z', '5', ' ', 'é', 'Z', '\\n']", "var n = 0", "var top = 'a'", "for i in 0..14 { let c = cs[i % 7]\n n = n * 5 + kind(c)\n if c > top { top = c } }"], "(n, top)")
  , ([], ["var n = 0", "for i in 0..40 { n = n * 2 % 1000003 + (match i { case 0 => 5\n case 1..5 => 1\n case 5..=9 => 2\n case _ => 3 }) }"], "n")
  , ([], ["var cs: Array[Char] = []", "for i in 0..6 { cs = cs.push(if i % 2 == 0 { 'x' } else { 'é' }) }"], "cs")
  ]

recursive :: [Program]
recursive =
  [ (tree, ["var t = Leaf", "for i in 0..20 { t = insert(t, i * 7 % 11) }"], "t")
  , (cell, ["var c = Cell { next: None, v: 0 }", "for i in 1..6 { c = Cell { next: Some(c), v: i } }"], "c")
  , (cell, ["var c = Cell { next: None, v: 0 }", "for i in 1..6 { c.next = Some(Cell { next: c.next, v: i }) }"], "c")
  ]
 where
  cell = ["type Cell = { mut next: Option[Cell], v: Int }"]
  tree =
    [ "type Tree = Leaf | Node(Tree, Int, Tree)"
    , "fn insert(t: Tree, x: Int) -> Tree { match t { case Leaf => Node(Leaf, x, Leaf)\n case Node(l, v, r) => if x < v { Node(insert(l, x), v, r) } else { Node(l, v, insert(r, x)) } } }" ]

{-| Statements over a few names that build, pass on and take apart variants, so
    a part is read after the array it came from was written. -}
randomPrograms :: Property
randomPrograms = withMaxSuccess 60 $ forAll program (ioProperty . agrees)
 where
  program :: Gen Program
  program = do
    count <- choose (1, 7)
    body <- Text.intercalate "\n " <$> vectorOf count (elements statements)
    pure (token <> checked, start <> ["for i in 0..6 { " <> body <> " }"], "(xs, s, t, o, r, all, n)")
  checked = ["fn checked(n: Int) -> Result[Int, Str] { if n % 3 == 0 { return Err(\"e{n}\") }\n Ok(n) }", "fn twice(n: Int) -> Result[Int, Str] { let a = checked(n)?\n Ok(a * 2) }"]
  start =
    [ "var xs = [1, 2, 3]", "var s = \"s\"", "var t = End", "var o: Option[Tok] = None", "var r: Result[Int, Str] = Ok(1)", "var all = [Num(1), Word(\"w\")]", "var n = 0" ]
  statements =
    [ "t = Row(xs, s)", "t = Pair(n % 100, 1.5)", "t = Word(s)", "t = Num(i)", "o = Some(t)", "o = None", "all = all.push(t)", "all[i % 2] = t", "t = all[i % 2]"
    , "xs[i % 3] = i + 10", "s = if s.length() < 20 { \"{s}{i}\" } else { \"s\" }", "r = twice(n + i)", "r = Err(s)"
    , "match t { case Row(ys, name) => { xs = ys\n s = name }\n case Pair(k, _) => { n = n + k }\n case _ => { n = n + 1 } }"
    , "match o { case Some(Num(k)) => { n = n + k }\n case Some(u) => { t = u }\n case None => { n = n + 2 } }"
    , "match r { case Ok(v) => { n = n + v % 7 }\n case Err(why) => { n = n + why.length() } }"
    ]
