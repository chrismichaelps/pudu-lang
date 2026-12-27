{-| @Cli.TestRun — runs suites, or answers them from an earlier run

    A suite that passed and learned nothing from outside its program answers
    the same until something it is made of changes, so it is answered from its
    verdict ([[Compiler Verdict]]). The packages of a workspace each run in a
    process of their own, several at a time, because a suite may change what is
    one for a process, such as the current directory. -}
module Pudu.Cli.TestRun
  ( SuiteFile (..)
  , TestRequest (..)
  , puduFilesUnder
  , rememberLibrary
  , rememberPass
  , runTests
  , testArguments
  , testFileLine
  , testUsage
  ) where

import Control.Exception (IOException, bracket, try)
import Control.Monad (forM, when)
import Data.List (intercalate, sortOn)
import Data.Maybe (catMaybes)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import GHC.Conc (getNumProcessors)
import Pudu.Cli.WorkspaceTests (testDirectories)
import Pudu.Compiler.Program (ProgramResult)
import Pudu.Compiler.Verdict (Verdicts, answerBefore, openVerdicts, pruneVerdicts, recordAnswer)
import Pudu.Package.Concurrent (inOrderConcurrently)
import System.Directory (doesDirectoryExist, getCurrentDirectory, listDirectory, withCurrentDirectory)
import System.Environment (getExecutablePath, lookupEnv)
import System.Exit (ExitCode (..), exitFailure, exitSuccess)
import System.FilePath (makeRelative, takeExtension, takeFileName, (</>))
import System.IO (hClose, hPutStrLn, hSetEncoding, stderr, utf8)
import System.IO.Temp (withSystemTempDirectory)
import System.Process (CreateProcess (..), StdStream (..), createPipe, createProcess, proc, waitForProcess)
import Text.Read (readMaybe)

data TestRequest = TestRequest
  { requestPaths :: ![FilePath]
  , requestSince :: !(Maybe Text)
  , requestAgain :: !Bool
  -- ^ Run every suite, whatever is remembered.
  , requestJobs :: !(Maybe Int)
  , requestTally :: !(Maybe FilePath)
  -- ^ Set for one package of a larger run: where to leave its count.
  , requestColor :: !Bool
  }

{-| A suite as a run meets it. A named file must be a program; a file found by
    walking a directory may be a library the suites import. -}
data SuiteFile = SuiteFile
  { suitePath :: !FilePath
  , suiteNamed :: !Bool
  , suiteAnswer :: !(Maybe Int)
  -- ^ How many checks held when it last ran, or none for a library.
  }

{-| The suites of one directory. The verdicts that said what is remembered also
    keep what is new, so a project file that changes during the run is noticed. -}
data Suites = Suites
  { _suitesPlace :: !FilePath
  , _suitesVerdicts :: !Verdicts
  , suitesFiles :: ![SuiteFile]
  }

data Tally = Tally
  { suitesPassed :: !Int
  , suitesRun :: !Int
  , checksHeld :: !Int
  , checksBroken :: !Int
  }

instance Semigroup Tally where
  Tally a b c d <> Tally a' b' c' d' = Tally (a + a') (b + b') (c + c') (d + d')

instance Monoid Tally where
  mempty = Tally 0 0 0 0

testUsage :: String
testUsage = "pudu test [path]..., or pudu test [--since <revision>] [--rerun] [--jobs <count>]"

testArguments :: [String] -> Either String TestRequest
testArguments = go (TestRequest [] Nothing False Nothing Nothing False)
 where
  go request arguments = case arguments of
    [] | Just _ <- requestSince request, not (null (requestPaths request)) -> Left "--since chooses the packages itself; name paths or a revision, not both"
       | otherwise -> Right request{requestPaths = reverse (requestPaths request)}
    "--since" : revision : rest -> go request{requestSince = Just (Text.pack revision)} rest
    "--rerun" : rest -> go request{requestAgain = True} rest
    "--jobs" : count : rest
      | Just jobs <- readMaybe count, jobs > 0 -> go request{requestJobs = Just jobs} rest
      | otherwise -> Left ("--jobs needs a count of one or more, not '" <> count <> "'")
    "--tally" : place : rest -> go request{requestTally = Just place} rest
    "--color" : rest -> go request{requestColor = True} rest
    [option] | option `elem` ["--since", "--jobs"] -> Left (option <> " needs a value")
    option@('-' : _ : _) : _ -> Left ("unknown option '" <> option <> "'")
    path : rest -> go request{requestPaths = path : requestPaths request} rest

{-| Run what was asked for and exit with whether all of it passed. `runFile`
    answers whether a suite passed and its count, or nothing for a library. -}
runTests :: Bool -> TestRequest -> (Verdicts -> SuiteFile -> IO (Maybe (Bool, Int))) -> IO ()
runTests colored request runFile = do
  places <- placesFor
  when (null places) $ do
    TextIO.putStrLn "no package of this workspace changed"
    exitSuccess
  here <- getCurrentDirectory
  suites <- forM places $ \place -> withCurrentDirectory place $ do
    files <- sortOn fst <$> discoverTestFiles (requestPaths request)
    verdicts <- openVerdicts
    purpose <- testPurpose
    fmap (Suites place verdicts) $ forM files $ \(path, named) -> do
      known <- answerBefore verdicts purpose path
      pure (SuiteFile path named (if named || requestAgain request then Nothing else known))
  let present = filter (not . null . suitesFiles) suites
  when (null present) $ refuse "no test files found"
  tallies <- case places of
    [_] -> mapM inThisProcess present
    _ -> do
      jobs <- maybe (min packageLimit <$> getNumProcessors) pure (requestJobs request)
      inOrderConcurrently jobs present (packageRun (Text.pack . makeRelative here)) $ \(shown, tally) ->
        tally <$ TextIO.putStr shown
  finish (mconcat tallies)
 where
  placesFor = case requestTally request of
    Just _ -> pure ["."]
    Nothing
      | null (requestPaths request) -> testDirectories (requestSince request) >>= either (refuse . Text.unpack) pure
      | otherwise -> pure ["."]
  inThisProcess (Suites place verdicts files) = withCurrentDirectory place $ do
    ran <- forM files $ \file -> case suiteAnswer file of
      Just held -> do
        TextIO.putStrLn (rememberedLine (suitePath file) held)
        pure (if held == 0 then Nothing else Just (True, held))
      Nothing -> runFile verdicts file
    tallyOf (catMaybes ran) <$ pruneVerdicts verdicts
  packageRun named (Suites place _ files)
    | Just answers <- traverse suiteAnswer files =
        let held = filter (> 0) answers
            line = named place <> "\n" <> Text.pack ("  PASS  " <> plural (length held) "suite" <> ", unchanged") <> "\n"
         in pure (if null held then "" else line, tallyOf [(True, count) | count <- held])
    | otherwise = do
        (output, tally) <- inItsOwnProcess colored request place
        pure (named place <> "\n" <> output, tally)
  finish tally = case requestTally request of
    Just place -> TextIO.writeFile place (Text.pack (unwords (map show [suitesPassed tally, suitesRun tally, checksHeld tally, checksBroken tally])))
    Nothing -> do
      when (suitesRun tally == 0) $ refuse "no test programs found; every file found is a library without main"
      TextIO.putStrLn ""
      TextIO.putStrLn (summaryLine tally)
      if suitesPassed tally == suitesRun tally then exitSuccess else exitFailure

refuse :: String -> IO a
refuse problem = do
  hPutStrLn stderr ("pudu test: " <> problem)
  exitFailure

{-| Each package's process holds whole programs, so this bounds memory. -}
packageLimit :: Int
packageLimit = 8

{-| Test one package and answer all it wrote, in the order it wrote it. One that
    ends without leaving its count has failed. -}
inItsOwnProcess :: Bool -> TestRequest -> FilePath -> IO (Text, Tally)
inItsOwnProcess colored request place = withSystemTempDirectory "pudu-test" $ \scratch -> do
  self <- getExecutablePath
  let count = scratch </> "count"
      arguments = ["test", "--tally", count] <> ["--rerun" | requestAgain request] <> ["--color" | colored]
  (output, code) <- bracket createPipe (\(readEnd, writeEnd) -> hClose readEnd >> hClose writeEnd) $ \(readEnd, writeEnd) -> do
    hSetEncoding readEnd utf8
    (_, _, _, child) <- createProcess (proc self arguments)
      { cwd = Just place, std_in = NoStream, std_out = UseHandle writeEnd, std_err = UseHandle writeEnd, close_fds = True }
    written <- TextIO.hGetContents readEnd
    (written,) <$> waitForProcess child
  left <- try (TextIO.readFile count) :: IO (Either IOException Text)
  pure $ case mapM (readMaybe . Text.unpack) . Text.words <$> left of
    Right (Just [passed, ran, held, broken]) | code == ExitSuccess -> (output, Tally passed ran held broken)
    _ -> (output <> testFileLine place "FAIL" "ended before its tests did" <> "\n", Tally 0 1 0 0)

{-| What a remembered suite was run for. The settings that choose how a program
    is evaluated are part of it, so asking for another evaluator runs it. -}
testPurpose :: IO Text
testPurpose = do
  settings <- mapM lookupEnv ["PUDU_EVAL", "PUDU_VM"]
  pure (Text.intercalate "\0" ("test" : map (maybe "" Text.pack) settings))

{-| Remember a suite that passed and learned nothing from outside. -}
rememberPass :: Verdicts -> FilePath -> Int -> ProgramResult -> IO ()
rememberPass verdicts path held program = do
  purpose <- testPurpose
  recordAnswer verdicts purpose path held program

{-| Remember that a file is a library, which is a matter of its text alone. -}
rememberLibrary :: Verdicts -> FilePath -> ProgramResult -> IO ()
rememberLibrary verdicts path = rememberPass verdicts path 0

rememberedLine :: FilePath -> Int -> Text
rememberedLine path held
  | held == 0 = testFileLine path "SKIP" "a library without main"
  | otherwise = testFileLine path "PASS" (show held <> " held, unchanged")

tallyOf :: [(Bool, Int)] -> Tally
tallyOf results =
  Tally (length (filter fst results)) (length results) (checks True) (checks False)
 where
  checks verdict = sum [count | (held, count) <- results, held == verdict]

{-| A path that names a directory is walked, and one that names a file is taken
    as it stands. With no path these are the files under the directories a
    project may keep its tests in. -}
discoverTestFiles :: [FilePath] -> IO [(FilePath, Bool)]
discoverTestFiles explicit
  | null explicit = map (, False) . concat <$> mapM puduFilesUnder ["test", "tests", "test-fixtures"]
  | otherwise = concat <$> mapM fileOrDirectory explicit
 where
  fileOrDirectory path = do
    isDirectory <- doesDirectoryExist path
    if isDirectory then map (, False) <$> puduFilesUnder path else pure [(path, True)]

{-| Every Pudu file under a directory, and none when it does not exist. -}
puduFilesUnder :: FilePath -> IO [FilePath]
puduFilesUnder root = do
  exists <- doesDirectoryExist root
  if exists then walk root else pure []
 where
  walk directory = do
    entries <- map (directory </>) <$> listDirectory directory
    concat <$> forM entries (\entry -> do
      isDirectory <- doesDirectoryExist entry
      if isDirectory then walk entry else pure [entry | takeExtension entry == ".pudu"])

testFileLine :: FilePath -> String -> String -> Text
testFileLine path status detail =
  Text.pack ("  " <> status <> "  " <> takeFileName path <> "  " <> detail)

{-| The run in one line. A failing suite answers only what did not hold, so
    what held is counted over the suites that passed. -}
summaryLine :: Tally -> Text
summaryLine tally =
  Text.pack (intercalate ", " (concat
    [ [show (suitesPassed tally) <> "/" <> show (suitesRun tally) <> " suites passed"]
    , [show (checksHeld tally) <> " assertions held" | checksHeld tally > 0]
    , [plural (checksBroken tally) "check" <> " did not hold" | checksBroken tally > 0]
    ]))

{-| A count and the word for it, with the ending the count calls for. -}
plural :: Int -> String -> String
plural count word = show count <> " " <> word <> (if count == 1 then "" else "s")
