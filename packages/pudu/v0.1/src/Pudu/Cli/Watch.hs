{-| @Program.Cli.Watch — run a program again whenever its sources change. -}
module Pudu.Cli.Watch
  ( Looked (..)
  , WatchPlan (..)
  , ordinaryWatch
  , watchOptions
  , watchProgram
  ) where

import Control.Concurrent (threadDelay)
import Control.Exception (IOException, bracket, evaluate, try)
import Control.Monad (filterM, unless, when)
import Data.ByteString (ByteString)
import qualified Data.ByteString as ByteString
import Data.IORef (newIORef, readIORef, writeIORef)
import Data.List (isPrefixOf)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (isJust)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding
import qualified Data.Text.IO as TextIO
import Data.Word (Word64)
import GHC.Clock (getMonotonicTimeNSec)
import Pudu.Cli.Terminate (interruptOnTerminate)
import Pudu.Cli.Watch.Stamps (Stamps, changedNames, watchedRoot, watchedStamps)
import Pudu.Eval.Listener (Lender, lenderVariable, nextBorrower, releaseAll, releaseUnclaimed, withLender)
import System.Directory
import System.Environment (getEnvironment, getExecutablePath)
import System.Exit (ExitCode, exitFailure)
import System.FilePath (addTrailingPathSeparator, takeFileName, (</>))
import System.IO
import System.IO.Temp (withSystemTempDirectory)
import System.Mem (performMajorGC)
import System.Process

{-| What the compiler says of the program as it is on disk. -}
data Looked = Looked
  { lookedReads :: !(Map Text ByteString)
  -- ^ Every source the program is made of, with the digest of its text.
  , lookedProblem :: !(Maybe (Text, Text))
  -- ^ Why it cannot run, as a terminal shows it and as plain text.
  }

{-| What to run and watch, and how closely. -}
data WatchPlan = WatchPlan
  { watchAlso :: ![FilePath]
  -- ^ Paths watched whole beside the program's own sources.
  , watchPath :: !FilePath
  , watchCarried :: ![String]
  -- ^ The program's own arguments.
  , watchBindings :: ![(String, String)]
  -- ^ What the program's environment says besides the watcher's own names.
  , watchCheck :: !(FilePath -> IO Looked)
  , watchAgain :: !(Maybe ExitCode)
  -- ^ The ending that starts the program again with no change.
  }

{-| `pudu run --watch`. -}
ordinaryWatch :: (FilePath -> IO Looked) -> [FilePath] -> FilePath -> [String] -> WatchPlan
ordinaryWatch checking also path carried = WatchPlan
  { watchAlso = also
  , watchPath = path
  , watchCarried = carried
  , watchBindings = []
  , watchCheck = checking
  , watchAgain = Nothing
  }

{-| Run a program, and run it again whenever a source it uses changes.

    The program runs as a separate process rather than on another thread of
    this one. A service holds connections and threads, and the operating
    system is the only thing that reliably lets go of them; a process that
    ended cannot leave anything behind.

    A change is compiled here before the program is stopped. A source saved
    with a mistake leaves the running program as it is, and its errors are
    printed and written where the program can read them, so a page it serves
    can show them. While the program runs, a change to a source it does not
    use starts nothing.

    Every `.pudu` file under the project is watched rather than only the ones
    the program imports: a module that is about to be imported is invisible to
    the import graph until the edit that adds the import, and by then it may
    have been saved.

    A program that stops on its own is not restarted until something changes,
    so the loop is usable while a program still crashes as it starts. Any
    watched change will do then: there is no running program to keep.

    A program reads more than its source — a site its pages, its data, its
    styles. Each `--also` path is watched whole, every file in it whatever its
    kind, and a change there always starts the program again.

    The listening sockets the program asks for are opened and kept here, so a
    request sent between two starts waits for the second.

    The program is told it is being watched, and what the watch saw:
    `PUDU_WATCH` counts its starts from 1, `PUDU_WATCH_CHANGED` names the files
    that changed since the start before, one per line, and
    `PUDU_WATCH_PROBLEM` names a file that holds the errors of a source that
    does not compile, and is empty when there are none. -}
watchProgram :: WatchPlan -> IO ()
watchProgram plan = do
  also <- mapM makeAbsolute (watchAlso plan)
  -- Stopped by a supervisor rather than by Ctrl-C, the program it started
  -- must stop too, or it keeps running unseen.
  interruptOnTerminate
  present <- doesFileExist (watchPath plan)
  unless present $ do
    hPutStrLn stderr ("pudu run: cannot read " <> watchPath plan)
    exitFailure
  missing <- filterM (fmap not . doesPathExist) also
  unless (null missing) $ do
    hPutStrLn stderr ("pudu run: cannot watch " <> unwords missing <> "; there is nothing there")
    exitFailure
  self <- getExecutablePath
  root <- watchedRoot (watchPath plan)
  -- What this loop says is worth nothing late. Its output is a handful of
  -- short lines between a save and a restart, and held in a buffer they
  -- arrive after the thing they were meant to announce.
  hSetBuffering stdout LineBuffering
  TextIO.putStrLn (Text.pack ("watching " <> unwords (root : also)))
  withSystemTempDirectory "pudu-watch" $ \directory ->
    withLender (directory </> "listeners") $ \lender -> do
      stamps <- watchedStamps root also
      follow Loop
        { loopPlan = plan {watchAlso = also}
        , loopSelf = self
        , loopRoot = root
        , loopLender = lender
        , loopListeners = directory </> "listeners"
        , loopProblem = directory </> "problem"
        } stamps

{-| What stays the same from one start to the next. -}
data Loop = Loop
  { loopPlan :: !WatchPlan
  , loopSelf :: !FilePath
  , loopRoot :: !FilePath
  , loopLender :: !Lender
  , loopListeners :: !FilePath
  , loopProblem :: !FilePath
  }

{-| What a program is started from. -}
data Next = Next
  { nextStamps :: !Stamps
  , nextReads :: !(Map Text ByteString)
  , nextChanged :: ![FilePath]
  -- ^ What changed since the start before.
  }

follow :: Loop -> Stamps -> IO ()
follow loop = begin
 where
  plan = loopPlan loop
  look = watchedStamps (loopRoot loop) (watchAlso plan)

  {-| Until the program compiles there is nothing to start. -}
  begin stamps = do
    checked <- check loop
    case lookedProblem checked of
      Nothing -> run (1 :: Int) (Next stamps (lookedReads checked) [])
      Just _ -> awaitChange look stamps (pure False) >>= maybe (begin stamps) begin

  run generation next = do
    nextBorrower (loopLender loop)
    started <- getMonotonicTimeNSec
    settled <- newIORef False
    following <- bracket
      (startWatched loop generation (nextChanged next))
      stopWatched
      (attend settled started next {nextChanged = []})
    run (generation + 1) following

  {-| Watch over one running program until another should take its place,
      gathering the changes seen meanwhile for the program that does. -}
  attend settled started next running = do
    let ended = getProcessExitCode running
        attention = do
          tidy settled started
          code <- ended
          when (isJust code) (releaseAll (loopLender loop))
          pure (isJust code && code == watchAgain plan)
    seen <- awaitChange look (nextStamps next) attention
    case seen of
      Nothing -> pure next
      Just stamps -> do
        let names = changedNames (nextStamps next) stamps
            changed = Map.keys (Map.fromList [(name, ()) | name <- nextChanged next <> names])
        checked <- check loop
        stopped <- isJust <$> ended
        let needed = stopped || lookedReads checked /= nextReads next || any always changed
            waiting = attend settled started next {nextStamps = stamps, nextChanged = changed} running
        if isJust (lookedProblem checked) then waiting
          else if needed then do
            TextIO.putStrLn (Text.pack (changedLine changed "starting again"))
            pure (Next stamps (lookedReads checked) changed)
          else do
            TextIO.putStrLn (Text.pack (changedLine names "nothing the program uses"))
            waiting

  {-| A manifest decides more than the text of the sources, and a file under
      an `--also` path is one only the program knows how it uses. -}
  always name =
    takeFileName name == "pudu.toml"
      || any (\path -> name == path || addTrailingPathSeparator path `isPrefixOf` name) (watchAlso plan)

  tidy settled started = do
    done <- readIORef settled
    now <- getMonotonicTimeNSec
    when (not done && now - started > claimNanoseconds) $ do
      writeIORef settled True
      releaseUnclaimed (loopLender loop)

{-| Compile the program as it is now, printing why it cannot run and leaving
    the same where the running program reads it. -}
check :: Loop -> IO Looked
check loop = do
  checked <- watchCheck plan (watchPath plan) >>= evaluate
  mapM_ (TextIO.hPutStrLn stderr . fst) (lookedProblem checked)
  told <- try (writeProblem (maybe "" snd (lookedProblem checked))) :: IO (Either IOException ())
  either (const (pure ())) pure told
  -- The program compiled is not kept, and this process waits from here on.
  performMajorGC
  pure checked
 where
  plan = loopPlan loop
  {-| Renamed into place, so a reader has the whole text or the one before. -}
  writeProblem text = do
    let written = loopProblem loop <> ".next"
    ByteString.writeFile written (Encoding.encodeUtf8 text)
    renameFile written (loopProblem loop)

{-| Look until the files differ and have stayed still, or until the attention
    given between looks answers that waiting is over. -}
awaitChange :: IO Stamps -> Stamps -> IO Bool -> IO (Maybe Stamps)
awaitChange look stamps attention = wait shortestLook
 where
  wait delay = do
    threadDelay delay
    over <- attention
    if over then pure Nothing else do
      before <- getMonotonicTimeNSec
      fresh <- look
      after <- getMonotonicTimeNSec
      if fresh == stamps
        then wait (pace (after - before))
        else do
          settled <- settle fresh
          if settled == stamps then wait delay else pure (Just settled)
  settle previous = do
    threadDelay settleTime
    current <- look
    if current == previous then pure current else settle current

{-| The time between looks: short enough that a save feels answered, and long
    enough that looking takes a twentieth of it, however many files there are. -}
pace :: Word64 -> Int
pace cost = max shortestLook (fromIntegral (cost `div` 1000) * 20)

{-| Microseconds. A save written in several steps is one change once the files
    have stayed still for the second of these. -}
shortestLook, settleTime :: Int
shortestLook = 50000
settleTime = 25000

{-| How long a program has to ask for the addresses the one before it used. -}
claimNanoseconds :: Word64
claimNanoseconds = 10000000000

{-| The `--also` paths before the program's path, the path, and what follows
    it, which is the program's. -}
watchOptions :: [FilePath] -> [String] -> Either String ([FilePath], FilePath, [String])
watchOptions also arguments = case arguments of
  "--also" : watched : rest -> watchOptions (also <> [watched]) rest
  ["--also"] -> Left "--also needs a path to watch"
  path : carried -> Right (also, path, carried)
  [] -> Left "--watch needs the program to run"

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
startWatched :: Loop -> Int -> [FilePath] -> IO ProcessHandle
startWatched loop generation changed = do
  inherited <- getEnvironment
  let plan = loopPlan loop
      told =
        [ ("PUDU_WATCH", show generation)
        , ("PUDU_WATCH_CHANGED", unlines changed)
        , ("PUDU_WATCH_PROBLEM", loopProblem loop)
        , (lenderVariable, loopListeners loop)
        ] <> watchBindings plan
      environment = told <> [binding | binding@(name, _) <- inherited, name `notElem` map fst told]
  (_, _, _, handle) <- createProcess (proc (loopSelf loop) (["run", watchPath plan] <> watchCarried plan)) {env = Just environment}
  pure handle

{-| What was changed, said by name, and what comes of it.

    Named rather than counted, because the useful thing after a restart is
    seeing that the file it noticed is the file that was saved — an editor that
    writes a backup beside the source will otherwise restart a service for
    reasons nobody can see. -}
changedLine :: [FilePath] -> String -> String
changedLine names outcome = case names of
  [] -> "a source changed, " <> outcome
  [one] -> takeFileName one <> " changed, " <> outcome
  several -> show (length several) <> " files changed, " <> outcome
