{-| @Test.Cli.JudgeSpec — files are worked on several at once and answered in order. -}
module Pudu.Cli.JudgeSpec (judgeProperties) where

import Control.Concurrent (threadDelay)
import Control.Exception (IOException, try)
import Data.IORef (atomicModifyIORef', newIORef, readIORef)
import qualified Data.Text.IO as TextIO
import Pudu.Cli.Judge (judgeFiles)
import Pudu.Compiler.Cache (disabledCache, openProductCacheAt)
import Pudu.Compiler.Program (compileProgramCached)
import Pudu.Compiler.Verdict (openVerdictsWith, recordClean)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

judgeProperties :: [(String, IO Property)]
judgeProperties =
  [ ("judged files are answered in order and clean ones are not worked on", testOrder)
  , ("a failure while judging one file reaches the command", testFailure)
  ]

testOrder :: IO Property
testOrder = withSystemTempDirectory "pudu-judge" $ \root -> do
  cache <- openProductCacheAt (root </> "cache")
  let clean = root </> "Main.pudu"
  TextIO.writeFile clean "module Main\nfn main() -> Int { 0 }\n"
  program <- compileProgramCached cache clean
  verdicts <- openVerdictsWith cache
  recordClean verdicts "check" clean program
  worked <- newIORef (0 :: Int)
  let paths = ["a", clean, "bb", "ccc", "dddd"]
  answers <- judgeFiles verdicts "check" paths
    (\path -> do
      threadDelay (20000 `div` length path)
      atomicModifyIORef' worked (\count -> (count + 1, ()))
      pure (length path))
    (\path answer -> pure (path, answer))
  count <- readIORef worked
  pure $ conjoin
    [ counterexample "in the order given" (answers === zip paths [Just 1, Nothing, Just 2, Just 3, Just 4])
    , counterexample "a clean file is left alone" (count === 4)
    ]

testFailure :: IO Property
testFailure = do
  verdicts <- openVerdictsWith disabledCache
  presented <- newIORef []
  outcome <- try (judgeFiles verdicts "check" ["a", "b", "c"]
    (\path -> if path == "b" then ioError (userError "stopped") else pure path)
    (\path _ -> atomicModifyIORef' presented (\earlier -> (path : earlier, ()))))
  before <- readIORef presented
  pure $ conjoin
    [ counterexample "the failure is not swallowed" (either (const True) (const False) (outcome :: Either IOException [()]) === True)
    , counterexample "the files before it were presented" (before === ["a"])
    ]
