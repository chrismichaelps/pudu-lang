{-| @Test.Eval.MemberReadSpec — reading a part of a value: an array's items
    and a tuple's parts in loops answer what the evaluator answers, for items
    of every kind the loop engine carries, and a method the program declares
    under a built-in name is the one called and the one read as a value. -}
module Pudu.Eval.MemberReadSpec (memberReadProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Property, conjoin, counterexample, (===))

import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Common (outcomeOf)
import Pudu.Eval.Render (renderValue)
import Pudu.Eval.VmCoverageSpec (agrees, withVm)

memberReadProperties :: [(String, IO Property)]
memberReadProperties =
  [ ("member reads: first, last and at match the evaluator past both ends", conjoin <$> mapM (agrees . reading) items)
  , ("member reads: arrays that change between reads match the evaluator", conjoin <$> mapM agrees changing)
  , ("member reads: parts of tuples match the evaluator", conjoin <$> mapM agrees parts)
  , ("member reads: a declared method wins over a built-in one", declaredFirst)
  ]

type Program = ([Text], [Text], Text)

-- | Declarations, an element type and arrays of it.
items :: [([Text], Text, [Text])]
items =
  [ ([], "Int", ["[]", "[7]", "[7, 8, 9]"])
  , ([], "UInt8", ["[]", "[7u8]", "[0u8, 255u8]"])
  , ([], "Float", ["[]", "[-0.0]", "[1.5, 2.5]"])
  , ([], "Bool", ["[]", "[true]", "[false, true]"])
  , ([], "Str", ["[]", "[\"a\"]", "[\"\", \"b\"]"])
  , ([], "Array[Int]", ["[]", "[[]]", "[[1], [2, 3]]"])
  , ([], "(Int, Str)", ["[]", "[(1, \"a\")]", "[(1, \"a\"), (2, \"b\")]"])
  , ([], "Option[Int]", ["[]", "[None]", "[Some(1), None]"])
  , (["type Spot = { x: Int, y: Int }"], "Spot", ["[]", "[Spot{x: 1, y: 2}]", "[Spot{x: 1, y: 2}, Spot{x: 3, y: 4}]"])
  ]

reading :: ([Text], Text, [Text]) -> Program
reading (declared, element, arrays) =
  ( declared
  , [ "let all: Array[Array[" <> element <> "]] = [" <> Text.intercalate ", " arrays <> "]"
    , "var out: Array[Option[" <> element <> "]] = []"
    , "for n in 0..all.length() { let xs = all[n]\n"
        <> " for i in -2..5 { out = out.push(xs.at(i)) }\n"
        <> " out = out.push(xs.first())\n out = out.push(xs.last()) }"
    ]
  , "out"
  )

changing :: [Program]
changing =
  [ ([], ["var xs = [1]", "var sum = 0"]
      <> ["for i in 0..40 { if let Some(x) = xs.last() { sum = sum + x }\n xs = if i % 3 == 0 { xs.pop() } else { xs.push(i) } }"], "(sum, xs, xs.first())")
  , ([], ["var rows = [[1], [2, 3]]", "var kept: Array[Int] = []"]
      <> ["for i in 0..6 { if let Some(row) = rows.at(i % 3) { kept = row }\n rows[0] = rows[0].push(i) }"], "(rows, kept)")
  , ([], ["let xs = [3, 4]", "var i = 0", "var n = 0"]
      <> ["while xs.at(i) != None { match xs.at(i) { case Some(x) => { n = n * 10 + x }\n case None => {} }\n i = i + 1 }"], "(i, n)")
  ]

parts :: [Program]
parts =
  [ ([], ["let pairs = [(1, \"a\"), (2, \"b\")]", "var n = 0", "var t = \"\""]
      <> ["for pair in pairs { n = n + pair.first\n t = \"{t}{pair.second}\" }"], "(n, t)")
  , ([], ["var pair = (0, 1)"] <> ["for i in 0..30 { pair = (pair.second, pair.first + pair.second) }"], "pair")
  , ([], ["let deep = ((1, 2), [3])", "var n = 0"]
      <> ["for i in 0..3 { n = n + deep.first.second + deep.second[0] }"], "(n, deep.first.first)")
  ]

declaredFirst :: IO Property
declaredFirst = conjoin <$> mapM under ["on", "off"]
 where
  under mode = do
    outcome <- withVm mode (outcomeOf declarations statements "(xs.length(), size(), (5).abs(), n, flags.first(), head())")
    pure (counterexample mode ((renderValue <$> outcomeValue outcome) === Just "(77, 77, 44, 231, \"mine\", \"mine\")"))
  declarations =
    [ "trait Size { fn length(self: &Self) -> Int }", "impl Size for Array[Int] { fn length(self: &Self) -> Int { 77 } }"
    , "trait Absolute { fn abs(self: &Self) -> Int }", "impl Absolute for Int { fn abs(self: &Self) -> Int { 44 } }"
    , "trait Head { fn first(self: &Self) -> Str }", "impl Head for Array[Bool] { fn first(self: &Self) -> Str { \"mine\" } }" ]
  statements =
    [ "let xs = [1, 2]", "let size = xs.length", "let flags = [true]", "let head = flags.first", "var n = 0"
    , "for i in 0..3 { n = n + xs.length() }" ]
