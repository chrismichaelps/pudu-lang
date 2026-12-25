{-| @Test.Eval.CallTraceSpec — a failure names the calls it passed through -}
module Pudu.Eval.CallTraceSpec (callTraceProperties) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Compiler (CompileResult (..))
import Pudu.Compiler.Program (compileProgram, programDependencies, programDiagnostics, programFolded, programIntegerKinds, programSources, rootCompileResult)
import Pudu.Diagnostic (diagnosticCalls)
import Pudu.Diagnostic.Calls (renderCalls, renderPlace)
import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Program (evaluateProgramEntryPlaced)
import Pudu.Eval.Value (Value (..))
import Pudu.Source (Source, SourceName, sourceName)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

callTraceProperties :: [(String, IO Property)]
callTraceProperties =
  [ ("a failure lists the calls it passed through", testNested)
  , ("a failure in a method or a literal names it", testNamed)
  , ("a recursion that never ends lists its two ends", testBounded)
  , ("a failure in the entry lists no calls", testEntry)
  , ("a contained failure answers its place", testContained)
  ]

{-| The lines a program's failure lists, each without its directory, and how
    many calls were left out of it. -}
listed :: [Text] -> IO (Maybe [Text], Int)
listed body = ran body $ \sources short outcome -> case outcomeDiagnostics outcome of
  [failure] ->
    let (_, omitted, _) = diagnosticCalls failure
     in (map short . drop 1 . Text.lines <$> renderCalls sources failure, omitted)
  _ -> (Just ["the program did not fail"], 0)

{-| Run a program and read its outcome, given its sources and a line without
    the directory it was written in or the spaces that align it. -}
ran :: [Text] -> (Map.Map SourceName Source -> (Text -> Text) -> EvalOutcome -> a) -> IO a
ran body answer = withSystemTempDirectory "pudu-calls" $ \root -> do
  let path = root </> "Main.pudu"
      short line = Text.unwords (Text.words (Text.replace (Text.pack root <> "/") "" line))
  TextIO.writeFile path (Text.unlines ("module Main" : "" : body))
  program <- compileProgram path
  let sources = Map.fromList [(sourceName source, source) | source <- programSources program]
  outcome <- case rootCompileResult program >>= compileModule of
    Nothing -> pure EvalOutcome{outcomeValue = Nothing, outcomeDiagnostics = programDiagnostics program}
    Just parsed -> evaluateProgramEntryPlaced (renderPlace sources) (programFolded program)
      (programIntegerKinds program) (programDependencies program) "main" parsed
  pure (answer sources short outcome)

testNested :: IO Property
testNested = do
  (found, omitted) <- listed
    [ "fn share(whole: Int, parts: Int) -> Int { whole / parts }"
    , "fn total(parts: &Array[Int]) -> Int {"
    , "  var sum = 0"
    , "  for part in parts { sum = sum + share(12, part) }"
    , "  sum"
    , "}"
    , "fn main() -> Int { total(&[3, 0]) }"
    ]
  pure (conjoin [found === Just ["share Main.pudu:3:43", "total Main.pudu:6:35", "main Main.pudu:9:20"], omitted === 0])

testNamed :: IO Property
testNamed = do
  (found, _) <- listed
    [ "type Jar = { held: Int }"
    , "trait Splits { fn split(self: &Self, ways: Int) -> Int }"
    , "impl Splits for Jar { fn split(self: &Self, ways: Int) -> Int { self.held / ways } }"
    , "fn main() -> Int {"
    , "  let jar = Jar{held: 4}"
    , "  let each = [1, 0].map(fn(ways: Int) -> Int { jar.split(ways) })"
    , "  each[0]"
    , "}"
    ]
  pure (counterexample (show found) (fmap (map (Text.takeWhile (/= ' '))) found === Just ["split", "<fn>", "main"]))

testBounded :: IO Property
testBounded = do
  (found, omitted) <- listed
    [ "fn down(steps: &Array[Int]) -> Int { 1 + down(steps) }"
    , "fn main() -> Int { down(&[1]) }"
    ]
  let shown = maybe [] id found
  pure $ conjoin
    [ counterexample "a bounded list" (length shown === 33)
    , counterexample "the entry is last" (map (Text.takeWhile (/= ' ')) (drop 32 shown) === ["main"])
    , counterexample "the rest are counted" (omitted > 1000)
    ]

testEntry :: IO Property
testEntry = do
  (found, _) <- listed ["fn main() -> Int { let none = 0", "  1 / none }"]
  pure (found === Nothing)

testContained :: IO Property
testContained = do
  found <- ran
    [ "fn share(whole: Int, parts: Int) -> Int { whole / parts }"
    , "fn main() -> Str {"
    , "  let none = 0"
    , "  match attemptTracedAction(fn() -> () { let _ = display(share(3, none)) }) {"
    , "    case Err(said) => said[0] + \"\\n\" + said[1]"
    , "    case Ok(_) => \"finished\""
    , "  }"
    , "}"
    ]
    (\_ short outcome -> case outcomeValue outcome of
      Just (StrValue said) -> map short (Text.lines said)
      _ -> ["the program answered no text"])
  pure (found ===
    [ "division by zero", "--> Main.pudu:3:43", "= calls, innermost first:"
    , "share Main.pudu:3:43", "<fn> Main.pudu:6:58" ])
