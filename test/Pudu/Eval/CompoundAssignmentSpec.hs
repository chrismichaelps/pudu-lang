{-| @Test.Eval.CompoundAssignmentSpec — `place op= value` answers what
    `place = place op value` answers, works each index out once, and is refused
    where an assignment is. -}
module Pudu.Eval.CompoundAssignmentSpec (compoundAssignmentProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Gen, Property, choose, conjoin, counterexample, elements, forAll, ioProperty, vectorOf, withMaxSuccess, (===))

import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText)
import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Common (outcomeOf)
import Pudu.Eval.Render (renderValue)
import Pudu.Eval.VmCoverageSpec (agrees)
import Pudu.Type.Check.Common (codes)

compoundAssignmentProperties :: [(String, IO Property)]
compoundAssignmentProperties =
  [ ("compound assignment: every operator answers as written out", conjoin <$> mapM asWrittenOut operators)
  , ("compound assignment: a place is any place that can be assigned", places)
  , ("compound assignment: an index is worked out once, before the value", once)
  , ("compound assignment: what cannot be assigned is refused", refusals)
  , ("compound assignment: the loop engine matches the evaluator", conjoin <$> mapM agrees loops)
  , ("compound assignment: random updates answer as written out", pure randomUpdates)
  ]

-- | An operator and a right side it takes.
operators :: [(Text, Text)]
operators =
  [ ("+", "5"), ("-", "5"), ("*", "2 + 1"), ("/", "2 + 1"), ("%", "4 + 1")
  , ("&", "6 | 1"), ("|", "8"), ("^", "3"), ("<<", "2"), (">>", "1")
  , ("&+", "200"), ("&-", "200"), ("&*", "9"), ("+|", "200"), ("-|", "200"), ("*|", "9")
  ]

asWrittenOut :: (Text, Text) -> IO Property
asWrittenOut (operator, right) = do
  short <- answer [] [start, "x " <> operator <> "= " <> right] "x"
  long <- answer [] [start, "x = x " <> operator <> " (" <> right <> ")"] "x"
  pure (counterexample (Text.unpack operator) (short === long))
 where
  start = "var x: UInt8 = 77"

answer :: [Text] -> [Text] -> Text -> IO [Text]
answer declarations statements final = do
  outcome <- outcomeOf declarations statements final
  pure $ case outcomeValue outcome of
    Just value -> [renderValue value]
    Nothing -> map (diagnosticCodeText . diagnosticCode) (outcomeDiagnostics outcome)

places :: IO Property
places = do
  mixed <- answer ["type S = { mut n: Int, mut xs: Array[Int] }"]
    [ "var s = S { n: 1, xs: [1, 2, 3] }", "s.n += 4", "s.xs[s.n - 4] *= 10"
    , "var g = [[1, 2], [3, 4]]", "g[1][0] -= 1", "var t = \"a\"", "t += \"b\"", "var d = 1.5", "d *= 2.0"
    ] "(s.n, s.xs, g, t, d)"
  pure (mixed === ["(5, [1, 20, 3], [[1, 2], [2, 4]], \"ab\", 3.0)"])

once :: IO Property
once = do
  counted <- answer ["fn next(calls: &mut Int) -> Int { *calls += 1\n *calls }"]
    [ "var calls = 0", "var xs = [10, 20, 30, 40]", "xs[next(&mut calls)] += 5"
    , "var g = [[0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0], [0, 0, 0]]", "g[next(&mut calls)][next(&mut calls) - 2] += next(&mut calls)"
    ] "(calls, xs, g[2])"
  pure (counted === ["(4, [10, 25, 30, 40], [0, 4, 0])"])

refusals :: IO Property
refusals = conjoin <$> mapM refused
  [ ("let a = 1\n a += 1", ["E3078"])
  , ("missing += 1", ["E2010"])
  , ("1 += 2", ["E3077"])
  , ("var u: UInt8 = 1\n let n: Int = 2\n u += n", ["E3001"])
  , ("var x = 1\n let f = || { x += 1 }\n f()", ["E3076"])
  ]
 where
  refused (body, expected) = do
    found <- codes ["module M", "fn main() -> () {", " " <> body, "}"]
    pure (counterexample (Text.unpack body) (found === expected))

loops :: [([Text], [Text], Text)]
loops =
  [ ([], ["var a = 0", "for i in 0..100 { a += i\n a ^= 3 }"], "a")
  , ([], ["var u: UInt8 = 250", "for i in 0..10 { u += 1 }"], "u")
  , ([], ["var g = [[0, 0], [0, 0]]", "for i in 0..50 { g[i % 2][i / 2 % 2] += i }"], "g")
  , (["type S = { mut n: Int, mut xs: Array[Int] }"], ["var s = S { n: 0, xs: [1, 2] }", "for i in 0..50 { s.n += s.xs[i % 2]\n s.xs[i % 2] += 1 }"], "s")
  , ([], ["var t = \"\"", "for i in 0..30 { t += \"{i}\" }"], "t")
  , ([], ["var xs = [1, 2]", "for i in 0..5 { xs[i] += 1 }"], "xs")
  ]

randomUpdates :: Property
randomUpdates = withMaxSuccess 60 $ forAll updates $ \chosen -> ioProperty $ do
  short <- run (map (\(place, operator, right) -> place <> " " <> operator <> "= " <> right) chosen)
  long <- run (map (\(place, operator, right) -> place <> " = " <> place <> " " <> operator <> " (" <> right <> ")") chosen)
  pure (short === long)
 where
  updates :: Gen [(Text, Text, Text)]
  updates = do
    count <- choose (1, 8)
    vectorOf count ((,,) <$> elements ["a", "b", "xs[a & 1]", "xs[2]", "g[b & 1][a & 1]"]
      <*> elements ["+", "-", "*", "&", "|", "^", "%", "/"] <*> elements ["1", "a", "b - 3", "xs[b & 1] + 1", "i"])
  run body = answer [] ["var a = 1", "var b = 2", "var xs = [1, 2, 3]", "var g = [[1, 2], [3, 4]]", "for i in 1..5 { " <> Text.intercalate "\n " body <> " }"] "(a, b, xs, g)"
