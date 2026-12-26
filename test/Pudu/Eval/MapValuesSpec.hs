{-| @Test.Eval.MapValuesSpec — maps keyed by text, characters or integers and
    holding values of any kind, whole numbers read from text, and writes whose
    value is a block that assigns, run in a loop as the evaluator runs them. -}
module Pudu.Eval.MapValuesSpec (mapValuesProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Gen, Property, choose, conjoin, elements, forAll, ioProperty, vectorOf, withMaxSuccess)

import Pudu.Eval.VmCoverageSpec (agrees)

mapValuesProperties :: [(String, IO Property)]
mapValuesProperties =
  [ ("map values: text and character keys match the evaluator", conjoin <$> mapM agrees keyed)
  , ("map values: values of any kind match the evaluator", conjoin <$> mapM agrees holding)
  , ("map values: whole numbers read from text match the evaluator", conjoin <$> mapM agrees numbers)
  , ("map values: a written value that assigns matches the evaluator", conjoin <$> mapM agrees assigning)
  , ("map values: random programs over maps match the evaluator", pure randomPrograms)
  ]

type Program = ([Text], [Text], Text)

keyed :: [Program]
keyed =
  [ ([], [ws, "var seen: Map[Str, Int] = mapOf([])", "for w in ws { let held = match seen.get(w) { case Some(v) => v\n case None => 0 }\n seen = seen.insert(w, held + 1) }"], "(seen, seen.size())")
  , ([], ["var m: Map[Str, Int] = mapOf([(\"\", 1), (\"b\", 2)])", "var n = 0", "for i in 0..60 { m = m.insert(\"key {i % 40}\", i)\n if i % 3 == 0 { m = m.remove(\"key {i / 2}\") }\n if m.containsKey(\"key {i % 7}\") { n = n * 2 % 10007 + i } }"], "(m, n)")
  , ([], ["var m: Map[Char, Int] = mapOf([])", "let cs = ['a', 'é', 'a', '\\n']", "for i in 0..12 { m = m.insert(cs[i % 4], i) }"], "m")
  , ([], ["let long = \"" <> Text.replicate 40 "héllo " <> "\"", "var m: Map[Str, Str] = mapOf([(long, long)])", "for i in 0..9 { m = m.insert(\"{long}{i % 3}\", long) }"], "(m, m.get(long))")
  , ([], ["var m: Map[Str, Int] = mapOf([])", "for i in 0..300 { m = m.insert(\"{i * 7919 % 211}\", i) }", "for i in 0..300 { m = m.remove(\"{i * 31 % 100}\") }"], "m")
  ]
 where
  ws = "let ws = [\"a\", \"\", \"bb\", \"a\", \"héy\", \"bb\", \"a\", \"exactly8\", \"exactly9!\"]"

holding :: [Program]
holding =
  [ ([], ["var m: Map[Str, Array[Int]] = mapOf([])", "for i in 0..12 { let k = \"k{i % 3}\"\n let held = match m.get(k) { case Some(xs) => xs\n case None => [] }\n m = m.insert(k, held.push(i)) }"], "m")
  , ([], ["var m: Map[Int, Str] = mapOf([(1, \"one\")])", "var kept: Option[Str] = None", "for i in 0..5 { if i == 1 { kept = m.get(1) }\n m = m.insert(1, \"now {i}\") }"], "(m, kept)")
  , ([], ["var m: Map[Int, Array[Int]] = mapOf([])", "var xs = [0, 0]", "for i in 0..4 { xs[0] = i\n m = m.insert(i, xs)\n xs[1] = i * 10 }"], "(m, xs)")
  , (["type User = { mut name: Str, mut at: (Int, Int) }"], ["var m: Map[Str, User] = mapOf([])", "for i in 0..6 { var u = match m.get(\"u\") { case Some(held) => held\n case None => User{name: \"x\", at: (0, 0)} }\n u.name = \"{u.name}{i}\"\n u.at = (i, u.at[0])\n m = m.insert(\"u\", u) }"], "m")
  , ([], ["var m: Map[Int, Option[Int]] = mapOf([])", "var n = 0", "for i in 0..8 { m = m.insert(i % 3, if i % 2 == 0 { Some(i) } else { None })\n match m.get(i % 4) { case Some(Some(v)) => { n = n + v }\n case Some(None) => { n = n + 100 }\n case None => { n = n + 1000 } } }"], "(m, n)")
  , ([], ["var m: Map[Int, Float] = mapOf([])", "var f = 0.0", "for i in 0..8 { m = m.insert(i, 1.5)\n match m.get(i) { case Some(v) => { f = f + v }\n case None => {} } }"], "(m, f)")
  ]

numbers :: [Program]
numbers =
  [ ([], ["let ws = [" <> Text.intercalate ", " (map quoted written) <> "]", "var all: Array[Option[Int]] = []", "for w in ws { all = all.push(w.toInt()) }"], "all") ]
 where
  quoted text = "\"" <> text <> "\""
  written =
    [ "", "0", "-", "+", "-0", "+7", "007", "12a", " 1", "1 ", "--1", "1_000", "٣", "9223372036854775807", "9223372036854775808"
    , "-9223372036854775808", "-9223372036854775809", "99999999999999999999999", "18446744073709551617", "0000000000000000000000000000012" ]

assigning :: [Program]
assigning =
  [ ([], ["var a = [1, 2, 3, 4]", "var k = 0", "for i in 0..3 { k = 0\n a[k] = { k = k + 1\n i + 50 } }"], "(a, k)")
  , ([], ["var a = [1, 2, 3, 4]", "var b = [0]", "for i in 0..3 { a[i] = { b = a\n i + 50 } }"], "(a, b)")
  , ([], ["var m: Map[Int, Int] = mapOf([])", "var k = 0", "for i in 0..3 { k = i\n m = m.insert(k, { k = k + 10\n k }) }"], "(m, k)")
  , ([], ["var a = [1, 2]", "var b = [0]", "for i in 0..3 { a = a.push({ b = a\n i }) }"], "(a, b)")
  , (["type R = { mut n: Int, mut xs: Array[Int] }"], ["var r = R { n: 1, xs: [1] }", "var q = r", "for i in 0..3 { r.n = { q = r\n i + 7 } }"], "(r, q)")
  ]

{-| Statements that build maps, keep what one held, and write the map or the
    array it was given afterwards. -}
randomPrograms :: Property
randomPrograms = withMaxSuccess 60 $ forAll program (ioProperty . agrees)
 where
  program :: Gen Program
  program = do
    count <- choose (1, 7)
    body <- Text.intercalate "\n " <$> vectorOf count (elements statements)
    pure ([], start <> ["for i in 0..12 { " <> body <> " }"], "(m, g, xs, s, o, n)")
  start = ["var m: Map[Str, Int] = mapOf([(\"a\", 1)])", "var g: Map[Int, Array[Int]] = mapOf([])", "var xs = [1, 2, 3]", "var s = \"a\"", "var o: Option[Array[Int]] = None", "var n = 0"]
  statements =
    [ "m = m.insert(s, i)", "m = m.insert(\"k{i % 5}\", n)", "m = m.remove(s)", "m = m.remove(\"k{i % 3}\")", "s = \"k{n % 4}\"", "s = \"a\""
    , "g = g.insert(i % 4, xs)", "g = g.remove(i % 3)", "xs[i % 3] = i * 7", "xs = if xs.length() < 9 { xs.push(i) } else { [4, 5, 6] }", "o = g.get(i % 5)"
    , "match o { case Some(ys) => { xs = ys\n n = n + ys.length() }\n case None => { n = n + 1 } }"
    , "match m.get(s) { case Some(v) => { n = (n + v) % 1000 }\n case None => { n = n + 3 } }"
    , "if m.containsKey(\"k1\") { n = n + m.size() }", "n = n + (match \"{n}\".toInt() { case Some(v) => v % 5\n case None => 0 })"
    ]
