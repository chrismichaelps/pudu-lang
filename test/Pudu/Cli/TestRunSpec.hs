{-| @Test.Cli.TestRunSpec — how a test run is asked for, and which effects are the same each time. -}
module Pudu.Cli.TestRunSpec (testRunProperties) where

import Data.List (isInfixOf)
import Pudu.Cli.TestRun (TestRequest (..), testArguments)
import Pudu.Eval.Outside (forgetOutside, noteOutside, reachedOutside, repeatable)
import Pudu.Eval.Value (Builtin (..), builtinName)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

testRunProperties :: [(String, IO Property)]
testRunProperties =
  [ ("a test run is read from its arguments", pure testArgumentsRead)
  , ("a test run refuses what it cannot read", pure testArgumentsRefused)
  , ("no effect that asks the machine is repeatable", pure testRepeatable)
  , ("reaching outside is noted until a run is watched again", testNoted)
  ]

testArgumentsRead :: Property
testArgumentsRead = conjoin
  [ read' [] === Right ([], Nothing, False, Nothing)
  , read' ["test", "more"] === Right (["test", "more"], Nothing, False, Nothing)
  , read' ["--since", "dev", "--jobs", "3"] === Right ([], Just "dev", False, Just 3)
  , read' ["--rerun", "test"] === Right (["test"], Nothing, True, Nothing)
  ]
 where
  read' arguments = (\request -> (requestPaths request, requestSince request, requestAgain request, requestJobs request)) <$> testArguments arguments

testArgumentsRefused :: Property
testArgumentsRefused = conjoin
  [ counterexample (unwords arguments) (either (problem `isInfixOf`) (const False) (testArguments arguments) === True)
  | (arguments, problem) <-
      [ (["--jobs", "0"], "one or more")
      , (["--jobs", "many"], "one or more")
      , (["--jobs"], "needs a value")
      , (["--since"], "needs a value")
      , (["--again"], "unknown option")
      , (["--since", "dev", "test"], "not both")
      ]
  ]

testRepeatable :: Property
testRepeatable = conjoin $
  [ counterexample (show (builtinName builtin)) (repeatable builtin === False)
  | builtin <-
      [ ReadLineBuiltin, ReadFileBuiltin, WriteFileBuiltin, FileExistsBuiltin, ArgumentsBuiltin, ExitBuiltin
      , ClockBuiltin, ClockNanosBuiltin, NowBuiltin, ZoneOffsetBuiltin, SecureBytesBuiltin, SleepBuiltin
      , SpawnThreadBuiltin, RunBuiltin, TcpConnectBuiltin, HomeDirectoryBuiltin
      ]
  ] <>
  [ counterexample (show (builtinName builtin)) (repeatable builtin === True)
  | builtin <- [PrintBuiltin, CellGetBuiltin]
  ]

testNoted :: IO Property
testNoted = do
  forgetOutside
  before <- reachedOutside
  noteOutside
  after <- reachedOutside
  forgetOutside
  again <- reachedOutside
  pure ((before, after, again) === (False, True, False))
