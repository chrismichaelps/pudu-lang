{-| @Eval.Concurrent.Mutex — Layer 1: a lock one thread holds at a time, and
    only its holder releases.

    An ownerless permit would let a double release admit two callers into the
    critical section, so foreign and repeated releases are reported. -}
module Pudu.Eval.Concurrent.Mutex
  ( Mutex
  , closeMutex
  , disposeMutex
  , lockMutex
  , lockMutexWithin
  , newMutex
  , unlockMutex
  ) where

import Control.Concurrent (ThreadId, myThreadId)
import Control.Concurrent.STM (STM, TVar, atomically, newTVarIO, readTVar, retry, writeTVar)
import Control.Monad (when)
import Pudu.Eval.Concurrent.Line (Line, newLine, waitInLine, waitInLineWithin, wakeAll, wakeNext)
import Pudu.Eval.Io (IoOutcome (..))

data MutexState = Available | HeldBy !ThreadId | Closing !ThreadId | Retired

data Mutex = Mutex
  { mutexOwner :: !(TVar MutexState)
  , mutexLine :: !Line
  }

newMutex :: IO Mutex
newMutex = Mutex <$> newTVarIO Available <*> newLine

lockMutex :: Mutex -> IO (IoOutcome ())
lockMutex lock = myThreadId >>= waitInLine (mutexLine lock) . admission lock

-- | Expiry leaves the holder as it is and never grants the lock.
lockMutexWithin :: Integer -> Mutex -> IO (IoOutcome Bool)
lockMutexWithin millis lock =
  maybe (IoDone False) (True <$) <$> (myThreadId >>= waitInLineWithin millis (mutexLine lock) . admission lock)

admission :: Mutex -> ThreadId -> STM (Maybe (IoOutcome ()))
admission lock owner = do
  state <- readTVar (mutexOwner lock)
  case state of
    Available -> Just (IoDone ()) <$ writeTVar (mutexOwner lock) (HeldBy owner)
    HeldBy current
      | current == owner -> pure (Just (IoFailed "the lock is already owned by this thread"))
      | otherwise -> pure Nothing
    Closing _ -> pure (Just noSuchLock)
    Retired -> pure (Just noSuchLock)

-- | Releases the lock, answering whether it was closing and is now retired.
unlockMutex :: Mutex -> IO (IoOutcome Bool)
unlockMutex lock = do
  owner <- myThreadId
  atomically $ do
    state <- readTVar (mutexOwner lock)
    case state of
      Available -> pure (IoFailed "the lock is not held")
      Retired -> pure noSuchLock
      HeldBy current | current == owner -> do
        writeTVar (mutexOwner lock) Available
        wakeNext (mutexLine lock)
        pure (IoDone False)
      Closing current | current == owner -> IoDone True <$ writeTVar (mutexOwner lock) Retired
      _ -> pure (IoFailed "the lock is owned by another thread")

-- | Retires a lock no thread holds.
disposeMutex :: Mutex -> IO (IoOutcome ())
disposeMutex lock = atomically $ do
  state <- readTVar (mutexOwner lock)
  case state of
    Available -> IoDone () <$ retire lock
    Retired -> pure noSuchLock
    _ -> pure (IoFailed "the lock is still held")

{-| Refuses new holders, then waits for the one there is. Its release retires
    the lock even when the closing thread was interrupted. -}
closeMutex :: Mutex -> IO (IoOutcome ())
closeMutex lock = do
  owner <- myThreadId
  claimed <- atomically $ do
    state <- readTVar (mutexOwner lock)
    case state of
      Available -> IoDone False <$ retire lock
      HeldBy current
        | current == owner -> pure (IoFailed "cannot close a lock owned by this thread")
        | otherwise -> do
            writeTVar (mutexOwner lock) (Closing current)
            wakeAll (mutexLine lock)
            pure (IoDone True)
      _ -> pure noSuchLock
  when (claimed == IoDone True) . atomically $ do
    state <- readTVar (mutexOwner lock)
    case state of { Retired -> pure (); _ -> retry }
  pure (() <$ claimed)

retire :: Mutex -> STM ()
retire lock = writeTVar (mutexOwner lock) Retired >> wakeAll (mutexLine lock)

noSuchLock :: IoOutcome a
noSuchLock = IoFailed "no such lock"
