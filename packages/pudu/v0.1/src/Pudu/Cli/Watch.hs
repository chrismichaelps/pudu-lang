{-| @Program.Cli.Watch — run a program again whenever its sources change. -}
module Pudu.Cli.Watch (WatchPlan (..), ordinaryWatch, watchOptions, watchProgram) where

import Control.Concurrent (threadDelay)
import Control.Exception (IOException, bracket, try)
import Control.Monad (filterM, unless)
import Data.List (isSuffixOf, sort)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, isJust)
import qualified Data.Set as Set
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Data.Time.Clock (UTCTime)
import Pudu.Cli.Terminate (interruptOnTerminate)
import System.Directory
import System.Environment (getEnvironment, getExecutablePath)
import System.Exit (ExitCode, exitFailure)
import System.FilePath (takeDirectory, takeExtension, takeFileName, (</>))
import System.IO
import System.Process

{-| What to run and watch, and how closely. -}
data WatchPlan = WatchPlan
  { watchAlso :: ![FilePath]
  -- ^ Paths watched whole beside the program's own sources.
  , watchPath :: !FilePath
  , watchCarried :: ![String]
  -- ^ The program's own arguments.
  , watchBindings :: ![(String, String)]
  -- ^ What the program's environment says besides the watcher's own names.
  , watchLook :: !Int
  -- ^ Microseconds between looks at the sources.
  , watchSettle :: !Int
  -- ^ Microseconds the sources must stay still before the program starts.
  , watchAgain :: !(Maybe ExitCode)
  -- ^ The ending that starts the program again with no change.
  }

{-| `pudu run --watch`: looks often enough that a save feels answered, and
    seldom enough that the loop does not spin. -}
ordinaryWatch :: [FilePath] -> FilePath -> [String] -> WatchPlan
ordinaryWatch also path carried = WatchPlan
  { watchAlso = also
  , watchPath = path
  , watchCarried = carried
  , watchBindings = []
  , watchLook = 250000
  , watchSettle = 100000
  , watchAgain = Nothing
  }

{-| Run a program, and run it again whenever a source under it changes.

    The loop somebody writing a service actually wants: change a file, see the
    change. Without it every edit costs a stop, a scroll back for the command,
    and a start, which is small enough to tolerate and frequent enough to
    dominate an afternoon.

    The program runs as a separate process rather than on another thread of
    this one. A service holds a socket, and the operating system is the only
    thing that reliably lets go of one — a cancelled thread leaves the port
    bound for long enough that the next start fails, and the failure looks like
    a mistake in the program rather than in the reloading. Restarting a process
    costs milliseconds and cannot leak a listener.

    Every `.pudu` file under the program's own directory is watched rather than
    only the ones it imports. Watching the import graph would miss the file
    that is about to be imported: a new module is invisible until something
    imports it, and the edit that adds the import is the one a reader most
    expects to see picked up.

    A program that stops on its own is not restarted, and the watch continues.
    That is what makes the loop usable while a program is still crashing at
    start-up: the failure is on screen, the fix is a save away, and nothing had
    to be typed in between.

    A program reads more than its source — a site its pages, its data, its
    styles — and a change to any of those is one its author expects to see as
    well. Each `--also` path is watched whole, every file in it whatever its
    kind, so the program starts again for those too.

    The program is told it is being watched, and what the watch saw: `PUDU_WATCH`
    counts its starts from 1, and `PUDU_WATCH_CHANGED` names the files that
    changed before this start, one per line. A service can answer a browser
    with that — reload when the count moves, or swap in only a stylesheet when
    a stylesheet is all that changed — with nothing to configure. -}
watchProgram :: WatchPlan -> IO ()
watchProgram plan = do
  also <- mapM makeAbsolute (watchAlso plan)
  watchAbsolute plan {watchAlso = also}

watchAbsolute :: WatchPlan -> IO ()
watchAbsolute plan = do
  -- Stopped by a supervisor rather than by Ctrl-C, the program it started
  -- must stop too, or it keeps the port the next start needs.
  interruptOnTerminate
  present <- doesFileExist path
  unless present $ do
    hPutStrLn stderr ("pudu run: cannot read " <> path)
    exitFailure
  missing <- filterM (fmap not . doesPathExist) also
  unless (null missing) $ do
    hPutStrLn stderr ("pudu run: cannot watch " <> unwords missing <> "; there is nothing there")
    exitFailure
  self <- getExecutablePath
  root <- watchedRoot path
  -- What this loop says is worth nothing late. Its output is a handful of
  -- short lines between a save and a restart, and held in a buffer they
  -- arrive after the thing they were meant to announce.
  hSetBuffering stdout LineBuffering
  TextIO.putStrLn (Text.pack ("watching " <> unwords (root : also)))
  stamps <- watchedStamps root also
  follow self root (1 :: Int) [] stamps
 where
  also = watchAlso plan
  path = watchPath plan
  follow self root generation changed stamps = do
    settled <- bracket
      (startWatched self plan generation changed)
      stopWatched
      (awaitChange root stamps)
    follow self root (generation + 1) (changedNames stamps settled) settled

  awaitChange root stamps running = do
    threadDelay (watchLook plan)
    ended <- getProcessExitCode running
    fresh <- watchedStamps root also
    if fresh == stamps
      then if isJust ended && ended == watchAgain plan then pure stamps else awaitChange root stamps running
      else do
        settled <- settle root fresh
        if settled == stamps
          then awaitChange root stamps running
          else do
            TextIO.putStrLn (Text.pack (changedLine (changedNames stamps settled)))
            pure settled

  settle root previous = do
    threadDelay (watchSettle plan)
    current <- watchedStamps root also
    if current == previous then pure current else settle root current

{-| The `--also` paths before the program's path, the path, and what follows
    it, which is the program's. -}
watchOptions :: [FilePath] -> [String] -> Either String ([FilePath], FilePath, [String])
watchOptions also arguments = case arguments of
  "--also" : watched : rest -> watchOptions (also <> [watched]) rest
  ["--also"] -> Left "--also needs a path to watch"
  path : carried -> Right (also, path, carried)
  [] -> Left "--watch needs the program to run"

{-| The sources under `root` and every file under each `--also` path. -}
watchedStamps :: FilePath -> [FilePath] -> IO [(FilePath, (UTCTime, Integer))]
watchedStamps root also = do
  sources <- sourceStamps root
  others <- mapM (fileStamps (const True)) also
  pure (Map.toAscList (Map.fromList (sources <> concat others)))

stopWatched :: ProcessHandle -> IO ()
stopWatched running = do
  stopped <- getProcessExitCode running
  case stopped of
    Just _ -> pure ()
    Nothing -> do
      terminateProcess running
      _ <- waitForProcess running
      pure ()

{-| Start the program, as this same executable running it without watching,
    told which start this is and what changed before it. -}
startWatched :: FilePath -> WatchPlan -> Int -> [FilePath] -> IO ProcessHandle
startWatched self plan generation changed = do
  inherited <- getEnvironment
  let told = [("PUDU_WATCH", show generation), ("PUDU_WATCH_CHANGED", unlines changed)] <> watchBindings plan
      environment = told <> [binding | binding@(name, _) <- inherited, name `notElem` map fst told]
  (_, _, _, handle) <- createProcess (proc self (["run", watchPath plan] <> watchCarried plan)) {env = Just environment}
  pure handle

{-| What was changed, said by name.

    Named rather than counted, because the useful thing after a restart is
    seeing that the file it noticed is the file that was saved — an editor that
    writes a backup beside the source will otherwise restart a service for
    reasons nobody can see. -}
changedLine :: [FilePath] -> String
changedLine [] = "a source changed, starting again"
changedLine [one] = takeFileName one <> " changed, starting again"
changedLine several =
  show (length several) <> " files changed, starting again"

changedNames :: [(FilePath, (UTCTime, Integer))] -> [(FilePath, (UTCTime, Integer))] -> [FilePath]
changedNames before after =
  Map.keys (Map.differenceWith unchanged (Map.fromList after) (Map.fromList before))
    <> Map.keys (Map.difference (Map.fromList before) (Map.fromList after))
 where
  unchanged current previous = if current == previous then Nothing else Just current

{-| The directory whose sources are watched.

    The project root when the program sits in one, so that a service in `src`
    still notices a change to a module in `test` or to a sibling directory the
    manifest names. The program's own directory otherwise. -}
watchedRoot :: FilePath -> IO FilePath
watchedRoot path = do
  full <- canonicalizePath path
  let here = takeDirectory full
  found <- nearestManifest here
  pure (fromMaybe here found)

{-| The nearest directory at or above this one holding a manifest. -}
nearestManifest :: FilePath -> IO (Maybe FilePath)
nearestManifest directory = do
  present <- doesFileExist (directory </> "pudu.toml")
  if present
    then pure (Just directory)
    else do
      let above = takeDirectory directory
      if above == directory then pure Nothing else nearestManifest above

{-| Every source under a directory, with when it was last written.

    Sorted, so that two readings can be compared directly. Directories whose
    contents are written by tools rather than by people are skipped: watching
    `.pudu` files a build produced would restart the program in response to its
    own output. -}
sourceStamps :: FilePath -> IO [(FilePath, (UTCTime, Integer))]
sourceStamps = fileStamps (\full -> takeExtension full == ".pudu" || takeFileName full == "pudu.toml")

{-| Every file under a path that `wanted` admits, with when it was last written
    and its size; a path that is a file is that file alone. -}
fileStamps :: (FilePath -> Bool) -> FilePath -> IO [(FilePath, (UTCTime, Integer))]
fileStamps wanted top = do
  isFile <- doesFileExist top
  if isFile then stampOf top else sort <$> walk Set.empty top
 where
  walk ancestors directory = do
    resolved <- try (canonicalizePath directory) :: IO (Either IOException FilePath)
    case resolved of
      Left _ -> pure []
      Right canonical
        | Set.member canonical ancestors -> pure []
        | otherwise -> do
            entries <- try (listDirectory directory) :: IO (Either IOException [FilePath])
            case entries of
              Left _ -> pure []
              Right names -> concat <$> mapM (one (Set.insert canonical ancestors) directory) names
  one ancestors directory name
    | ignored name = pure []
    | otherwise = do
        let full = directory </> name
        isDirectory <- doesDirectoryExist full
        if isDirectory
          then walk ancestors full
          else if wanted full then stampOf full else pure []
  stampOf full = do
    stamp <- try ((,) <$> getModificationTime full <*> getFileSize full)
      :: IO (Either IOException (UTCTime, Integer))
    pure (either (const []) (\at -> [(full, at)]) stamp)
  -- Directories whose contents tools write, and an editor's own files: a
  -- restart in answer to the program's output, or to a swap file, is noise.
  ignored name =
    name `elem` [".git", ".pudu", "dist-newstyle", "node_modules", "target", ".vercel", ".DS_Store"]
      || "~" `isSuffixOf` name
      || ".swp" `isSuffixOf` name
