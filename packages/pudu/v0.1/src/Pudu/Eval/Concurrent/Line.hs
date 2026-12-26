{-| @Eval.Concurrent.Line — Layer 0: threads waiting for something only one of
    them can take.

    Each waits on a mark of its own, so what one release makes ready wakes one
    thread. Until a change answers them all, at most one of a line is awake: it
    is the one that says, by taking what it was woken for or by going back,
    whether the next is due. -}
module Pudu.Eval.Concurrent.Line
  ( Line
  , newLine
  , wakeAll
  , wakeNext
  , waitInLine
  , waitInLineWithin
  ) where

import Control.Concurrent (forkIO, killThread, threadDelay)
import Control.Concurrent.STM
  ( STM, TVar, atomically, modifyTVar', newTVar, newTVarIO, readTVar, retry, writeTVar )
import Control.Exception (bracket, mask_, onException)
import Data.IntMap.Strict (IntMap)
import qualified Data.IntMap.Strict as IntMap

data Waiting = Waiting
  { waitingMarks :: !(IntMap (TVar Bool))
  -- ^ Who waits, in the order they came, each with the mark that wakes it.
  , waitingPlaces :: !Int
  , waitingAwake :: !(Maybe Int)
  -- ^ The place that was woken and has not yet answered for it.
  }

newtype Line = Line (TVar Waiting)

newLine :: IO Line
newLine = Line <$> newTVarIO (Waiting IntMap.empty 0 Nothing)

-- | Wakes the first of the line, unless one is awake already.
wakeNext :: Line -> STM ()
wakeNext (Line line) = do
  waiting <- readTVar line
  case (waitingAwake waiting, IntMap.minViewWithKey (waitingMarks waiting)) of
    (Nothing, Just ((place, mark), rest)) -> do
      writeTVar mark True
      writeTVar line waiting{waitingMarks = rest, waitingAwake = Just place}
    _ -> pure ()

-- | Wakes everyone, for a change that answers them all.
wakeAll :: Line -> STM ()
wakeAll (Line line) = do
  waiting <- readTVar line
  mapM_ (`writeTVar` True) (waitingMarks waiting)
  writeTVar line waiting{waitingMarks = IntMap.empty, waitingAwake = Nothing}

{-| What `probe` answers, waiting for as long as it answers `Nothing`. A probe
    that answers `Nothing` must have changed nothing. -}
waitInLine :: Line -> STM (Maybe a) -> IO a
waitInLine line probe = atomically probe >>= maybe unending pure
 where
  unending = standing line (pure False) probe >>= maybe unending pure

{-| The same for at most `millis`; `Nothing` once they have passed. Taking and
    expiring are one decision, so a wait answers `Nothing` only when it took
    nothing. Only a wait
    that finds nothing ready owns a timer. -}
waitInLineWithin :: Integer -> Line -> STM (Maybe a) -> IO (Maybe a)
waitInLineWithin millis line probe = do
  ready <- atomically probe
  case ready of
    Nothing | millis > 0 -> do
      expired <- newTVarIO False
      bracket (forkIO (delay (millis * 1000) >> atomically (writeTVar expired True))) killThread $ \_ ->
        standing line (readTVar expired) probe
    _ -> pure ready
 where
  delay remaining
    | remaining <= 0 = pure ()
    | otherwise = do
        let chunk = min remaining (toInteger (maxBound :: Int))
        threadDelay (fromInteger chunk)
        delay (remaining - chunk)

{-| Takes a place in the line and waits there. A thread woken in vain goes back
    to its own place. One that is interrupted gives its place up, and passes on
    the waking it may have been given. -}
standing :: Line -> STM Bool -> STM (Maybe a) -> IO (Maybe a)
standing (Line line) expired probe = mask_ $ do
  joined <- atomically $ probe >>= \ready -> case ready of
    Just _ -> pure (Left ready)
    Nothing -> do
      waiting <- readTVar line
      let place = waitingPlaces waiting
      mark <- newTVar False
      writeTVar line waiting{waitingMarks = IntMap.insert place mark (waitingMarks waiting), waitingPlaces = place + 1}
      pure (Right (place, mark))
  either pure (\(place, mark) -> turns place mark `onException` atomically (givenUp place)) joined
 where
  turns place mark = atomically (turn place mark) >>= maybe (turns place mark) pure
  turn place mark = do
    woken <- readTVar mark
    if woken
      then do
        modifyTVar' line (answeredFor place)
        ready <- probe
        case ready of
          Just _ -> pure (Just ready)
          Nothing -> do
            writeTVar mark False
            modifyTVar' line (\waiting -> waiting{waitingMarks = IntMap.insert place mark (waitingMarks waiting)})
            pure Nothing
      else do
        late <- expired
        if late then Just Nothing <$ modifyTVar' line (without place) else retry
  givenUp place = do
    waiting <- readTVar line
    writeTVar line (answeredFor place (without place waiting))
    if waitingAwake waiting == Just place then wakeNext (Line line) else pure ()
  without place waiting = waiting{waitingMarks = IntMap.delete place (waitingMarks waiting)}
  answeredFor place waiting
    | waitingAwake waiting == Just place = waiting{waitingAwake = Nothing}
    | otherwise = waiting
