{-| @Test.Eval.BodyScopeSpec — a body lowered in place reads names where it was
    declared, so a loop answers the same with the register VMs on and off. -}
module Pudu.Eval.BodyScopeSpec (bodyScopeProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Control.Exception (finally)
import System.Environment (lookupEnv, setEnv, unsetEnv)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

import Pudu.Compiler (CompileResult (..))
import Pudu.Compiler.Program
  (ProgramResult (..), compileProgram, programDependencies, programFolded, programIntegerKinds, rootCompileResult)
import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Program (evaluateProgramEntryFolded)
import Pudu.Eval.Render (renderValue)
import Pudu.Eval.VmCoverageSpec (withVm)

bodyScopeProperties :: [(String, IO Property)]
bodyScopeProperties =
  [ ("body scope: a loop runs an imported function with its own module's helper", answers "303"
      [ "fn total() -> Int {"
      , "  var i = 0"
      , "  var acc = 0"
      , "  while i < 3 {"
      , "    acc = acc + viaHelper(0) + helper(0)"
      , "    i = i + 1"
      , "  }"
      , "  acc"
      , "}" ])
  , ("body scope: the same holds where the loop works on floats", answers "303.0"
      [ "fn total() -> Float {"
      , "  var i = 0"
      , "  var acc = 0.0"
      , "  while i < 3 {"
      , "    acc = acc + viaScaled(0.0) + scaled(0.0)"
      , "    i = i + 1"
      , "  }"
      , "  acc"
      , "}" ])
  , ("body scope: an imported function that calls itself uses its own module's helper", answers "4.0"
      [ "fn total() -> Float = climb(4.0)" ])
  , ("body scope: a call sharing the planned function's name runs the body it names", answers "13.0"
      [ "fn walk(x: Float) -> Float {"
      , "  if x <= 0.0 { 10.0 } else { stepped(x) + walk(x - 1.0) }"
      , "}"
      , "fn total() -> Float = walk(3.0)" ])
  , ("body scope: closures sharing a body keep the functions they captured", answers "303"
      [ "fn wrap(inner: fn(Int) -> Int) -> fn(Int) -> Int {"
      , "  fn(x) => inner(x)"
      , "}"
      , "fn low(x: Int) -> Int = x + 1"
      , "fn sum(f: fn(Int) -> Int) -> Int {"
      , "  var i = 0"
      , "  var acc = 0"
      , "  while i < 3 {"
      , "    acc = acc + f(0)"
      , "    i = i + 1"
      , "  }"
      , "  acc"
      , "}"
      , "fn total() -> Int = sum(wrap(low)) + sum(wrap(helper))" ])
  , ("body scope: a method runs with the helpers of the module that wrote it", answers "306"
      [ "fn total() -> Int {"
      , "  let held = Far.Held { base: 1 }"
      , "  var i = 0"
      , "  var acc = 0"
      , "  while i < 3 {"
      , "    acc = acc + held.raised() + helper(0)"
      , "    i = i + 1"
      , "  }"
      , "  acc"
      , "}" ])
  , ("body scope: a call and a constant written after a module's name", answers "[327, 0]" $
      looping "acc = acc + Far.viaHelper(0) + Far.STEP + helper(0)")
  , ("body scope: a value whose name is capitalized keeps its own members", answers "[9, 0]" $
      "const TABLE: Array[Int] = [1, 2, 3]" : looping "acc = acc + TABLE.length()")
  , ("body scope: a failure behind a module's name is the callee's", failsAlike $
      looping "acc = acc + Far.divided(i - 1)")
  , ("body scope: bindings a loop or a pattern makes last one turn", answers "\"a1b2 7 15 9 -1 [3, 6, 9]\""
      [ "fn pairs(all: Array[(Str, Int)]) -> Str {"
      , "  var out = \"\""
      , "  for (name, count) in all {"
      , "    let (a, b) = (count, name)"
      , "    out = out + b + a.toText()"
      , "  }"
      , "  out"
      , "}"
      , "fn nested(rows: Array[Array[Int]]) -> Int {"
      , "  var t = 0"
      , "  for row in rows { for v in row {"
      , "    if v == 3 { continue }"
      , "    t = t + v } }"
      , "  t"
      , "}"
      , "fn drain(start: Int) -> Int {"
      , "  var left: Option[Int] = Some(start)"
      , "  var seen = 0"
      , "  while let Some(n) = left {"
      , "    seen = seen + n"
      , "    left = if n > 1 { Some(n - 1) } else { None }"
      , "  }"
      , "  loop {"
      , "    seen = seen + 1"
      , "    if seen % 5 == 0 { break }"
      , "  }"
      , "  seen"
      , "}"
      , "fn first(all: Array[Int]) -> Int {"
      , "  for v in all { if v > 2 { return v * 3 } }"
      , "  -1"
      , "}"
      , "fn kept(all: Array[Int]) -> Array[Int] {"
      , "  var held: Array[fn() -> Int] = []"
      , "  for v in all {"
      , "    let w = v * 2"
      , "    held = held.push(fn() -> Int { v + w })"
      , "  }"
      , "  held.map(fn(f: fn() -> Int) -> Int { f() })"
      , "}"
      , "fn total() -> Str {"
      , "  let text = pairs([(\"a\", 1), (\"b\", 2)])"
      , "  \"{text} {nested([[1, 2], [3, 4]])} {drain(4)} {first([1, 2, 3])} {first([])} {show(kept([1, 2, 3]))}\""
      , "}" ])
  , ("body scope: calls enter with witnesses, defaults, borrows and early answers", answers "\"6 6 3 Ok(5) Err(1) 14 6 303\""
      [ "trait Named {"
      , "  fn name(self: &Self) -> Str"
      , "  fn twice(self: &Self) -> Str { self.name() + self.name() }"
      , "}"
      , "type Dog = { tag: Str }"
      , "impl Named for Dog { fn name(self: &Self) -> Str { self.tag } }"
      , "impl Named for Int { fn name(self: &Self) -> Str { \"int\" } }"
      , "fn sized[T: Named](value: &T) -> Int { value.twice().length() }"
      , "fn bump(n: &mut Int) -> () { *n = *n + 1 }"
      , "fn tried(flag: Bool) -> Result[Int, Int] {"
      , "  let v = if flag { Ok(4) } else { Err(1) }?"
      , "  Ok(v + 1)"
      , "}"
      , "fn scaledBy(a: Int, b: Int = 7) -> Int { a * b }"
      , "fn applied(f: fn(Int) -> Int) -> Int {"
      , "  let viaHelper = f"
      , "  viaHelper(3) + helper(100)"
      , "}"
      , "fn total() -> Str {"
      , "  var n = 1"
      , "  bump(&mut n)"
      , "  bump(&mut n)"
      , "  let dog = Dog { tag: \"rex\" }"
      , "  \"{sized(&dog)} {sized(&5)} {n} {show(tried(true))} {show(tried(false))} {scaledBy(2)} {scaledBy(2, 3)} {applied(helper)}\""
      , "}" ])
  , ("body scope: a binding whose pattern does not match fails alike", failsAlike
      [ "fn total() -> Int {"
      , "  let [a, b] = [1, 2, 3].slice(0, 1)"
      , "  a + b"
      , "}" ])
  ]
 where
  looping turn =
    [ "fn total() -> Array[Int] {"
    , "  var i = 0"
    , "  var acc = 0"
    , "  while i < 3 {"
    , "    " <> turn
    , "    i = i + 1"
    , "  }"
    , "  [acc, 0]"
    , "}" ]

other :: Text
other = Text.unlines
  [ "module Other"
  , "fn helper(x: Int) -> Int = x + 1"
  , "export fn viaHelper(x: Int) -> Int = helper(x)"
  , "fn scaled(x: Float) -> Float = x + 1.0"
  , "export fn viaScaled(x: Float) -> Float = scaled(x)"
  , "export fn climb(x: Float) -> Float {"
  , "  if x <= 0.0 { 0.0 } else { scaled(0.0) + climb(x - 1.0) }"
  , "}"
  , "fn walk(x: Float) -> Float = 1.0"
  , "export fn stepped(x: Float) -> Float = walk(x)"
  , "export const STEP: Int = 8"
  , "export fn divided(x: Int) -> Int = 10 / x"
  , "export type Held = { base: Int }"
  , "export trait Raised { fn raised(self: &Self) -> Int }"
  , "impl Raised for Held {"
  , "  fn raised(self: &Self) -> Int { helper(self.base) }"
  , "}"
  ]

-- | The program's answer from `total`, with the VMs off and on and with bodies
-- walked rather than compiled.
answers :: Text -> [Text] -> IO Property
answers expected = checked (\results -> conjoin [result === expected | result <- results])

-- | The program fails, with one diagnostic in every mode.
failsAlike :: [Text] -> IO Property
failsAlike = checked $ \results ->
  conjoin [counterexample (show results) ("E7" `Text.isInfixOf` result && result == head' results) | result <- results]
 where
  head' = foldr const ""

checked :: ([Text] -> Property) -> [Text] -> IO Property
checked judge declarations = withSystemTempDirectory "pudu-body-scope" $ \root -> do
  let path = root </> "Main.pudu"
  TextIO.writeFile (root </> "Other.pudu") other
  TextIO.writeFile path $ Text.unlines
    ( [ "module Main"
      , "import Other as Far"
      , "import Other {viaHelper, viaScaled, climb, stepped}"
      , "fn helper(x: Int) -> Int = x + 100"
      , "fn scaled(x: Float) -> Float = x + 100.0" ]
      <> declarations )
  program <- compileProgram path
  let run parsed mode = withVm mode $
        evaluateProgramEntryFolded (programFolded program) (programIntegerKinds program)
          (programDependencies program) "total" parsed
      shown outcome = maybe (Text.pack (show (outcomeDiagnostics outcome))) renderValue (outcomeValue outcome)
  case rootCompileResult program >>= compileModule of
    Nothing -> pure (counterexample (show (programDiagnostics program)) False)
    Just parsed -> do
      results <- (<>) <$> mapM (run parsed) ["off", "on"] <*> inMode "tree" (mapM (run parsed) ["off"])
      pure (counterexample (show (programDiagnostics program)) (judge (map shown results)))

inMode :: String -> IO a -> IO a
inMode mode action = do
  previous <- lookupEnv "PUDU_EVAL"
  setEnv "PUDU_EVAL" mode
  action `finally` maybe (unsetEnv "PUDU_EVAL") (setEnv "PUDU_EVAL") previous
