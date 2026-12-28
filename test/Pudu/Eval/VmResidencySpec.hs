{-| @Test.Eval.VmResidencySpec — every loop shape in the corpus runs inside a
    register VM. A run is tallied twice, at an iteration count and at twice
    it: no loop entry may run on the boxed kernel or the evaluator, the
    evaluator's own steps may not grow with the count, and the VM's answer
    must be the evaluator's. Shapes that still leave the VM are named in
    `knownGaps` with exactly what they do today; a gap that closes fails until
    its entry is removed, so the list only shrinks. -}
module Pudu.Eval.VmResidencySpec (vmResidencyProperties) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Property, conjoin, counterexample, (.&&.), (=/=), (===))

import Pudu.Compiler (CompileResult (..), runCompile)
import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Program (evaluateProgramTallied)
import Pudu.Eval.Render (renderValue)
import Pudu.Eval.VmCoverageSpec (withVm)
import Pudu.Source (SourceName (SourceName), newSource)

vmResidencyProperties :: [(String, IO Property)]
vmResidencyProperties =
  [("vm residency: every corpus loop runs inside a register VM", residentCorpus)]

-- | A program whose loops repeat `{N}` times.
data Shape = Shape
  { shapeName :: !Text
  , shapeDeclarations :: ![Text]
  , shapeStatements :: ![Text]
  , shapeResult :: !Text
  }

-- | What a shape does today when it does not stay inside the VM.
data Gap = Gap
  { gapVmRuns :: !Bool
  -- ^ Whether any of its loop entries ran on a register VM.
  , gapTiers :: ![Text]
  -- ^ The tiers other than the VMs that its loop entries reach.
  , gapGrows :: !Bool
  -- ^ Whether the evaluator's own steps grow with the iteration count.
  }
  deriving stock (Eq, Show)

-- | How one shape ran: the tiers outside the VMs, step growth, and both answers.
data Residency = Residency
  { vmRuns :: !Bool
  , escapedTiers :: ![Text]
  , stepGrowth :: !Int
  , vmAnswer :: !Text
  , treeAnswer :: !Text
  }

smallCount, largeCount :: Int
smallCount = 200
largeCount = 400

{-| A resident shape runs at least one loop entry or function call on a
    register VM, no loop entry
    elsewhere, and walks no more of the tree at twice the count; anything else
    is a gap, and the gaps observed must be exactly `knownGaps`. Comparing the
    whole map reports every drift in one failure. -}
residentCorpus :: IO Property
residentCorpus = do
  measured <- mapM (\shape -> (shapeName shape,) <$> measure shape) corpus
  let observed = Map.fromList
        [ (name, gap)
        | (name, residency) <- measured
        , let gap = Gap (vmRuns residency) (escapedTiers residency) (stepGrowth residency > 0)
        , gap /= residentGap
        ]
      answers =
        [ counterexample (Text.unpack name <> ": answer with the VM on and off") (vmAnswer r === treeAnswer r)
            .&&. counterexample (Text.unpack name <> ": the program answers a value") (treeAnswer r =/= noValue)
        | (name, r) <- measured
        ]
  pure (conjoin (counterexample "observed gaps" (observed === knownGaps) : answers))

-- | What a shape that stays inside the VM looks like.
residentGap :: Gap
residentGap = Gap True [] False

measure :: Shape -> IO Residency
measure shape = do
  (_, small) <- withVm "on" (tallied shape smallCount)
  (vmOutcome, large) <- withVm "on" (tallied shape largeCount)
  (treeOutcome, _) <- withVm "off" (tallied shape largeCount)
  pure Residency
    { vmRuns = any (\label -> Map.findWithDefault 0 label large > 0) vmLabels
    , escapedTiers = [tier | (label, tier) <- Map.toList escapeLabels, Map.findWithDefault 0 label large > 0]
    , stepGrowth = evaluatorSteps large - evaluatorSteps small
    , vmAnswer = answer vmOutcome
    , treeAnswer = answer treeOutcome
    }
 where
  answer outcome = maybe noValue renderValue (outcomeValue outcome)

-- | The answer of a run that ended in diagnostics instead of a value.
noValue :: Text
noValue = "no value"

-- | The register VM tiers a loop entry or a function call runs on, by the tally they record.
vmLabels :: [Text]
vmLabels = ["loop ran: machine-word vm", "loop ran: tagged vm", "function ran: tagged vm"]

-- | Loop tiers that are not a register VM, by the tally they record.
escapeLabels :: Map.Map Text Text
escapeLabels = Map.fromList
  [ ("loop ran: boxed kernel", "boxed kernel")
  , ("loop ran: evaluator", "evaluator")
  ]

-- | Work the tree walker did itself, leaving out tier and fallback records.
evaluatorSteps :: Map.Map Text Int -> Int
evaluatorSteps counters =
  sum [count | (label, count) <- Map.toList counters, not (any (`Text.isPrefixOf` label) recordPrefixes)]
 where
  recordPrefixes = ["loop ran: ", "vm fallback: "]

tallied :: Shape -> Int -> IO (EvalOutcome, Map.Map Text Int)
tallied shape count = do
  let size = Text.pack (show count)
      buffer = Text.unlines
        ( ["module Eval.Residency"]
            <> shapeDeclarations shape
            <> ["fn __entry() {"]
            <> map (Text.replace "{N}" size) (shapeStatements shape)
            <> [shapeResult shape, "}"]
        )
  source <- newSource (SourceName "residency.pudu") buffer
  result <- runCompile source
  case compileModule result of
    Nothing -> pure (EvalOutcome Nothing (compileDiagnostics result), Map.empty)
    Just parsed -> evaluateProgramTallied (compileIntegerKinds result) [] "__entry" parsed

{-| Shapes that leave the VM today. Each entry is a gap to close; the property
    fails both when a shape's behaviour drifts from its entry and when a
    shape's gap closes while its entry remains. -}
knownGaps :: Map.Map Text Gap
knownGaps = Map.empty

corpus :: [Shape]
corpus =
  [ Shape "integer arithmetic" []
      [ "var x = 27", "var steps = 0", "var i = 0"
      , "while i < {N} {"
      , "  if x % 2 == 0 { x = x / 2 } else { x = 3 * x + 1 }"
      , "  if x == 1 { x = i + 27 }"
      , "  steps = steps + 1"
      , "  i = i + 1"
      , "}"
      ]
      "steps + x"
  , Shape "array push then sum" []
      [ "var a: Array[Int] = []", "for i in 0..{N} { a = a.push(i % 7) }"
      , "var t = 0", "for v in a { t = t + v }"
      ]
      "t"
  , Shape "nested loops over a flat matrix" []
      [ "let n = 8", "var m: Array[Int] = []", "for i in 0..(n * n) { m = m.push(i % 5) }"
      , "var t = 0"
      , "for r in 0..{N} { for i in 0..n { for k in 0..n { t = t + m[i * n + k] * m[k * n + i] + r % 2 } } }"
      ]
      "t"
  , Shape "float accumulation" []
      [ "var z = 0.0", "var acc = 0.0"
      , "for i in 0..{N} {", "  z = z * 0.5 + 0.25", "  acc = acc + z * z", "}"
      ]
      "acc"
  , Shape "stack with push and pop" []
      [ "var st: Array[Int] = [0]", "var seen = 0", "var k = 0"
      , "while k < {N} {"
      , "  let top = st[st.length() - 1]"
      , "  st = st.pop()"
      , "  seen = seen + top"
      , "  st = st.push(top + 1)"
      , "  if k % 3 == 0 { st = st.push(top) }"
      , "  k = k + 1"
      , "}"
      ]
      "(seen, st.length())"
  , Shape "integer-keyed map" []
      [ "var m: Map[Int, Int] = mapOf([])", "for i in 0..{N} { m = m.insert(i % 50, i) }"
      , "var t = 0"
      , "for i in 0..{N} {"
      , "  match m.get(i % 60) {"
      , "    case Some(v) => { t = t + v }"
      , "    case None => { t = t + 1 }"
      , "  }"
      , "}"
      ]
      "t"
  , Shape "record field updates" ["type P = { mut x: Int, mut y: Int }"]
      [ "var p = P{x: 0, y: 0}"
      , "for i in 0..{N} {", "  p.x = p.x + i % 3", "  p.y = p.y - 1", "}"
      ]
      "p.x + p.y"
  , Shape "array write through a helper"
      ["fn setInt(xs: Array[Int], idx: Int, val: Int) -> Array[Int] { xs.remove(idx).insert(idx, val) }"]
      [ "var a: Array[Int] = []", "for i in 0..16 { a = a.push(0) }"
      , "for i in 0..{N} { a = setInt(a, i % 16, a[i % 16] + i) }"
      ]
      "a"
  , Shape "option built and matched with if let" []
      [ "var best: Option[Int] = None", "var t = 0"
      , "for i in 0..{N} {"
      , "  let c = if i % 7 == 3 { Some(i) } else { None }"
      , "  if let Some(v) = c {", "    best = Some(v)", "    t = t + v", "  }"
      , "}"
      ]
      "(t, best)"
  , Shape "closure called in a loop" []
      [ "let f = fn(a: Int) -> Int { a * 2 + 1 }", "var t = 0"
      , "for i in 0..{N} { t = t + f(i) % 11 }"
      ]
      "t"
  , Shape "helper function called in a loop" ["fn sq(a: Int) -> Int { a * a }"]
      ["var t = 0", "for i in 0..{N} { t = t + sq(i % 100) }"]
      "t"
  , Shape "boolean array" []
      [ "var vis: Array[Bool] = []", "for i in 0..{N} { vis = vis.push(i % 3 == 0) }"
      , "var c = 0", "for i in 0..{N} { if vis[i] { c = c + 1 } }"
      ]
      "c"
  , Shape "loop with break and continue" []
      [ "var t = 0", "var i = 0"
      , "loop {", "  i = i + 1", "  if i > {N} { break }", "  if i % 3 == 0 { continue }", "  t = t + i", "}"
      ]
      "t"
  , Shape "recursion around a loop"
      [ "fn rec(n: Int) -> Int {"
      , "  if n <= 0 { return 0 }"
      , "  var t = 0"
      , "  for k in 0..4 { t = t + k }"
      , "  t + rec(n - 1)"
      , "}"
      ]
      ["var n = {N}"]
      "rec(n)"
  , Shape "array of tuples" []
      [ "var es: Array[(Int, Int)] = []", "for i in 0..{N} { es = es.push((i, i % 5)) }"
      , "var t = 0", "for e in es { t = t + e[0] * e[1] }"
      ]
      "t"
  , Shape "arrays swapped through a let" []
      [ "var prev: Array[Int] = [0, 0, 0]", "var cur: Array[Int] = [0, 0, 0]"
      , "for i in 0..{N} {"
      , "  cur[0] = prev[0] + i"
      , "  let t = prev", "  prev = cur", "  cur = t"
      , "}"
      ]
      "prev[0] * 1000000 + cur[0]"
  , Shape "array shared then written" []
      [ "var a: Array[Int] = [0, 0]", "var b: Array[Int] = [0, 0]"
      , "for i in 0..{N} {", "  a[0] = a[0] + 1", "  if i == 3 { b = a }", "}"
      ]
      "a[0] * 1000 + b[0]"
  , Shape "string built in a loop" []
      ["var s = \"\"", "for i in 0..{N} { s = s + \"a\" }"]
      "s.length()"
  , Shape "while let over an option" []
      [ "var cur: Option[Int] = Some(0)", "var t = 0"
      , "while let Some(v) = cur {", "  t = t + v", "  cur = if v < {N} { Some(v + 1) } else { None }", "}"
      ]
      "t"
  , Shape "array of a declared sum matched in a helper"
      [ "type Figure = | Empty | Circle(Int) | Wide(Float)"
      , "fn area(f: &Figure) -> Int {"
      , "  match f { case Figure.Circle(r) => r * 3 case Figure.Wide(_) | Figure.Empty => 1 }"
      , "}"
      ]
      [ "let figures = [Figure.Empty, Figure.Circle(2), Figure.Wide(0.5)]"
      , "var t = 0", "for i in 0..{N} { t = t + area(&figures[i % 3]) }"
      ]
      "t"
  , Shape "constants and captured values in called bodies"
      ["const SCALE: Int = 7", "fn scaled(x: Int) -> Int { x * SCALE }"]
      [ "let k = 3", "let f = fn(x: Int) -> Int { x + k }"
      , "var t = 0", "for i in 0..{N} { t = t + scaled(i) + f(i) }"
      ]
      "t"
  , Shape "map, filter and reduce over scalars" []
      [ "let k = 3", "var xs: Array[Int] = []", "for i in 0..{N} { xs = xs.push(i) }"
      , "let t = xs.map(fn(x: Int) -> Int { x * k }).filter(fn(x: Int) -> Bool { x % 2 == 0 }).reduce(fn(a: Int, x: Int) -> Int { a + x }, 0)"
      ]
      "t"
  , Shape "text built and measured each turn" []
      [ "var t = 0", "for i in 0..{N} { t = t + \"{i}:{i % 2 == 0}\".length() }" ]
      "t"
  , Shape "bytes read by position" []
      [ "let data = \"a,b,c\".toBytes()", "var t = 0", "var i = 0"
      , "while i < {N} {"
      , "  if data.at(i % 7) == Some(44u8) { t = t + 1 }"
      , "  if let Some(b) = data.at(i % 5) { if b != 44u8 { t = t + 2 } }"
      , "  i = i + 1", "}"
      ]
      "t"
  , Shape "a state stepped through a declared sum"
      ["type Light = | Red | Amber | Green"]
      [ "var light = Light.Red", "var t = 0"
      , "for i in 0..{N} {"
      , "  light = match light { case Light.Red => Light.Green case Light.Green => Light.Amber case Light.Amber => Light.Red }"
      , "  if let Light.Red = light { t = t + 1 }", "}"
      ]
      "t"
  ]
