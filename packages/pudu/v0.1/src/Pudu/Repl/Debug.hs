{-| @Repl.Debug.Module — stops a run, and carries out what is asked of it there -}
module Pudu.Repl.Debug
  ( abandonRun
  , addBreakpoint
  , deleteBreakpoint
  , endStopped
  , enterInStopped
  , goOn
  , listBreakpoints
  , showLocals
  , showWhere
  , startWatched
  , stoppedPrompt
  , stopsWanted
  , typeWhereStopped
  , whenFree
  ) where

import Control.Concurrent (forkIO, killThread)
import Control.Concurrent.MVar (MVar, modifyMVar, newEmptyMVar, newMVar, putMVar, takeMVar)
import Control.Exception (SomeException, mask, onException, try)
import Control.Monad.IO.Class (liftIO)
import Data.IORef (IORef, modifyIORef', newIORef, readIORef, writeIORef)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Read as TextRead
import Pudu.Diagnostic (Diagnostic, diagnosticMessage)
import Pudu.Eval.Env (Env, Passage (..), Watch (..))
import Pudu.Eval.Watch (besideStopped, withoutBeside)
import Pudu.Repl.Answer (reportEntry, showTypeBy)
import Pudu.Repl.Context (ReplContext (..), say)
import Pudu.Repl.Options (ReplSettings (..))
import Pudu.Repl.Session (EntryResult, Session, submitWatched)
import Pudu.Repl.Stop
import Pudu.Repl.Stopped
import Pudu.Source (Span)
import System.Console.Haskeline (InputT)

{-| Where a span is, for the text one run was compiled from. -}
type Placing = Span -> Maybe Place

{-| Whether a run may have to stop. No other run is watched, so none pays. -}
stopsWanted :: ReplContext -> IO Bool
stopsWanted context = do
  points <- stopPoints <$> readIORef (contextStops context)
  settings <- readIORef (contextSettings context)
  pure (not (Map.null points) || settingStopOnFailure settings)

{-| Start an entry on a thread of its own, and wait until it stops or ends. -}
startWatched
  :: ReplContext -> Session -> Going -> (IO EntryResult -> IO EntryResult) -> Text
  -> (Either SomeException EntryResult -> InputT IO Session) -> InputT IO Session
startWatched context session going around entry finish = do
  run <- liftIO $ do
    events <- newEmptyMVar
    answers <- newEmptyMVar
    turn <- newMVar going
    failure <- newIORef False
    let watcher placed source texts = pure Watch
          { watchReached = arrived context (placeIn placed source texts) events answers turn failure
          , watchFailed = failed context (placeIn placed source texts) events answers turn failure
          , watchPassages = []
          }
        submit = submitWatched watcher (contextRuntime context) (writeIORef (contextCurrent context)) session entry
    thread <- mask $ \restore -> forkIO (try (restore (around submit)) >>= putMVar events . Ended)
    pure (Run thread events answers Nothing [] finish)
  waitFor context session run

{-| Stop here when a breakpoint is reached or the reader asked to go no
    further, and answer the environment to go on in. One statement stops at a
    time: another thread of the program that reaches one waits its turn. -}
arrived
  :: ReplContext -> Placing -> MVar Event -> MVar (Going, Env) -> MVar Going -> IORef Bool -> [Passage] -> Env -> IO Env
arrived context placing events answers turn failure passages env = do
  writeIORef failure False
  points <- Map.toAscList . stopPoints <$> readIORef (contextStops context)
  modifyMVar turn $ \going -> case current passages placing of
    Just (passage, at, place)
      | Just number <- stopsAt points place passage -> hold (AtBreakpoint number) at place
      | wanted going, not (isStandard place) -> hold Arrived at place
    _ -> pure (going, env)
 where
  wanted going = case going of
    ToBreakpoint -> False
    ToNextStatement -> True
    WithinCalls depth -> length passages <= depth
  hold reason at place = do
    putMVar events (Paused (Pause reason place at (placed passages placing) (besideStopped env) []))
    (next, resumed) <- takeMVar answers
    pure (next, withoutBeside resumed)

{-| Stop at the statement a failure came from, once: the statements around it
    see the same failure on its way out. -}
failed
  :: ReplContext -> Placing -> MVar Event -> MVar (Going, Env) -> MVar Going -> IORef Bool
  -> [Passage] -> Diagnostic -> Env -> IO ()
failed context placing events answers turn failure passages problem env = do
  settings <- readIORef (contextSettings context)
  seen <- readIORef failure
  case current passages placing of
    Just (_, at, place) | settingStopOnFailure settings, not seen, not (isStandard place) -> do
      writeIORef failure True
      modifyMVar turn $ \_ -> do
        putMVar events (Paused (Pause (Failing problem) place at (placed passages placing) (besideStopped env) []))
        (next, _) <- takeMVar answers
        pure (next, ())
    _ -> pure ()

current :: [Passage] -> Placing -> Maybe (Passage, Span, Place)
current passages placing = case passages of
  passage : _ | Just at <- passageAt passage, Just place <- placing at -> Just (passage, at, place)
  _ -> Nothing

placed :: [Passage] -> Placing -> [(Passage, Maybe Place)]
placed passages placing = [(passage, passageAt passage >>= placing) | passage <- passages]

{-| Stepping passes over the standard library; a breakpoint there still stops. -}
isStandard :: Place -> Bool
isStandard = maybe False ("Std." `Text.isPrefixOf`) . placeModule

waitFor :: ReplContext -> Session -> Run -> InputT IO Session
waitFor context session run = do
  event <- liftIO (takeMVar (runEvents run) `onException` (stopThread run >> setRun context Nothing))
  case event of
    Ended outcome -> do
      liftIO (setRun context Nothing)
      runFinish run outcome
    Paused pause -> do
      locals <- liftIO (localsShown session pause)
      liftIO (setRun context (Just run{runPause = Just pause, runLocals = map fst locals}))
      announce pause
      pure session

announce :: Pause -> InputT IO ()
announce pause = do
  case pauseReason pause of
    Failing problem -> say ("failed in " <> here <> ": " <> diagnosticMessage problem)
    AtBreakpoint number -> say ("stopped in " <> here <> ", breakpoint " <> shown number)
    Arrived -> say ("stopped in " <> here)
  say (sourceLine (pausePlace pause))
 where
  here = functionOf pause <> " at " <> locationText (pausePlace pause)

locationText :: Place -> Text
locationText place = placeName place <> ":" <> shown (placeLine place)

sourceLine :: Place -> Text
sourceLine place = "  " <> shown (placeLine place) <> "  " <> placeText place

functionOf :: Pause -> Text
functionOf pause = Text.concat (take 1 (map (passageFunction . fst) (pausePassages pause)))

shown :: Int -> Text
shown = Text.pack . show

setRun :: ReplContext -> Maybe Run -> IO ()
setRun context run = modifyIORef' (contextStops context) (\stops -> stops{stopRun = run})

{-| What the prompt shows before its own text while a run is stopped. -}
stoppedPrompt :: ReplContext -> IO Text
stoppedPrompt context = do
  stopped <- pausedRun context
  pure $ case stopped of
    Just (_, pause) -> "[" <> functionOf pause <> ":" <> shown (placeLine (pausePlace pause)) <> "] "
    Nothing -> ""

pausedRun :: ReplContext -> IO (Maybe (Run, Pause))
pausedRun context = do
  stops <- readIORef (contextStops context)
  pure (stopRun stops >>= \run -> (,) run <$> runPause run)

{-| Do something that evaluates in the session, which a stopped run holds. -}
whenFree :: ReplContext -> Session -> InputT IO Session -> InputT IO Session
whenFree context session action = do
  stopped <- liftIO (pausedRun context)
  case stopped of
    Nothing -> action
    Just (_, pause) ->
      session <$ say ("a run is stopped in " <> functionOf pause <> "; use :continue or :abandon first")

withPause :: ReplContext -> (Run -> Pause -> InputT IO ()) -> InputT IO ()
withPause context action = liftIO (pausedRun context) >>= maybe nothingStopped (uncurry action)

nothingStopped :: InputT IO ()
nothingStopped = say "nothing is stopped; set a place with :break, or start with :step <expression>"

{-| Let a stopped run go on, given how many calls it is inside. -}
goOn :: ReplContext -> Session -> (Int -> Going) -> InputT IO Session
goOn context session going = do
  stopped <- liftIO (pausedRun context)
  case stopped of
    Nothing -> session <$ nothingStopped
    Just (run, pause) -> do
      liftIO (putMVar (runAnswers run) (going (length (pausePassages pause)), pauseEnv pause))
      waitFor context session run

abandonRun :: ReplContext -> InputT IO ()
abandonRun context = withPause context $ \_ pause -> do
  liftIO (endStopped context)
  say ("abandoned the run stopped in " <> functionOf pause)

{-| End a stopped run without letting it go on. The session's values are free
    again when this returns. -}
endStopped :: ReplContext -> IO ()
endStopped context = do
  stopped <- pausedRun context
  mapM_ (stopThread . fst) stopped
  setRun context Nothing

{-| End a run's thread and wait for it to let go of what it holds. A run that
    stopped or ended meanwhile has left that behind to be taken first. -}
stopThread :: Run -> IO ()
stopThread run = killThread (runThread run) >> drain
 where
  drain = takeMVar (runEvents run) >>= \event -> case event of
    Ended _ -> pure ()
    Paused _ -> drain

{-| Evaluate an entry where a run is stopped. Whether one was. -}
enterInStopped :: ReplContext -> Session -> Text -> IO Bool
enterInStopped context session entry = do
  stopped <- pausedRun context
  case stopped of
    Nothing -> pure False
    Just (run, pause) -> do
      settings <- readIORef (contextSettings context)
      (result, after) <- enterStopped session pause entry
      setRun context (Just run{runPause = Just after})
      reportEntry (contextOptions context) settings result
      pure True

{-| Show the type an expression has where a run is stopped. Whether one was. -}
typeWhereStopped :: ReplContext -> Session -> Text -> IO Bool
typeWhereStopped context session expression = do
  stopped <- pausedRun context
  case stopped of
    Nothing -> pure False
    Just (_, pause) -> True <$ showTypeBy (contextOptions context) (typeInStopped session pause) expression

showWhere :: ReplContext -> InputT IO ()
showWhere context = withPause context $ \_ pause -> mapM_ (say . call) (pausePassages pause)
 where
  call (passage, place) = passageFunction passage <> maybe "" (\at -> " at " <> locationText at) place

showLocals :: ReplContext -> Session -> InputT IO ()
showLocals context session = withPause context $ \_ pause -> do
  locals <- liftIO (localsShown session pause)
  if null locals then say "nothing is bound here" else mapM_ (say . snd) locals

addBreakpoint :: ReplContext -> Session -> Text -> InputT IO ()
addBreakpoint context session wanted
  | Text.null wanted = say "usage: :break <function> or :break <line>"
  | otherwise = liftIO (breakpointsFor session wanted) >>= either say (mapM_ add)
 where
  add point = do
    stops <- liftIO (readIORef (contextStops context))
    case [number | (number, known) <- Map.toAscList (stopPoints stops), known == point] of
      number : _ -> say ("breakpoint " <> shown number <> " is already at " <> breakpointText point)
      [] -> do
        let number = stopNext stops
        liftIO (writeIORef (contextStops context)
          stops{stopPoints = Map.insert number point (stopPoints stops), stopNext = number + 1})
        say ("breakpoint " <> shown number <> " at " <> breakpointText point)

listBreakpoints :: ReplContext -> InputT IO ()
listBreakpoints context = do
  points <- liftIO (stopPoints <$> readIORef (contextStops context))
  if Map.null points
    then say "no breakpoints"
    else mapM_ (\(number, point) -> say (shown number <> "  " <> breakpointText point)) (Map.toAscList points)

deleteBreakpoint :: ReplContext -> Text -> InputT IO ()
deleteBreakpoint context wanted = do
  points <- liftIO (stopPoints <$> readIORef (contextStops context))
  case TextRead.decimal wanted of
    Right (number, rest) | Text.null rest, Map.member number points -> keep (Map.delete number points)
    _ | wanted == "all" -> keep Map.empty
      | Text.null wanted -> say "usage: :delete <number> or :delete all"
      | otherwise -> say ("no breakpoint " <> wanted)
 where
  keep points = liftIO (modifyIORef' (contextStops context) (\stops -> stops{stopPoints = points}))
