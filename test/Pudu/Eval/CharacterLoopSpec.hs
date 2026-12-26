{-| @Test.Eval.CharacterLoopSpec — a character's code, the character of a code
    and a character shown as text, in loops, answer what the evaluator answers. -}
module Pudu.Eval.CharacterLoopSpec (characterLoopProperties) where

import Data.Text (Text)
import Test.QuickCheck (Property, conjoin)

import Pudu.Eval.VmCoverageSpec (agrees)

characterLoopProperties :: [(String, IO Property)]
characterLoopProperties =
  [ ("character loops: codes at every edge match the evaluator", conjoin <$> mapM agrees edges)
  , ("character loops: characters of every length are shown alike", conjoin <$> mapM agrees shown)
  , ("character loops: a name that hides a built-in is the one used", conjoin <$> mapM agrees hidden)
  ]

type Program = ([Text], [Text], Text)

codes :: Text
codes = "let codes = [-9223372036854775807, -1, 0, 10, 65, 127, 128, 2047, 2048, 55295, 55296, 57343, 57344, 65533, 65535, 65536, 128512, 1114111, 1114112, 4294967361, 9223372036854775807]"

edges :: [Program]
edges =
  [ ([], [codes, "var out: Array[Option[Char]] = []", "for code in codes { out = out.push(charFromCode(code)) }"], "out")
  , ([], [codes, "var back: Array[Int] = []"
      , "for code in codes { if let Some(c) = charFromCode(code) { back = back.push(c.code()) } else { back = back.push(-7) } }"], "back")
  , ([], ["let letters = \"a\\u{e9}\\u{4e2d}\\u{1f600}\".chars()", "var sum = 0", "for c in letters { sum = sum * 3 + c.code() }"], "sum")
  , ([], ["var out: Array[Char] = []"
      , "for c in \"Hello, World\".chars() { let code = c.code()\n if code >= 65 && code <= 90 { if let Some(low) = charFromCode(code + 32) { out = out.push(low) } } else { out = out.push(c) } }"], "out")
  ]

shown :: [Program]
shown =
  [ ([], [codes, "var text = \"\"", "for code in codes { if let Some(c) = charFromCode(code) { text = text + display(c) } }"], "text.toBytes()")
  , ([], ["var text = \"\"", "for c in \"a\\u{e9}\\u{4e2d}\\u{1f600}\".chars() { text = \"{c}{text}.\" }"], "text")
  , ([], ["var n = 0", "for c in \"a\\u{e9}\\u{4e2d}\\u{1f600}\".chars() { n = n + show(c).length() + display(c).toBytes().length() }"], "n")
  ]

hidden :: [Program]
hidden =
  [ (["fn charFromCode(code: Int) -> Int { code + 1 }"], ["var n = 0", "for i in 0..5 { n = n + charFromCode(i) }"], "n")
  , (["trait Coded { fn code(self: &Self) -> Str }", "impl Coded for Char { fn code(self: &Self) -> Str { \"mine\" } }"]
      , ["var out = \"\"", "for c in \"ab\".chars() { out = out + c.code() }"], "out")
  ]
