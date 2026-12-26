{-| @Test.Eval.LateKindSpec — loops over an array, an option or a map that
    begins empty and is filled and read by the loop itself answer what the
    evaluator answers, and fail where it fails. -}
module Pudu.Eval.LateKindSpec (lateKindProperties) where

import Data.Text (Text)
import Test.QuickCheck (Property, conjoin)

import Pudu.Eval.VmCoverageSpec (agrees)

lateKindProperties :: [(String, IO Property)]
lateKindProperties =
  [ ("late kinds: a table filled from its own items matches the evaluator", conjoin <$> mapM agrees tables)
  , ("late kinds: items of every kind read back match the evaluator", conjoin <$> mapM agrees kinds)
  , ("late kinds: stacks and nested loops match the evaluator", conjoin <$> mapM agrees stacks)
  , ("late kinds: a read of an array still empty fails as the evaluator does", conjoin <$> mapM agrees failing)
  ]

type Program = ([Text], [Text], Text)

tables :: [Program]
tables =
  [ ([], ["var fib: Array[Int] = []"
      , "for i in 0..40 { fib = fib.push(if i < 2 { i } else { fib[i - 1] + fib[i - 2] }) }"], "fib")
  , ([], ["var out: Array[Int] = []"
      , "for i in 0..20 { let last = if out.length() > 0 { out[out.length() - 1] } else { 7 }\n out = out.push(last * 2 % 11) }"], "out")
  , ([], ["var out: Array[Int] = []"
      , "for i in 0..20 { if i > 0 && out[i - 1] > 3 { out = out.push(0) } else { out = out.push(i) } }"], "out")
  , ([], ["var out: Array[Int] = []", "var letter = -1"
      , "for i in 0..30 { let one = if letter >= 0 && i % 3 > 0 { out[letter] + i } else { -1 }\n"
          <> " if one >= 0 { out[letter] = one } else { letter = out.length()\n out = out.push(i) } }"], "(out, letter)")
  , (["fn top(xs: &Array[Int]) -> Int { if xs.length() == 0 { return -1 }\n xs[xs.length() - 1] }"]
      , ["var out: Array[Int] = []", "for i in 0..20 { let before = top(&out)\n out = out.push(before + i) }"], "out")
  , ([], ["var a: Array[Int] = []", "var b: Array[Int] = []"
      , "for i in 0..12 { a = a.push(if i == 0 { 1 } else { b[i - 1] + 1 })\n b = b.push(a[i] * 2) }"], "(a, b)")
  ]

kinds :: [Program]
kinds =
  [ filled "Str" "\"s{i}\"" "\"{out[i - 1]}.\""
  , filled "Float" "0.5" "out[i - 1] * 2.0"
  , filled "Bool" "true" "!out[i - 1]"
  , filled "Array[Int]" "[i]" "out[i - 1].push(i)"
  , filled "(Int, Str)" "(i, \"a\")" "(out[i - 1].first + 1, out[i - 1].second)"
  , filled "Option[Int]" "Some(i)" "if i % 2 == 0 { None } else { out[i - 1] }"
  , ([], ["var best: Option[Int] = None"
      , "for i in 0..9 { let x = i * 5 % 7\n if let Some(b) = best { if x > b { best = Some(x) } } else { best = Some(x) } }"], "best")
  , ([], ["var seen: Map[Int, Int] = mapOf([])"
      , "for i in 0..20 { let k = i % 6\n if let Some(n) = seen.get(k) { seen = seen.insert(k, n + 1) } else { seen = seen.insert(k, 1) } }"], "seen")
  ]
 where
  filled kind first next =
    ([], ["var out: Array[" <> kind <> "] = []"
      , "for i in 0..6 { out = out.push(if i == 0 { " <> first <> " } else { " <> next <> " }) }"], "out")

stacks :: [Program]
stacks =
  [ ([], ["let heights = [2, 1, 5, 6, 2, 3]", "var stack: Array[Int] = []", "var steps = 0"
      , "for h in heights { while stack.length() > 0 && stack[stack.length() - 1] > h { stack = stack.pop()\n steps = steps + 1 }\n stack = stack.push(h) }"]
    , "(stack, steps)")
  , ([], ["var rows: Array[Array[Int]] = []"
      , "for n in 0..8 { var row: Array[Int] = []\n for k in 0..=n { row = row.push(if k == 0 || k == n { 1 } else { rows[n - 1][k - 1] + rows[n - 1][k] }) }\n rows = rows.push(row) }"]
    , "rows")
  , ([], ["var out: Array[Int] = []", "var turns = 0"
      , "while turns < 5 { for i in 0..out.length() { out[i] = out[i] + 1 }\n out = out.push(turns)\n turns = turns + 1 }"], "out")
  , ([], ["var xs: Array[Int] = []"
      , "for i in 0..10 { let kind = match i % 3 { case 0 => -1\n case 1 => xs[0]\n case _ => xs[xs.length() - 1] }\n xs = xs.push(kind + i) }"], "xs")
  ]

failing :: [Program]
failing =
  [ ([], ["var out: Array[Int] = []", "for i in 0..5 { out = out.push(out[i] + 1) }"], "out")
  , ([], ["var out: Array[Int] = []", "var n = 0", "for i in 0..5 { n = n + 1\n if i == 3 { n = n + out[0] } }"], "n")
  , ([], ["var out: Array[Int] = []", "var n = 0", "for i in 0..5 { n = n + 1\n if i == 9 { n = n + out[0] } }"], "n")
  , ([], ["var out: Array[Int] = []", "for i in 0..5 { if out[i] > 3 { out = out.push(1) } }"], "out")
  ]
