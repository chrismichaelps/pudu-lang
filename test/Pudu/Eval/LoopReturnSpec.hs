{-| @Test.Eval.LoopReturnSpec — a `return` or a `?` inside a loop leaves the
    function with its value, after every write the loop had made. -}
module Pudu.Eval.LoopReturnSpec (loopReturnProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Property, conjoin)

import Pudu.Eval.VmCoverageSpec (agrees)

loopReturnProperties :: [(String, IO Property)]
loopReturnProperties =
  [ ("loop return: every kind of loop answers what the evaluator answers", conjoin <$> mapM agrees (map searching loops))
  , ("loop return: values of every kind match the evaluator", conjoin <$> mapM agrees answers)
  , ("loop return: names written before leaving keep what was written", conjoin <$> mapM agrees written)
  , ("loop return: a try in a loop matches the evaluator", conjoin <$> mapM agrees tries)
  , ("loop return: nested loops and called bodies match the evaluator", conjoin <$> mapM agrees nested)
  , ("loop return: a loop that builds and returns many times matches the evaluator", agrees long)
  ]

type Program = ([Text], [Text], Text)

-- | Calls `f` for arguments that return at once, midway, at the end, and never.
asked :: [Text] -> Program
asked declarations = (declarations, [], "(f(0), f(1), f(5), f(9), f(10), f(-1))")

-- | An array's item, when it has one there.
at :: Text
at = "fn at(xs: &Array[Int], i: Int) -> Option[Int] { if i >= 0 && i < xs.length() { Some(xs[i]) } else { None } }"

searching :: Text -> Program
searching loop = asked [at, "fn f(wanted: Int) -> Int { let xs = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]\n var i = 0\n " <> loop <> "\n -7 }"]

loops :: [Text]
loops =
  [ "for k in 0..10 { if xs[k] == wanted { return k * 100 } }"
  , "for k in 0..=9 { if xs[k] == wanted { return k * 100 } }"
  , "for x in xs { if x == wanted { return x * 100 } }"
  , "while i < 10 { if xs[i] == wanted { return i * 100 }\n i = i + 1 }"
  , "loop { if i == 10 { break }\n if xs[i] == wanted { return i * 100 }\n i = i + 1 }"
  , "while let Some(x) = at(&xs, i) { if x == wanted { return x * 100 }\n i = i + 1 }"
  , "for k in 0..10 { if k % 2 == 0 { continue }\n if k == wanted { return k }\n if k == 7 { break } }"
  , "for k in 0..10 { return k + wanted }"
  , "for k in 0..0 { return k + wanted }"
  ]

answers :: [Program]
answers =
  [ returning "Str" "\"at {k}\"" "\"none\""
  , returning "Bool" "k > 3" "false"
  , returning "Float" "k.toFloat() / 2.0" "0.5"
  , returning "Option[Int]" "Some(k)" "None"
  , returning "Option[Int]" "None" "Some(3)"
  , returning "Result[Int, Str]" "Err(\"no {k}\")" "Ok(1)"
  , returning "(Int, Str)" "(k, \"b\")" "(0, \"\")"
  , returning "Array[Int]" "[k, k]" "[]"
  , returning "Array[Int]" "[]" "[1]"
  , returning "UInt8" "250u8" "1u8"
  , asked ["type P = { a: Int, b: Array[Int] }", "fn f(wanted: Int) -> P { for k in 0..10 { if k == wanted { return P { a: k, b: [k] } } }\n P { a: 0, b: [] } }"]
  , asked ["type C = Red | Mixed(Int, Str)", "fn f(wanted: Int) -> C { for k in 0..10 { if k == wanted { return Mixed(k, \"m\") } }\n Red }"]
  ]
 where
  returning kind made otherwise' =
    asked ["fn f(wanted: Int) -> " <> kind <> " { for k in 0..10 { if k == wanted { return " <> made <> " } }\n " <> otherwise' <> " }"]

written :: [Program]
written =
  [ ( ["type Seen = { mut n: Int, mut xs: Array[Int] }", "fn f(s: &mut Seen, wanted: Int) -> Int { for k in 0..10 { s.n = s.n + 1\n s.xs = s.xs.push(k)\n if k == wanted { return k } }\n -1 }"]
    , ["var s = Seen { n: 0, xs: [] }", "let a = f(&mut s, 4)", "let b = f(&mut s, 40)"], "(a, b, s)" )
  , ( ["fn f(wanted: Int) -> Int { var n = 0\n for k in 0..10 { n = n + k\n if k == wanted { return n } }\n n * 1000 }"], [], "(f(3), f(9), f(20))" )
  , ( [], ["let g = |wanted: Int| { var n = 0\n for k in 0..10 { n = n + k\n if k == wanted { return n } }\n 50 }"], "(g(3), g(30))" )
  , ( ["fn f(n: &mut Int) -> () { for k in 0..10 { if k == 4 { return }\n *n = *n + k } }"], ["var n = 0", "f(&mut n)"], "n" )
  , ( ["fn f(wanted: Int) -> Int { for k in 0..10 { if k == wanted { return 10 / (k - 2) } }\n 0 }"], [], "(f(4), f(2))" )
  ]

tries :: [Program]
tries =
  [ asked [at, "fn f(wanted: Int) -> Option[Int] { let xs = [4, 5, 6, 7, 8, 9]\n var n = 0\n for k in 0..wanted { n = n + at(&xs, k)? }\n Some(n) }"]
  , asked ["fn half(n: Int) -> Result[Int, Str] { if n % 2 == 0 { Ok(n / 2) } else { Err(\"odd {n}\") } }"
          , "fn f(wanted: Int) -> Result[Int, Str] { var n = 0\n for k in 0..10 { if k == wanted { n = n + half(k)? } }\n Ok(n) }"]
  ]

nested :: [Program]
nested =
  [ asked ["fn f(wanted: Int) -> Int { for a in 0..4 { for b in 0..4 { if a * b == wanted { return a * 10 + b } } }\n -1 }"]
  , asked ["fn find(xs: &Array[Int], n: Int) -> Int { for x in xs { if x > n { return x } }\n -1 }"
          , "fn f(wanted: Int) -> Int { let xs = [1, 4, 9]\n var t = 0\n for k in 0..6 { t = t * 3 + find(&xs, k + wanted) }\n t }"]
  , asked ["fn f(wanted: Int) -> Array[Str] { var out: Array[Str] = []\n for a in 0..4 { out = out.push(\"{a}\")\n for b in 0..3 { if a + b == wanted { return out.push(\"end\") } } }\n out }"]
  ]

-- | Enough turns and text that memory taken by one turn must be given back.
long :: Program
long =
  ( ["fn f(limit: Int) -> Str { for i in 0..limit { let line = \"line {i} of {limit}\"\n if line.length() > 16 && i == limit - 1 { return line } }\n \"none\" }"]
  , [], Text.pack "(f(3000), f(3), f(12345))" )
