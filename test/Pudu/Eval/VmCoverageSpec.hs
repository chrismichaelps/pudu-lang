{-| @Test.Eval.VmCoverageSpec — whole programs run with the register VMs on
    and off answer the same value and the same diagnostics: fixed-width
    integers, Options with `if let` and `match`, integer-keyed maps, records,
    arrays that start empty, stacks that push and pop, `while let`, tuples and
    arrays of them, strings joined in loops, functions that call themselves, and every fault
    the VM reports. -}
module Pudu.Eval.VmCoverageSpec (agrees, vmCoverageProperties, withVm) where

import Control.Exception (bracket)
import Data.Text (Text)
import qualified Data.Text as Text
import System.Environment (lookupEnv, setEnv, unsetEnv)
import Test.QuickCheck (Property, conjoin, counterexample, (.&&.), (===))

import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText, diagnosticMessage)
import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Common (outcomeOf)
import Pudu.Eval.Render (renderValue)

vmCoverageProperties :: [(String, IO Property)]
vmCoverageProperties =
  [ ("vm coverage: fixed-width integers match the evaluator", agrees widths)
  , ("vm coverage: Option, if let and match match the evaluator", agrees options)
  , ("vm coverage: declared sums match the evaluator", conjoin <$> mapM agrees sums)
  , ("vm coverage: bytes read by position match the evaluator", conjoin <$> mapM agrees bytesRead)
  , ("vm coverage: options and sums compare as the evaluator compares them", conjoin <$> mapM agrees comparisons)
  , ("vm coverage: scalars a called body reads from its own scope match the evaluator", conjoin <$> mapM agrees scoped)
  , ("vm coverage: text made and measured in a loop matches the evaluator", conjoin <$> mapM agrees texts)
  , ("vm coverage: loops entered many times over one array match the evaluator", conjoin <$> mapM agrees entries)
  , ("vm coverage: map, filter and reduce match the evaluator", conjoin <$> mapM agrees wholes)
  , ("vm coverage: integer-keyed maps match the evaluator", agrees maps)
  , ("vm coverage: records match the evaluator", agrees records)
  , ("vm coverage: arrays that start empty match the evaluator", agrees arrays)
  , ("vm coverage: stacks built with push and pop match the evaluator", agrees stacks)
  , ("vm coverage: while let with continue, break and nesting matches the evaluator", agrees whileLets)
  , ("vm coverage: tuples and arrays of tuples match the evaluator", agrees tuples)
  , ("vm coverage: strings joined in loops match the evaluator", agrees strings)
  , ("vm coverage: functions that call themselves match the evaluator", conjoin <$> mapM agrees recursions)
  , ("vm coverage: faults report the evaluator's diagnostics", conjoin <$> mapM agrees faults)
  ]

type Program = ([Text], [Text], Text)

-- | What a run answers: its rendered value, or its diagnostics' codes and messages.
observe :: Program -> IO [Text]
observe (declarations, statements, final) = do
  outcome <- outcomeOf declarations statements final
  pure $ case outcomeValue outcome of
    Just value -> [renderValue value]
    Nothing -> [diagnosticCodeText (diagnosticCode d) <> ": " <> diagnosticMessage d | d <- outcomeDiagnostics outcome]

-- | `action` with `PUDU_VM` set to `mode`, restoring the setting after.
withVm :: String -> IO a -> IO a
withVm mode action = bracket (lookupEnv "PUDU_VM") restore $ \_ -> setEnv "PUDU_VM" mode >> action
 where
  restore = maybe (unsetEnv "PUDU_VM") (setEnv "PUDU_VM")

-- | A program runs, and answers or faults with the VM as it does without it.
agrees :: Program -> IO Property
agrees program = do
  reference <- withVm "off" (observe program)
  checked <- withVm "on" (observe program)
  pure (counterexample (show program) (counterexample (show reference) (not (any refused reference)) .&&. (checked === reference)))
 where
  -- A program the checker turns away runs on neither side, which would agree.
  refused line = any (`Text.isPrefixOf` line) ["E1", "E2", "E3", "E4"]

{-| Reads run past both ends: an index below zero and one at the length are
    None, and so is every index of an empty buffer. -}
bytesRead :: [Program]
bytesRead =
  [ ([], text "a,b\\u{e9},c" <> ranged "if let Some(b) = data.at(i) { if b == 44u8 { acc = acc + 1 } } else { acc = acc + 100 }", "acc")
  , ([], text "abcabc" <> ranged "if data.at(i) == data.at(i + 3) { acc = acc + 1 }", "acc")
  , ([], text "abcabc" <> ranged "if data.at(i) != Some(98u8) { acc = acc + 1 }", "acc")
  , ([], text "abcabc" <> ranged "if data.at(i) == None { acc = acc + 1 }", "acc")
  , ([], text "" <> ranged "if data.at(i) == None { acc = acc + 1 }", "acc")
  , ([], text "abc" <> ["var last = data.at(0)"] <> ranged "last = data.at(i)", "last")
  ]
 where
  text held = ["let data = \"" <> held <> "\".toBytes()", "var acc = 0"]
  ranged body = ["var i = 0 - 3", "while i < 12 { " <> body <> "\n i = i + 1 }"]

{-| A float payload is left to the evaluator, whose two zeros are equal and
    whose not-a-number is equal to nothing. -}
comparisons :: [Program]
comparisons =
  [ (shapes, start <> ["var light = Light.Red"] <> over "if light == Light.Green { acc = acc + 1 }\n light = if i % 2 == 0 { Light.Green } else { Light.Red }", "acc")
  , ([], start <> ["let zero = 0.0", "let below = -0.0"] <> over "if Some(zero) == Some(below) { acc = acc + 1 }", "acc")
  , ([], start <> ["let hole = 0.0 / 0.0"] <> over "if Some(hole) == Some(hole) { acc = acc + 1 }", "acc")
  , ([], start <> over "if Some(i % 2 == 0) == Some(true) { acc = acc + 1 }", "acc")
  ]
 where
  start = ["var acc = 0", "var i = 0"]
  over body = ["while i < 9 { " <> body <> "\n i = i + 1 }"]

{-| Constants of the module and values a function captured. The last three
    hand one loop functions of one body that captured different values. -}
scoped :: [Program]
scoped =
  [ (constants, start <> over "t = t + scaled(i)", "t")
  , (constants, start <> over "if named(i) == NAME { t = t + 1 }", "t")
  , (constants, start <> over "t = t + down(i)", "t")
  , ([], start <> ["let k = 3", "let f = fn(x: Int) -> Int { x * k }"] <> over "t = t + f(i)", "t")
  , ([adder], start <> ["for k in 0..4 { let f = adder(k * 10)\n for i in 0..9 { t = t + f(i) } }"], "t")
  , ( ["fn over(d: Float) -> fn(Float) -> Float { fn(x: Float) -> Float { x / d } }"]
    , ["var t = 0.0", "for d in [0.0, -0.0, 0.0] { let f = over(d)\n for i in 0..3 { t = f(1.0) } }"], "t")
  , ([adder], start <> ["let xs = (0..20).toArray()", "for k in 0..4 { for x in xs.map(adder(k)) { t = t * 3 % 1000003 + x } }"], "t")
  ]
 where
  start = ["var t = 0"]
  over body = ["for i in 0..9 { " <> body <> " }"]
  adder = "fn adder(k: Int) -> fn(Int) -> Int { fn(x: Int) -> Int { x + k } }"
  constants =
    [ "const SCALE: Int = 7", "const NAME: Str = \"odd\""
    , "fn scaled(x: Int) -> Int { x * SCALE }"
    , "fn named(x: Int) -> Str { if x % 2 == 0 { \"even\" } else { NAME } }"
    , "fn down(x: Int) -> Int { if x < SCALE { x } else { down(x - SCALE) + SCALE } }"
    ]

-- | Text made from scalars and measured, with what each turn made given back.
texts :: [Program]
texts =
  [ ([], start <> over "t = t + \"{i - 4}\".length()", "t")
  , ([], start <> ["var s = \"\""] <> over "s = s + \"{i - 4},\"", "s")
  , ([], start <> ["var s = \"\""] <> over "s = \"<{i % 2 == 0}|{s.length()}>\"", "s")
  , ([], ["var s = \"\"", "for v in [0u64, 18446744073709551615u64] { s = s + \"{v};\" }"], "s")
  , ([], ["var s = \"\"", "for v in [-9223372036854775807 - 1, 9223372036854775807, 0] { s = s + show(v) + \";\" }"], "s")
  , ([], ["var s = \"\"", "for v in [Some(true), None, Some(false)] { if let Some(b) = v { s = s + \"{b}\" } }"], "s")
  , ([], start <> over "for w in [\"a\", \"h\\u{e9}\", \"\\u{1f600}!\"] { t = t * 3 + \"{w}{i}\".length() }", "t")
  , ([], start <> ["let base = \"" <> long <> "\"", "var ends = base + \"{t}\""] <> over "let e = ends + (if i % 2 == 0 { \"ab\" } else { \"\\u{e9}\" })\n t = t * 5 + e.length() - ends.length()", "t")
  , ([], start <> ["let whole = \"" <> long <> "\"", "var i = 0", "while i < whole.length() { t = t + \"{i}\".length()\n i = i + 1 }"], "t")
  , ([], ["var rows: Array[Str] = []"] <> over "rows = rows.push(\"r{i}\")", "rows")
  , ([], ["let held = [[\"\"], [\"\"]]", "var out = held"] <> over "out[i % 2] = [\"n{i}\"]", "out")
  , ([], ["var last = (0, \"\")"] <> over "last = (i, \"at{i}\")", "last")
  , ([], ["var last = \"none\""] <> over "let now = \"n{i}\"\n if i == 3 { last = now }", "last")
  , ([], start <> over "if i % 3 == 0 { continue }\n if i == 8 { break }\n t = t + \"{i * 1000}\".length()", "t")
  , ([], start <> over "var line = \"\"\n for j in 0..i { line = line + \"{j}\" }\n t = t * 7 + line.length()", "t")
  , (["fn display(n: Int) -> Str { \"own\" }"], start <> over "t = t + display(i).length()", "t")
  , ([], start <> over "t = t + \"{i.toFloat()}\".length()", "t")
  ]
 where
  start = ["var t = 0"]
  over body = ["for i in 0..12 { " <> body <> " }"]
  long = Text.replicate 9 "0123456789"

{-| Loops entered again and again over arrays long enough to be kept between
    entries, some written in place, some replaced, some shared by two names. -}
entries :: [Program]
entries =
  [ ([scan], held <> again "t = t * 31 % 1000003 + scan(&xs, k)", "t")
  , ([scan], held <> again "xs[k * 9] = k\n t = t * 31 % 1000003 + scan(&xs, 0)", "(t, xs)")
  , ([], held <> ["let whole = xs"] <> again "for i in 0..40 { xs[i] = xs[i] + k }\n for i in 0..40 { t = t + xs[i] + whole[i] }", "(t, xs, whole)")
  , ([], held <> ["var ys = xs"] <> again "for i in 0..40 { ys[i] = xs[39 - i] }\n for i in 0..40 { t = t * 7 % 1000003 + xs[i] - ys[i] }", "(t, xs, ys)")
  , ([], held <> again "var zs = xs\n for i in 0..40 { zs[i] = 0 - zs[i] }\n for z in zs { t = t + z * k }", "(t, xs)")
  , ([], held <> ["let ws = xs.map(fn(x: Int) -> Str { \"\\u{e9}{x}\" })"] <> again "for w in ws { t = t + w.length() }\n for i in 0..40 { if ws[i] == \"\\u{e9}7\" { t = t + k } }", "t")
  , ([], held <> ["let os = xs.map(fn(x: Int) -> Option[Int] { if x % 3 == 0 { None } else { Some(x) } })"] <> again "for o in os { if let Some(x) = o { t = t + x * k } }", "t")
  , (["type Side = | Left | Right"], held <> ["let ss = xs.map(fn(x: Int) -> Side { if x % 3 == 0 { Side.Left } else { Side.Right } })"] <> again "for s in ss { if s == Side.Left { t = t + k } }", "t")
  , ([], ["var t = 0", "let long = \"" <> Text.replicate 700 "abc\\u{e9}e" <> "\""] <> again "var i = 0\n while i < long.length() && i < 9 { i = i + 1 }\n t = t + i + long.length()", "t")
  ]
 where
  held = ["var t = 0", "var xs = (0..40).toArray()"]
  again body = ["for k in 0..5 { " <> body <> " }"]
  scan = "fn scan(xs: &Array[Int], from: Int) -> Int { var i = from\n var t = 0\n while i < xs.length() && t < 60 { t = t + xs[i]\n i = i + 1 }\n t }"

-- | Whole-array methods, with answers of other kinds than their items, and their faults.
wholes :: [Program]
wholes =
  [ ([], items, "xs.map(fn(x: Int) -> Int { x * 2 })")
  , ([], items, "xs.map(fn(x: Int) -> Float { if x % 2 == 0 { return 0.5 }\n 1.5 })")
  , ([], items, "xs.map(fn(x: Int) -> Option[Int] { if x > 9 { Some(x) } else { None } })")
  , ([], items, "xs.map(fn(x: Int) -> Str { if x > 9 { \"high\" } else { \"low\" } }).join(\"\")")
  , ([], items, "xs.map(fn(x: Int) -> (Int, Bool) { (x, x > 3) })")
  , ([], items, "xs.filter(fn(x: Int) -> Bool { x % 3 == 0 })")
  , ([], items, "xs.filter(fn(x: Int) -> Bool { x > 100 })")
  , ([], items, "xs.reduce(fn(a: Int, x: Int) -> Int { a * 31 % 1009 + x }, 7)")
  , ([], items, "xs.map(fn(x: Int) -> Int { x * x }).filter(fn(x: Int) -> Bool { x > 50 }).reduce(fn(a: Int, x: Int) -> Int { a + x }, 0)")
  , (["fn half(x: Int) -> Int { 100 / (x - 12) }"], items, "xs.map(half)")
  , ([], items, "xs.reduce(fn(a: Int, x: Int) -> Int { a * 1000003 + 1 }, 7)")
  , ([], ["let ws = [\"a\", \"bb\", \"a\", \"bb\", \"a\", \"bb\", \"a\", \"bb\", \"a\", \"bb\", \"a\", \"bb\", \"a\", \"bb\", \"a\", \"bb\", \"a\"]"], "ws.map(fn(w: Str) -> Int { w.length() })")
  , ([], ["var seen: Array[Array[Int]] = []", "for n in 14..19 { seen = seen.push((0..n).toArray().map(fn(x: Int) -> Int { x + n })) }"], "seen")
  ]
 where
  items = ["let xs = (0..20).toArray()"]

shapes :: [Text]
shapes =
  [ "type Shape = | Empty | Circle(Int) | Wide(Float) | Flag(Bool) | Byte(UInt8)"
  , "type Light = | Red | Amber | Green"
  , "fn area(s: &Shape) -> Int {"
  , "  match s {"
  , "    case Shape.Circle(0) => 7"
  , "    case Shape.Circle(r) if r > 50 => 1"
  , "    case Shape.Circle(r) => r * 3"
  , "    case Shape.Flag(true) => 11"
  , "    case Shape.Flag(false) | Shape.Empty => 13"
  , "    case Shape.Wide(w) => if w > 1.0 { 17 } else { 19 }"
  , "    case Shape.Byte(_) => 23"
  , "  }"
  , "}"
  , "fn next(light: Light) -> Light {"
  , "  match light {"
  , "    case Light.Red => Light.Green"
  , "    case Light.Green => Light.Amber"
  , "    case Light.Amber => Light.Red"
  , "  }"
  , "}"
  , "fn weight(light: Light, depth: Int) -> Light {"
  , "  if depth <= 0 { light } else { weight(next(light), depth - 1) }"
  , "}"
  , "trait Known { fn known(self: &Self) -> Bool }"
  , "impl Known for Shape {"
  , "  fn known(self: &Self) -> Bool {"
  , "    match self {"
  , "      case Shape.Empty => false"
  , "      case _ => true"
  , "    }"
  , "  }"
  , "}"
  ]

sums :: [Program]
sums =
  [ (shapes, setup <> looping "acc = acc + area(&shapes[i % 8])", "acc")
  , (shapes, setup <> looping "if shapes[i % 8].known() { acc = acc + 1 }", "acc")
  , (shapes, setup <> looping "if let Shape.Circle(r) = shapes[i % 8] { acc = acc + r } else { acc = acc - 1 }", "acc")
  , (shapes, setup <> looping "held = if i % 2 == 0 { Shape.Circle(i) } else { Shape.Byte(3) }", "held")
  , (shapes, setup <> looping "made = made.push(if i % 3 == 0 { Shape.Empty } else { Shape.Wide(0.5) })", "made")
  , (shapes, setup <> looping "light = next(light)", "light")
  , (shapes, setup, "weight(Light.Red, 7)")
  , ( "type Mixed = | Named(Str) | Plain(Int)" : shapes
    , setup <> ["let mixed = [Mixed.Plain(4), Mixed.Named(\"x\")]"]
        <> looping "match mixed[i % 2] { case Mixed.Plain(n) => { acc = acc + n } case Mixed.Named(_) => { acc = acc + 1 } }"
    , "acc" )
  ]
 where
  setup =
    [ "let shapes = [Shape.Empty, Shape.Circle(0), Shape.Circle(4), Shape.Circle(90), Shape.Wide(2.5), Shape.Flag(true), Shape.Flag(false), Shape.Byte(9)]"
    , "var held = Shape.Empty"
    , "var made: Array[Shape] = []"
    , "var light = Light.Red"
    , "var acc = 0"
    , "var i = 0"
    ]
  looping step = ["while i < 40 { " <> step <> "\n i = i + 1 }"]

widths :: Program
widths =
  ( []
  , [ "var a: Int32 = 7"
    , "var b: UInt8 = 3"
    , "var c: UInt64 = 1"
    , "var d: Int8 = -5"
    , "var e: UInt32 = 1"
    , "var i = 0"
    , "while i < 1000 {"
    , "  a = (a * 3 + 1) % 1000003"
    , "  b = (b + 7) % 200"
    , "  c = c * 3 % 1000000007"
    , "  d = (d + 3) % 100"
    , "  e = (e << 3) ^ (e >> 2)"
    , "  e = e % 4000000000"
    , "  i = i + 1"
    , "}"
    , "var big: UInt64 = 18446744073709551000"
    , "var j = 0"
    , "while j < 10 { big = big + 50"
    , "  j = j + 1 }"
    , "var top: UInt64 = 0"
    , "if big > 100 { top = big / 7 }"
    ]
  , "(a, b, c, d, e, big, top)"
  )

options :: Program
options =
  ( []
  , [ "var best: Option[Int] = None"
    , "var total = 0"
    , "var flags = 0"
    , "var i = 0"
    , "while i < 2000 {"
    , "  let candidate = if i % 7 == 3 { Some(i * 2) } else { None }"
    , "  match candidate {"
    , "    case Some(v) => { total = total + v }"
    , "    case None => { total = total + 1 }"
    , "  }"
    , "  if let Some(v) = candidate { best = Some(v) }"
    , "  let kind = match i % 3 {"
    , "    case 0 => 10"
    , "    case 1 => 20"
    , "    case _ => 30"
    , "  }"
    , "  total = total + kind"
    , "  let even = i % 2 == 0"
    , "  flags = flags + match even {"
    , "    case true => 1"
    , "    case false => 2"
    , "  }"
    , "  i = i + 1"
    , "}"
    ]
  , "(total, flags, best)"
  )

maps :: Program
maps =
  ( []
  , [ "var m: Map[Int, Int] = mapOf([])"
    , "var i = 0"
    , "while i < 5000 {"
    , "  m = m.insert(i % 700, i)"
    , "  if i % 11 == 0 { m = m.remove(i % 350) }"
    , "  i = i + 1"
    , "}"
    , "var total = 0"
    , "var hits = 0"
    , "i = 0"
    , "while i < 1000 {"
    , "  match m.get(i) {"
    , "    case Some(v) => { total = total + v }"
    , "    case None => { total = total - 1 }"
    , "  }"
    , "  if m.containsKey(i * 3) { hits = hits + 1 }"
    , "  i = i + 1"
    , "}"
    ]
  , "(total, hits, m.size(), m.get(5), m)"
  )

records :: Program
records =
  ( [ "type Point = { x: Int, y: Int }"
    , "type Body = { mut pos: Float64, mut vel: Float64, mut alive: Bool }"
    , "fn step(p: Point, k: Int) -> Point { Point{x: p.x + k, y: p.y - k} }"
    ]
  , [ "var p = Point{x: 0, y: 0}"
    , "var b = Body{pos: 0.0, vel: 1.5, alive: true}"
    , "var i = 0"
    , "while i < 10000 {"
    , "  p = step(p, i % 5)"
    , "  b.pos = b.pos + b.vel"
    , "  b.vel = b.vel * 0.999"
    , "  if b.pos > 1000.0 { b.alive = false }"
    , "  i = i + 1"
    , "}"
    ]
  , "(p, b)"
  )

arrays :: Program
arrays =
  ( []
  , [ "var a: Array[Int] = []"
    , "var i = 0"
    , "while i < 30000 {"
    , "  a = a.push(i % 97)"
    , "  i = i + 1"
    , "}"
    , "var total = 0"
    , "for v in a { total = total + v }"
    , "var copy = a"
    , "var k = 0"
    , "while k < 10 {"
    , "  total = total + copy[k] + a.length()"
    , "  k = k + 1"
    , "}"
    ]
  , "(total, a.length(), a[29999])"
  )

-- | Pops cross the arena's power-of-two growth points and run on empty arrays.
stacks :: Program
stacks =
  ( []
  , [ "var st: Array[Int] = [0]"
    , "var seen = 0"
    , "var pops = 0"
    , "while pops < 5000 {"
    , "  if st.isEmpty() { st = st.push(pops % 13) }"
    , "  let top = st[st.length() - 1]"
    , "  st = st.pop()"
    , "  seen = seen + top"
    , "  if pops % 3 != 0 {"
    , "    st = st.push(top + 1)"
    , "    st = st.push(top % 7)"
    , "  }"
    , "  pops = pops + 1"
    , "}"
    , "var e: Array[Int] = []"
    , "var k = 0"
    , "while k < 5 {"
    , "  e = e.pop()"
    , "  k = k + 1"
    , "}"
    , "e = e.push(k)"
    ]
  , "(seen, st.length(), st[0], st[st.length() - 1], e)"
  )

-- | `while let` reads its subject again each turn, through `continue` and nesting.
whileLets :: Program
whileLets =
  ( []
  , [ "var cur: Option[Int] = Some(0)"
    , "var t = 0"
    , "var skipped = 0"
    , "while let Some(v) = cur {"
    , "  cur = if v < 3000 { Some(v + 1) } else { None }"
    , "  if v % 5 == 0 {"
    , "    skipped = skipped + 1"
    , "    continue"
    , "  }"
    , "  if v == 2900 { break }"
    , "  var inner: Option[Int] = Some(v % 4)"
    , "  while let Some(k) = inner {"
    , "    t = t + k"
    , "    inner = if k > 0 { Some(k - 1) } else { None }"
    , "  }"
    , "}"
    ]
  , "(t, skipped, cur)"
  )

-- | Tuples built, pushed, overwritten by index, iterated and read by position.
tuples :: Program
tuples =
  ( []
  , [ "var es: Array[(Int, Int, Bool)] = []"
    , "var i = 0"
    , "while i < 2000 {"
    , "  es = es.push((i, i % 7, i % 3 == 0))"
    , "  i = i + 1"
    , "}"
    , "var k = 0"
    , "while k < 2000 {"
    , "  if k % 5 == 0 { es[k] = (es[k][1], k, false) }"
    , "  k = k + 3"
    , "}"
    , "var t = 0"
    , "var flagged = 0"
    , "for e in es {"
    , "  t = t + e[0] * 2 + e[1]"
    , "  if e[2] { flagged = flagged + 1 }"
    , "}"
    , "var pair = (1, 2)"
    , "var j = 0"
    , "while j < 100 {"
    , "  pair = (pair[1], pair[0] + pair[1] % 1000)"
    , "  j = j + 1"
    , "}"
    ]
  , "(t, flagged, pair, es[10], es.length())"
  )

{-| Strings joined in a loop, including two names that share a prefix and
    then grow apart, so growing one in place must never show in the other. -}
strings :: Program
strings =
  ( []
  , [ "var s = \"\""
    , "var t = \"\""
    , "var shared = \"ab\""
    , "var i = 0"
    , "while i < 3000 {"
    , "  s = s + \"x\""
    , "  if i % 100 == 0 {"
    , "    t = s"
    , "    s = s + \"y\""
    , "    t = t + \"z\""
    , "  }"
    , "  var other = shared"
    , "  shared = shared + \"c\""
    , "  other = other + \"d\""
    , "  if other == shared { i = i + 1000000 }"
    , "  s = s + \"\""
    , "  i = i + 1"
    , "}"
    ]
  , "(s.length(), t, shared.length(), s == t)"
  )

{-| Functions that call themselves: answers of each kind, calls nested in
    arguments, loops and early returns inside, an array read through every
    frame, recursion past the call depth limit, and a fault deep inside. -}
recursions :: [Program]
recursions =
  [ called ["fn fib(n: Int) -> Int {", "  if n < 2 { return n }", "  fib(n - 1) + fib(n - 2)", "}"] "fib(20)"
  , called ["fn ack(m: Int, n: Int) -> Int {", "  if m == 0 { return n + 1 }", "  if n == 0 { return ack(m - 1, 1) }", "  ack(m - 1, ack(m, n - 1))", "}"] "ack(2, 3)"
  , called ["fn half(x: Float, d: Int) -> Float {", "  if d == 0 { x } else { half(x / 2.0, d - 1) + 1.0 }", "}"] "half(10.0, 6)"
  , called ["fn even(n: Int) -> Bool {", "  if n == 0 { true } else { !even(n - 1) }", "}"] "even(301)"
  , called ["fn word(n: Int) -> Str {", "  if n == 0 { return \"\" }", "  word(n - 1) + \"ab\"", "}"] "word(40)"
  , called
      [ "fn loops(n: Int) -> Int {"
      , "  if n <= 0 { return 0 }"
      , "  var t = 0"
      , "  for k in 0..n { if k % 3 == 0 { continue }", "    t = t + k }"
      , "  t + loops(n - 2)"
      , "}"
      ]
      "loops(60)"
  , called
      [ "fn total(xs: Array[Int], i: Int) -> Int {"
      , "  if i >= xs.length() { return 0 }"
      , "  xs[i] + total(xs, i + 1)"
      , "}"
      ]
      "total([3, 1, 4, 1, 5, 9, 2, 6], 0)"
  , called ["fn deep(n: Int) -> Int {", "  if n == 0 { 0 } else { 1 + deep(n - 1) }", "}"] "deep(3000)"
  , called ["fn deep(n: Int) -> Int {", "  if n == 0 { 0 } else { 1 + deep(n - 1) }", "}"] "deep(9000)"
  , called ["fn grow(n: Int) -> Int {", "  if n == 0 { return 9223372036854775000 }", "  grow(n - 1) + 100", "}"] "grow(20)"
  , called ["fn split(n: Int) -> Int {", "  if n == 0 { return 10 / n }", "  split(n - 1)", "}"] "split(5)"
  ]
 where
  called declarations final = (declarations, [], final)

faults :: [Program]
faults =
  [ ([], ["var x: Int8 = 100", "var i = 0", "while i < 10 { x = x + 10", "  i = i + 1 }"], "x")
  , ([], ["var x: UInt32 = 3", "var i = 0", "while i < 10 { x = x - 1", "  i = i + 1 }"], "x")
  , ([], ["var x: Int32 = 1", "var n = 0", "while n < 40 { x = x << n", "  n = n + 8 }"], "x")
  , ([], ["var x = 1", "var n = 3", "while n > -5 { x = x << n", "  n = n - 2 }"], "x")
  , ([], ["var x: UInt64 = 18446744073709551000", "var i = 0", "while i < 10 { x = x + 100", "  i = i + 1 }"], "x")
  , ([], ["var x: Int16 = 30000", "var i = 0", "while i < 10 { x = x * 2", "  i = i + 1 }"], "x")
  , ([], ["var a: Array[Int] = []", "var i = 0", "while i < 10 { a = a.push(i)", "  i = i + 1 }", "var t = 0", "var j = 0", "while j < 20 { t = t + a[j]", "  j = j + 1 }"], "t")
  , ([], ["var x: Int8 = 1", "var d: Int8 = 3", "while d > -2 { x = 100 / d", "  d = d - 1 }"], "x")
  ]
