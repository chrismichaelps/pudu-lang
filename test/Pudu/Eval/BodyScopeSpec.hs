{-| @Test.Eval.BodyScopeSpec — a body lowered in place reads names where it was
    declared, so a loop answers the same with the register VMs on and off. -}
module Pudu.Eval.BodyScopeSpec (bodyScopeProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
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

-- | The program's answer from `total`, with the VMs off and on.
answers :: Text -> [Text] -> IO Property
answers expected = checked (\results -> conjoin [result === expected | result <- results])

-- | The program fails, with one diagnostic whether the VMs are off or on.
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
      results <- mapM (run parsed) ["off", "on"]
      pure (counterexample (show (programDiagnostics program)) (judge (map shown results)))
