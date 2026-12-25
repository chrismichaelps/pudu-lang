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
  ]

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
  ]

-- | The program's answer from `total`, with the VMs off and on.
answers :: Text -> [Text] -> IO Property
answers expected declarations = withSystemTempDirectory "pudu-body-scope" $ \root -> do
  let path = root </> "Main.pudu"
  TextIO.writeFile (root </> "Other.pudu") other
  TextIO.writeFile path $ Text.unlines
    ( [ "module Main"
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
      pure (counterexample (show (programDiagnostics program)) (conjoin [shown result === expected | result <- results]))
