{-| @Test.Eval.CharacterLoopSpec — a character's code, the character of a code
    and values written after a text, in loops, answer what the evaluator
    answers. -}
module Pudu.Eval.CharacterLoopSpec (characterLoopProperties) where

import Data.Text (Text)
import Test.QuickCheck (Property, conjoin)

import Pudu.Eval.VmCoverageSpec (agrees)

characterLoopProperties :: [(String, IO Property)]
characterLoopProperties =
  [ ("character loops: codes at every edge match the evaluator", conjoin <$> mapM agrees edges)
  , ("character loops: characters of every length are shown alike", conjoin <$> mapM agrees shown)
  , ("character loops: values written after a text keep every other text", conjoin <$> mapM agrees joined)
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

-- | Each keeps a text while another that begins with it grows.
joined :: [Program]
joined =
  [ ([], ["var text = \"\"", "for i in -3..40 { text = \"{text}{i},\" }"], "text")
  , ([], ["var text = \"\"", "for i in 0..40 { text = text + (display(i) + (\"-\" + display(i % 2 == 0)) + text.length().toText()) }"], "text")
  , ([], ["var text = \"\"", "var kept = \"\"", "for i in 0..30 { if i % 7 == 3 { kept = text }\n text = text + display(i) }"], "[text, kept]")
  , ([], ["var kept: Array[Str] = []", "var text = \"ab\"", "for i in 0..12 { kept = kept.push(text + display(i))\n kept = kept.push(text + display(i * 100))\n text = text + \"c\" }"], "kept")
  , ([], ["var text = \"x\"", "for i in 0..12 { text = text + (display(i) + text) }"], "text")
  , ([], ["var text = \"x\"", "for i in 0..9 { text = text + { text = \"{text}!\"\n display(text.length()) } }"], "text")
  , ([], ["var out = \"\"", "for n in [-9223372036854775807, 9223372036854775807] { out = \"{out}{n} {n < 0}{\"\"}\" }"], "out")
  , ([], ["var out = \"\"", "for n in [0u64, 18446744073709551615u64] { out = \"<{out}{n}>\" }"], "out")
  ]

hidden :: [Program]
hidden =
  [ (["fn charFromCode(code: Int) -> Int { code + 1 }"], ["var n = 0", "for i in 0..5 { n = n + charFromCode(i) }"], "n")
  , (["trait Coded { fn code(self: &Self) -> Str }", "impl Coded for Char { fn code(self: &Self) -> Str { \"mine\" } }"]
      , ["var out = \"\"", "for c in \"ab\".chars() { out = out + c.code() }"], "out")
  ]
