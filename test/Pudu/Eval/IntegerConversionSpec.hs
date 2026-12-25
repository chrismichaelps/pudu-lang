{-| @Test.Eval.IntegerConversionSpec — `convertInteger` in a loop answers what
    it answers outside one: every pair of kinds at the ends of every range,
    values taken at random, and a name of the program's own in its place. -}
module Pudu.Eval.IntegerConversionSpec (integerConversionProperties) where

import Data.List (nub, sort)
import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Gen, Property, conjoin, elements, forAll, frequency, ioProperty, vectorOf, withMaxSuccess)
import Test.QuickCheck.Gen (chooseInteger)

import Pudu.Eval.VmCoverageSpec (agrees)

integerConversionProperties :: [(String, IO Property)]
integerConversionProperties =
  [ ("integer conversion: every pair of kinds matches the evaluator at the ends of ranges", conjoin <$> mapM agrees ends)
  , ("integer conversion: bytes, chains and called bodies match the evaluator", conjoin <$> mapM agrees uses)
  , ("integer conversion: a program's own function of the name is the one called", agrees renamed)
  , ("integer conversion: random values match the evaluator", pure randomValues)
  ]

type Program = ([Text], [Text], Text)

-- | A kind's name, the suffix of its literals, and its range.
data Kind = Kind Text Text Integer Integer
  deriving stock Show

kinds :: [Kind]
kinds =
  [ signed "Int8" "i8" 8, signed "Int16" "i16" 16, signed "Int32" "i32" 32, signed "Int64" "i64" 64, signed "Int" "" 64
  , unsigned "UInt8" "u8" 8, unsigned "UInt16" "u16" 16, unsigned "UInt32" "u32" 32, unsigned "UInt64" "u64" 64
  ]
 where
  signed name suffix width = Kind name suffix (negate (2 ^ (width - 1 :: Int))) (2 ^ (width - 1) - 1)
  unsigned name suffix width = Kind name suffix 0 (2 ^ (width :: Int) - 1)

-- | The first and last number of every range, with the numbers beside them.
edges :: [Integer]
edges = sort (nub [end + step | Kind _ _ low high <- kinds, end <- [low, high, 0], step <- [-1, 0, 1]])

-- | A number of a kind as an expression; the least one has no literal of its own.
literal :: Kind -> Integer -> Text
literal (Kind _ suffix low _) value
  | value == low, low < 0 = written (value + 1) <> " - 1" <> suffix
  | otherwise = written value
 where
  written number = Text.pack (show number) <> suffix

-- | Converts each value in a loop, telling the answers apart and comparing each with `None`.
converting :: Kind -> Kind -> [Integer] -> Program
converting source@(Kind from _ low high) (Kind to _ _ _) values =
  ( []
  , [ "let xs: Array[" <> from <> "] = [" <> Text.intercalate ", " (map (literal source) held) <> "]"
    , "var out = \"\""
    , "for i in 0..xs.length() { let made = convertInteger[" <> to <> "](xs[i])\n"
        <> " match made { case Some(n) => { out = \"{out} {n}\" }\n case None => { out = \"{out} -\" } }\n"
        <> " if made == None { out = \"{out}!\" } }"
    ]
  , "out"
  )
 where
  held = filter (\value -> value >= low && value <= high) values

ends :: [Program]
ends = [converting source target edges | source <- kinds, target <- kinds]

uses :: [Program]
uses =
  [ (["fn byteAt(s: &Bytes, i: Int) -> Int { match s.at(i) { case Some(o) => match convertInteger[Int](o) { case Some(n) => n\n case None => -1 }\n case None => -2 } }"]
    , ["let data = \"h\\u{e9}llo\".toBytes()", "var out: Array[Int] = []", "for i in 0..9 { out = out.push(byteAt(&data, i - 1)) }"], "out")
  , ([], ["var n = 0", "for i in 0..600 { if let Some(b) = convertInteger[UInt8](i) { if let Some(w) = convertInteger[UInt64](b) { if w > 250u64 { n = n + i } } } }"], "n")
  , ([], ["var last = convertInteger[Int8](0)", "for i in 100..200 { last = convertInteger[Int8](i) }"], "last")
  , ([], ["var all: Array[Option[UInt8]] = []", "for i in 250..260 { all = all.push(convertInteger[UInt8](i)) }"], "all")
  , ([], ["var n = 0", "for i in 0..5 { if let Some(k) = convertInteger[UInt8](10 / (3 - i)) { n = n + i } }"], "n")
  ]

renamed :: Program
renamed =
  ( ["fn convertInteger[T](value: Int) -> Int { value * 2 }"]
  , ["var n = 0", "for i in 0..10 { n = n + convertInteger[Int](i) }"], "n" )

randomValues :: Property
randomValues = withMaxSuccess 60 (forAll conversions (ioProperty . agrees))

conversions :: Gen Program
conversions = converting <$> elements kinds <*> elements kinds <*> vectorOf 12 number
 where
  number = frequency [(1, elements edges), (2, chooseInteger (-300, 300)), (2, chooseInteger (-(2 ^ (33 :: Int)), 2 ^ (33 :: Int))), (2, chooseInteger (-(2 ^ (63 :: Int)), 2 ^ (64 :: Int) - 1))]
