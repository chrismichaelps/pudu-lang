{-| @Test.Eval.MachineCodeSpec — a loop translated to machine code answers as
    the evaluator does: with more live scalars than hardware registers, across
    instructions the interpreter carries out, and when it stops with a fault. -}
module Pudu.Eval.MachineCodeSpec (machineCodeProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Property, conjoin)

import Pudu.Eval.VmCoverageSpec (agrees)

machineCodeProperties :: [(String, IO Property)]
machineCodeProperties =
  [ ("machine code: more live scalars than registers keep their values", conjoin <$> mapM (agrees . crowded) [3, 16, 17, 40, 70, 150])
  , ("machine code: live scalars outlast the interpreter's instructions", conjoin <$> mapM agrees across)
  , ("machine code: scalars that share a register keep apart", conjoin <$> mapM agrees sharing)
  , ("machine code: a field past the reach of one load is still that field", conjoin <$> mapM (agrees . reaching) [2045, 2046, 2047, 2048, 2500])
  , ("machine code: wide and unsigned arithmetic matches the evaluator", conjoin <$> mapM agrees wide)
  , ("machine code: faults report the evaluator's diagnostics", conjoin <$> mapM agrees faults)
  , ("machine code: a run short of room starts again whole", conjoin <$> mapM agrees roomy)
  ]

type Program = ([Text], [Text], Text)

shown :: Int -> Text
shown = Text.pack . show

-- | `count` whole numbers and as many floats, each fed from the one before it every turn.
crowded :: Int -> Program
crowded count =
  ( []
  , ["var xs: Array[Int] = []"]
      <> ["var a" <> shown i <> " = " <> shown i <> "\nvar f" <> shown i <> " = " <> shown i <> ".5" | i <- names]
      <> ["for t in 0..9 { " <> Text.intercalate "\n" (concatMap turn names) <> "\nxs = xs.push(a0 + a" <> shown (count - 1) <> ") }"]
  , "(xs, [" <> listed "a" <> "], [" <> listed "f" <> "])"
  )
 where
  names = [0 .. count - 1]
  listed name = Text.intercalate ", " [name <> shown i | i <- names]
  turn i =
    let from = shown ((i + count - 1) `mod` count)
     in [ "a" <> shown i <> " = (a" <> shown i <> " * 3 + a" <> from <> " + t) % 10007"
        , "f" <> shown i <> " = f" <> shown i <> " * 0.5 + f" <> from
        ]

-- | A record of `count` fields and one more, read and written at its last one.
reaching :: Int -> Program
reaching count =
  ( ["type Wide = { " <> fields (<> ": Int") <> " }"]
  , ["var w = Wide { " <> Text.intercalate ", " ["f" <> shown i <> ": " <> shown i | i <- [0 .. count]] <> " }", "var a = 0"
    , "for i in 0..5 { a = a * 3 + w." <> end <> "\nw." <> end <> " = a % 1000 }"]
  , "(a, w." <> end <> ", w.f0, w.f1, w.f452)"
  )
 where
  end = "f" <> shown count
  fields form = Text.intercalate ", " ["mut " <> form ("f" <> shown i) | i <- [0 .. count]]

across :: [Program]
across =
  [ ([], ["var m: Map[Int, Int] = mapOf([])", "var a = 1", "var b = 2.5", "var c = true", "var s = \"\"", "for i in 0..40 { m = m.insert(i % 7, a + i)\n b = b * 1.25 - 1.0\n c = !c\n s = s + \"x\"\n a = (a * 5 + s.length()) % 1009 }"], "(m, a, b, c, s)")
  , (["type P = { mut n: Int, mut f: Float }"], ["var p = P { n: 1, f: 0.5 }", "var a = 7", "var g = 1.5", "for i in 0..30 { let q = P { n: a + i, f: g }\n p.n = p.n + q.n\n p.f = p.f + q.f\n a = (a * 3 + p.n) % 509\n g = g + 0.25\n p = P { n: p.n % 100, f: p.f } }"], "(p.n, p.f, a, g)")
  , ([], ["var xs: Array[Int] = []", "var fs: Array[Float] = []", "var a = 1", "var g = 0.5", "for i in 0..50 { xs = xs.push(a)\n fs = fs.push(g)\n if i % 3 == 0 { a = a + xs[i]\n g = g + fs[i] } else { a = a + 1 } }"], "(xs, fs, a, g)")
  , ([], ["let words = [\"one\", \"two\", \"three\", \"one\"]", "var hits = 0", "var size = 0", "var z = 0.0", "for i in 0..40 { let w = words[i % 4]\n if w == \"one\" { hits = hits + 1 }\n size = size + w.length() * hits\n z = z + 0.5 }"], "(hits, size, z)")
  , ([], ["var o: Option[Int] = None", "var a = 0", "var b = 3", "for i in 0..30 { if let Some(n) = o { a = a + n * b } else { b = b + 1 }\n o = if i % 4 == 0 { None } else { Some(i + b) } }"], "(o, a, b)")
  ]

sharing :: [Program]
sharing =
  [ ([], ["var out = 0", "for i in 0..20 { var a = i * 2\n var b = a + 1\n if i % 2 == 0 { let c = a * b\n out = out + c } else { let d = a - b\n out = out - d }\n let e = out % 97\n for j in 0..3 { let k = e + j\n a = a + k\n b = b ^ a }\n out = out + a + b }"], "out")
  , ([], ["var last = 0", "var out = 0", "for i in 0..20 { if i > 0 { out = out + last }\n let x = i * 3\n let y = x + 7\n last = y - i }"], "(out, last)")
  , ([], ["var n = 0", "var out: Array[Int] = []", "while true { let sq = n * n\n if sq > 300 { break }\n n = n + 1\n if sq % 2 == 0 { continue }\n let w = sq + n\n out = out.push(w) }"], "(n, out)")
  , ([], ["var t = 0", "for i in 0..12 { var inner = i\n while inner < 9 { var deep = inner\n while deep < 6 { t = t + deep * i\n deep = deep + 2 }\n inner = inner + 1\n t = t + inner } }"], "t")
  ]

wide :: [Program]
wide =
  [ ([], ["var h = 14695981039346656037u64", "var top = 0u64", "for i in 0..64 { h = (h >> 3) ^ 9223372036854775808u64\n if h > top { top = h }\n h = h / 3u64 + h % 7u64 }"], "(h, top)")
  , ([], ["var a = 9223372036854775807", "var b = 0", "for i in 0..60 { b = b + a % (i + 2)\n a = a / 2 - i }"], "(a, b)")
  , ([], ["var a = 0 - 9223372036854775807", "var b = 0", "for i in 0..20 { b = b ^ (a >> i)\n a = a / 3 }"], "(a, b)")
  ]

faults :: [Program]
faults =
  [ ([], ["var a = 1", "for i in 0..100 { a = a * 3 }"], "a")
  , ([], ["var h = 1u64", "for i in 0..100 { h = h * 3u64 }"], "h")
  , ([], ["var h = 5u64", "for i in 0..10 { h = h - 1u64 }"], "h")
  , ([], ["var xs: Array[Int] = []", "var a = 1", "for i in 0..10 { xs = xs.push(a)\n a = a + xs[i * 2] }"], "a")
  , ([], ["var xs: Array[Int] = []", "var a = 10", "for i in 0..20 { xs = xs.push(100 / a)\n a = a - 1 }"], "xs")
  , ([], ["var m: Map[Int, Int] = mapOf([])", "var a = 1", "for i in 0..80 { m = m.insert(i, a)\n a = a + a }"], "a")
  ]

roomy :: [Program]
roomy =
  [ ([], ["var xs: Array[Int] = []", "var a = 1", "var g = 0.5", "for i in 0..6000 { xs = xs.push(a)\n a = (a * 31 + i) % 65537\n g = g * 0.999 + 1.0 }"], "(xs.length(), xs[5999], a, g)")
  , ([], ["var s = \"\"", "var n = 0", "for i in 0..4000 { s = s + \"ab\"\n n = n + s.length() }"], "(s.length(), n)")
  ]
