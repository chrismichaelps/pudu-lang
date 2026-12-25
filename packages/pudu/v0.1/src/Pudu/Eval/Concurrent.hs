{-| @Eval.Concurrent.Module — threads, channels, and the locks between them -}
module Pudu.Eval.Concurrent
  ( ConcurrentStore
  , channelClose
  , channelNew
  , channelPending
  , channelReceive
  , channelReceiveWithin
  , channelSend
  , closeConcurrentStore
  , cellNew
  , cellRead
  , cellSwap
  , cellDispose
  , concurrentCounts
  , mutexNew
  , mutexLock
  , mutexLockWithin
  , mutexUnlock
  , mutexDispose
  , mutexClose
  , newConcurrentStore
  , sleepFor
  , threadJoin
  , threadRegister
  , threadForget
  , atomicNew
  , atomicLoad
  , atomicStore
  , atomicSwap
  , atomicFetchAdd
  , atomicCompareExchange
  , atomicDispose
  , rwLockNew
  , rwLockReadAcquire
  , rwLockReadRelease
  , rwLockWriteAcquire
  , rwLockWriteRelease
  , rwLockDispose
  ) where

import Control.Concurrent (ThreadId, forkIO, killThread, myThreadId, threadDelay)
import Control.Exception (bracket, mask_)
import Data.Int (Int64)
import Control.Concurrent.MVar
  ( MVar
  , readMVar
  , tryReadMVar
  )
import Control.Concurrent.STM
  ( STM
  , TVar
  , atomically
  , newTVarIO
  , readTVar
  , readTVarIO
  , retry
  , writeTVar
  )
import Data.IORef (IORef, atomicModifyIORef', newIORef, readIORef)
import Data.IntMap.Strict (IntMap)
import qualified Data.IntMap.Strict as IntMap
import Data.Sequence (Seq, ViewL (..), (|>))
import qualified Data.Sequence as Seq
import Data.Text (Text)
import Pudu.Eval.Collection (shareCollection)
import Pudu.Eval.Io (IoOutcome (..), trySynchronous)
import Pudu.Eval.Value (Value)

{-| @Eval.Concurrent.Running — one thread the program started.

    The outcome is an `MVar` rather than a returned value because a thread's
    answer is not available when the thread is started, and joining is what
    turns it back into one. It carries a message rather than a value: a thread
    started through this runs for what it does, and a thread that failed has to
    be able to say so to whoever joins it. -}
data Running = Running
  { runningThread :: !ThreadId
  , runningOutcome :: !(MVar (Maybe Text))
  }

{-| @Eval.Concurrent.Channel — a queue with a bound.

    Held in a `TVar` rather than an `MVar` because both ends have to wait on a
    condition rather than on a value: a sender waits for room and a receiver
    waits for an item, and neither can be expressed by taking a value out.

    The bound is what makes a channel apply back-pressure. A queue that grew
    without limit would let a fast producer turn a slow consumer into unbounded
    memory, which is the failure a channel exists to prevent rather than to
    postpone. -}
data Channel = Channel
  { channelItems :: !(TVar (Seq Value))
  , channelLimit :: !Int
  , channelClosed :: !(TVar Bool)
  }

data MutexState = Available | HeldBy !ThreadId | Closing !ThreadId | Retired

newtype Mutex = Mutex
  { mutexOwner :: TVar MutexState
  }

data RwLockState = RwLockState
  { rwReaders :: !Int
  , rwWriter :: !(Maybe ThreadId)
  , rwWaitingWriters :: !Int
  }

data ConcurrentStore = ConcurrentStore
  { threadTable :: !(IORef (IntMap Running))
  , channelTable :: !(IORef (IntMap Channel))
  , mutexTable :: !(IORef (IntMap Mutex))
  , cellTable :: !(IORef (IntMap (TVar (Maybe Value))))
  , atomicTable :: !(IORef (IntMap (IORef Int64)))
  , rwLockTable :: !(IORef (IntMap (TVar RwLockState)))
  , concurrentNextToken :: !(IORef Int)
  }

newConcurrentStore :: IO ConcurrentStore
newConcurrentStore =
  ConcurrentStore
    <$> newIORef IntMap.empty
    <*> newIORef IntMap.empty
    <*> newIORef IntMap.empty
    <*> newIORef IntMap.empty
    <*> newIORef IntMap.empty
    <*> newIORef IntMap.empty
    <*> newIORef 1

freshToken :: ConcurrentStore -> IO Int
freshToken store =
  atomicModifyIORef' (concurrentNextToken store) (\value -> (value + 1, value))

{-| Record a thread that has already been started, and the slot it will report
    into.

    Starting the thread is not done here: running a Pudu closure needs the
    evaluator's own apply, which lives where calls are dispatched. This module
    owns what a started thread is afterwards. -}
threadRegister :: ConcurrentStore -> ThreadId -> MVar (Maybe Text) -> IO Int
threadRegister store threadId outcome = do
  shareCollection
  token <- freshToken store
  atomicModifyIORef' (threadTable store) $ \table ->
    (IntMap.insert token (Running{runningThread = threadId, runningOutcome = outcome}) table, ())
  pure token

{-| Wait for a thread to finish, and report what it said if it failed.

    Joining twice answers the same way both times: the outcome is read rather
    than taken, so a scope that joins its children and a caller that already
    joined one do not race for the only copy of the answer. -}
threadJoin :: ConcurrentStore -> Int -> IO (IoOutcome ())
threadJoin store token = do
  found <- IntMap.lookup token <$> readIORef (threadTable store)
  case found of
    Nothing -> pure (IoFailed "no such thread")
    Just running -> do
      reported <- readMVar (runningOutcome running)
      pure $ case reported of
        Nothing -> IoDone ()
        Just problem -> IoFailed problem

{-| Release a completed outcome without detaching active work. -}
threadForget :: ConcurrentStore -> Int -> IO (IoOutcome ())
threadForget store token = mask_ $ do
  found <- IntMap.lookup token <$> readIORef (threadTable store)
  case found of
    Nothing -> pure (IoFailed "no such thread")
    Just running -> do
      reported <- tryReadMVar (runningOutcome running)
      case reported of
        Nothing -> pure (IoFailed "the thread is still running")
        Just _ -> atomicModifyIORef' (threadTable store) $ \table ->
          (IntMap.delete token table, if IntMap.member token table then IoDone () else IoFailed "no such thread")

{-| A channel holding at most the given count of items.

    A bound of zero or less is taken as one rather than as none: a channel with
    no room could never be sent to, and a caller writing zero meant the
    smallest useful channel rather than one that deadlocks. -}
channelNew :: ConcurrentStore -> Int -> IO Int
channelNew store limit = do
  items <- newTVarIO Seq.empty
  closed <- newTVarIO False
  token <- freshToken store
  let channel =
        Channel
          { channelItems = items
          , channelLimit = if limit < 1 then 1 else limit
          , channelClosed = closed
          }
  atomicModifyIORef' (channelTable store) (\table -> (IntMap.insert token channel table, ()))
  pure token

{-| Put an item in, waiting while the channel is full.

    Sending to a closed channel is refused rather than ignored. A sender whose
    items were being dropped would have no way to find out, and a producer that
    kept producing into nothing is exactly the failure worth reporting. -}
channelSend :: ConcurrentStore -> Int -> Value -> IO (IoOutcome ())
channelSend store token value = withChannel store token $ \channel ->
  atomically $ do
    closed <- readTVar (channelClosed channel)
    if closed
      then pure (IoFailed "the channel is closed")
      else do
        items <- readTVar (channelItems channel)
        if length items >= channelLimit channel
          then retry
          else do
            writeTVar (channelItems channel) (items |> value)
            pure (IoDone ())

{-| Take the next item, waiting while the channel is empty.

    Nothing means the channel is closed and empty, which is what ends a
    receiver's loop. A closed channel still hands out what it already holds:
    closing says no more will arrive, not that what arrived is discarded. -}
channelReceive :: ConcurrentStore -> Int -> IO (IoOutcome (Maybe Value))
channelReceive store token = withChannel store token $ \channel ->
  IoDone <$> atomically (pollChannel channel >>= maybe retry pure)

{-| Expiry and dequeue share one atomic decision; a timeout never consumes an item. -}
channelReceiveWithin :: ConcurrentStore -> Integer -> Integer -> IO (IoOutcome (Maybe (Maybe Value)))
channelReceiveWithin store token millis
  | millis < 0 || millis > toInteger (maxBound :: Int) `div` 1000 =
      pure (IoFailed "invalid channel wait")
  | token < 1 || token > toInteger (maxBound :: Int) = pure (IoFailed "no such channel")
  | otherwise = withChannel store (fromInteger token) $ \channel -> do
      IoDone <$> waitWithin millis (pollChannel channel)

-- Admission and expiry share a transaction; only contended positive waits own timers.
waitWithin :: Integer -> STM (Maybe a) -> IO (Maybe a)
waitWithin millis probe = do
  ready <- atomically probe
  case ready of
    Just _ -> pure ready
    Nothing | millis == 0 -> pure Nothing
    Nothing -> do
      expired <- newTVarIO False
      let timer = delay (millis * 1000) >> atomically (writeTVar expired True)
      bracket (forkIO timer) killThread (\_ -> atomically $ do
        available <- probe
        case available of
          Just _ -> pure available
          Nothing -> do
            elapsed <- readTVar expired
            if elapsed then pure Nothing else retry)
 where
  delay remaining
    | remaining <= 0 = pure ()
    | otherwise = do
        let chunk = min remaining (toInteger (maxBound :: Int))
        threadDelay (fromInteger chunk)
        delay (remaining - chunk)

pollChannel :: Channel -> STM (Maybe (Maybe Value))
pollChannel channel = do
  items <- readTVar (channelItems channel)
  case Seq.viewl items of
    first :< rest -> writeTVar (channelItems channel) rest >> pure (Just (Just first))
    EmptyL -> do
      closed <- readTVar (channelClosed channel)
      pure (if closed then Just Nothing else Nothing)

{-| How many items are waiting. -}
channelPending :: ConcurrentStore -> Int -> IO (IoOutcome Int)
channelPending store token = withChannel store token $ \channel ->
  IoDone . length <$> readTVarIO (channelItems channel)

{-| Say that nothing more will be sent. -}
channelClose :: ConcurrentStore -> Int -> IO (IoOutcome ())
channelClose store token = withChannel store token $ \channel -> do
  atomically (writeTVar (channelClosed channel) True)
  pure (IoDone ())

withChannel :: ConcurrentStore -> Int -> (Channel -> IO (IoOutcome a)) -> IO (IoOutcome a)
withChannel store token action = do
  found <- IntMap.lookup token <$> readIORef (channelTable store)
  case found of
    Nothing -> pure (IoFailed "no such channel")
    Just channel -> action channel

{-| A lock, held by at most one thread at a time. -}
mutexNew :: ConcurrentStore -> IO Int
mutexNew store = do
  lock <- Mutex <$> newTVarIO Available
  token <- freshToken store
  atomicModifyIORef' (mutexTable store) (\table -> (IntMap.insert token lock table, ()))
  pure token

{-| Take a lock, waiting until it is free. -}
mutexLock :: ConcurrentStore -> Int -> IO (IoOutcome ())
mutexLock store token = withMutex store token $ \lock -> do
  owner <- myThreadId
  atomically (pollMutex lock owner >>= maybe retry pure)

{-| Expiry leaves the existing owner intact and never grants a permit. -}
mutexLockWithin :: ConcurrentStore -> Integer -> Integer -> IO (IoOutcome Bool)
mutexLockWithin store token millis
  | millis < 0 || millis > 3600000 = pure (IoFailed "invalid mutex wait")
  | token < 1 || token > toInteger (maxBound :: Int) = pure (IoFailed "no such lock")
  | otherwise = withMutex store (fromInteger token) $ \lock -> do
      owner <- myThreadId
      outcome <- waitWithin millis (pollMutex lock owner)
      pure $ case outcome of
        Nothing -> IoDone False
        Just held -> True <$ held

pollMutex :: Mutex -> ThreadId -> STM (Maybe (IoOutcome ()))
pollMutex lock owner = do
  heldBy <- readTVar (mutexOwner lock)
  case heldBy of
    Available -> writeTVar (mutexOwner lock) (HeldBy owner) >> pure (Just (IoDone ()))
    HeldBy current
      | current == owner -> pure (Just (IoFailed "the lock is already owned by this thread"))
      | otherwise -> pure Nothing
    Closing _ -> pure (Just (IoFailed "no such lock"))
    Retired -> pure (Just (IoFailed "no such lock"))

{-| Release a lock only from the thread that acquired it.

    An ownerless permit would let a double release admit two callers into the
    critical section. Reporting foreign and repeated releases keeps mutual
    exclusion intact and exposes the caller's ownership error. -}
mutexUnlock :: ConcurrentStore -> Int -> IO (IoOutcome ())
mutexUnlock store token = mask_ $ withMutex store token $ \lock -> do
  owner <- myThreadId
  outcome <- atomically $ do
    heldBy <- readTVar (mutexOwner lock)
    case heldBy of
      Available -> pure (IoFailed "the lock is not held")
      Retired -> pure (IoFailed "no such lock")
      HeldBy current
        | current == owner -> writeTVar (mutexOwner lock) Available >> pure (IoDone False)
        | otherwise -> pure (IoFailed "the lock is owned by another thread")
      Closing current
        | current == owner -> writeTVar (mutexOwner lock) Retired >> pure (IoDone True)
        | otherwise -> pure (IoFailed "the lock is owned by another thread")
  case outcome of
    IoDone True -> atomicModifyIORef' (mutexTable store) (\table -> (IntMap.delete token table, IoDone ()))
    IoDone False -> pure (IoDone ())
    IoFailed problem -> pure (IoFailed problem)

{-| Retire before removal so admitted waiters observe disposal. -}
mutexDispose :: ConcurrentStore -> Int -> IO (IoOutcome ())
mutexDispose store token = mask_ $ withMutex store token $ \lock -> do
  outcome <- atomically $ do
    state <- readTVar (mutexOwner lock)
    case state of
      Available -> writeTVar (mutexOwner lock) Retired >> pure (IoDone ())
      HeldBy _ -> pure (IoFailed "the lock is still held")
      Closing _ -> pure (IoFailed "the lock is still held")
      Retired -> pure (IoFailed "no such lock")
  case outcome of
    IoDone () -> atomicModifyIORef' (mutexTable store) (\table -> (IntMap.delete token table, IoDone ()))
    IoFailed problem -> pure (IoFailed problem)

{-| Close admission before joining an owner; its release also retires after closer interruption. -}
mutexClose :: ConcurrentStore -> Integer -> IO (IoOutcome ())
mutexClose store token
  | token < 1 || token > toInteger (maxBound :: Int) = pure (IoFailed "no such lock")
  | otherwise = mask_ $ withMutex store (fromInteger token) $ \lock -> do
      owner <- myThreadId
      claimed <- atomically $ do
        state <- readTVar (mutexOwner lock)
        case state of
          Available -> writeTVar (mutexOwner lock) Retired >> pure (IoDone False)
          HeldBy current
            | current == owner -> pure (IoFailed "cannot close a lock owned by this thread")
            | otherwise -> writeTVar (mutexOwner lock) (Closing current) >> pure (IoDone True)
          Closing _ -> pure (IoFailed "no such lock")
          Retired -> pure (IoFailed "no such lock")
      case claimed of
        IoFailed problem -> pure (IoFailed problem)
        IoDone waiting -> do
          if waiting then atomically $ do
            state <- readTVar (mutexOwner lock)
            case state of { Retired -> pure (); _ -> retry }
          else pure ()
          atomicModifyIORef' (mutexTable store) (\table -> (IntMap.delete (fromInteger token) table, IoDone ()))

withMutex :: ConcurrentStore -> Int -> (Mutex -> IO (IoOutcome a)) -> IO (IoOutcome a)
withMutex store token action = do
  found <- IntMap.lookup token <$> readIORef (mutexTable store)
  case found of
    Nothing -> pure (IoFailed "no such lock")
    Just lock -> action lock

{-| A value more than one thread may read and replace.

    Swapping is the only write, because it is the one that composes: a read
    followed by a write is two operations, and another thread can act between
    them. A counter built that way loses increments, and loses them only under
    the load that makes the loss hardest to reproduce. -}
cellNew :: ConcurrentStore -> Value -> IO Int
cellNew store value = do
  holder <- newTVarIO (Just value)
  token <- freshToken store
  atomicModifyIORef' (cellTable store) (\table -> (IntMap.insert token holder table, ()))
  pure token

cellRead :: ConcurrentStore -> Int -> IO (IoOutcome Value)
cellRead store token = withCell store token $ \holder -> atomically $ do
  value <- readTVar holder
  pure $ maybe (IoFailed "no such cell") IoDone value

{-| Replace what a cell holds and answer what it held, in one step nothing can
    come between. -}
cellSwap :: ConcurrentStore -> Int -> Value -> IO (IoOutcome Value)
cellSwap store token value = withCell store token $ \holder ->
  atomically $ do
    held <- readTVar holder
    case held of
      Nothing -> pure (IoFailed "no such cell")
      Just previous -> writeTVar holder (Just value) >> pure (IoDone previous)

{-| Retire before removal so an admitted swap cannot restore a payload. -}
cellDispose :: ConcurrentStore -> Int -> IO (IoOutcome ())
cellDispose store token = mask_ $ withCell store token $ \holder -> do
  outcome <- atomically $ do
    held <- readTVar holder
    case held of
      Nothing -> pure (IoFailed "no such cell")
      Just _ -> writeTVar holder Nothing >> pure (IoDone ())
  case outcome of
    IoDone () -> atomicModifyIORef' (cellTable store) (\table -> (IntMap.delete token table, IoDone ()))
    IoFailed problem -> pure (IoFailed problem)

withCell :: ConcurrentStore -> Int -> (TVar (Maybe Value) -> IO (IoOutcome a)) -> IO (IoOutcome a)
withCell store token action = do
  found <- IntMap.lookup token <$> readIORef (cellTable store)
  case found of
    Nothing -> pure (IoFailed "no such cell")
    Just holder -> action holder

{-| Quiescent registry counts for lifetime regression checks. -}
concurrentCounts :: ConcurrentStore -> IO (Int, Int, Int, Int)
concurrentCounts store = (,,,)
  <$> (IntMap.size <$> readIORef (threadTable store))
  <*> (IntMap.size <$> readIORef (channelTable store))
  <*> (IntMap.size <$> readIORef (mutexTable store))
  <*> (IntMap.size <$> readIORef (cellTable store))

{-| Wait, without holding the machine while doing it. -}
sleepFor :: Int -> IO (IoOutcome ())
sleepFor millis
  | millis <= 0 = pure (IoDone ())
  | otherwise = do
      threadDelay (millis * 1000)
      pure (IoDone ())

{-| Stop every thread still running, so a program that ended does not wait on
    one that will never finish. -}
closeConcurrentStore :: ConcurrentStore -> IO ()
closeConcurrentStore store = do
  table <- atomicModifyIORef' (threadTable store) (\current -> (IntMap.empty, current))
  mapM_ stopQuietly (IntMap.elems table)
  atomicModifyIORef' (channelTable store) (\_ -> (IntMap.empty, ()))
  atomicModifyIORef' (mutexTable store) (\_ -> (IntMap.empty, ()))
  atomicModifyIORef' (cellTable store) (\_ -> (IntMap.empty, ()))
  atomicModifyIORef' (atomicTable store) (\_ -> (IntMap.empty, ()))
  atomicModifyIORef' (rwLockTable store) (\_ -> (IntMap.empty, ()))
 where
  stopQuietly running = do
    _ <- trySynchronous (killThread (runningThread running))
    pure ()

atomicNew :: ConcurrentStore -> Integer -> IO Int
atomicNew store initial = do
  ref <- newIORef (fromInteger initial :: Int64)
  token <- freshToken store
  atomicModifyIORef' (atomicTable store) (\table -> (IntMap.insert token ref table, ()))
  pure token

withAtomic :: ConcurrentStore -> Int -> (IORef Int64 -> IO (IoOutcome a)) -> IO (IoOutcome a)
withAtomic store token action = do
  found <- IntMap.lookup token <$> readIORef (atomicTable store)
  case found of
    Nothing -> pure (IoFailed "no such atomic")
    Just ref -> action ref

atomicLoad :: ConcurrentStore -> Int -> IO (IoOutcome Integer)
atomicLoad store token = withAtomic store token $ \ref ->
  IoDone . toInteger <$> readIORef ref

atomicStore :: ConcurrentStore -> Int -> Integer -> IO (IoOutcome ())
atomicStore store token value = withAtomic store token $ \ref -> do
  atomicModifyIORef' ref (\_ -> (fromInteger value :: Int64, ()))
  pure (IoDone ())

atomicSwap :: ConcurrentStore -> Int -> Integer -> IO (IoOutcome Integer)
atomicSwap store token value = withAtomic store token $ \ref ->
  IoDone . toInteger <$> atomicModifyIORef' ref (\previous -> (fromInteger value :: Int64, previous))

atomicFetchAdd :: ConcurrentStore -> Int -> Integer -> IO (IoOutcome Integer)
atomicFetchAdd store token delta = withAtomic store token $ \ref ->
  IoDone . toInteger <$> atomicModifyIORef' ref (\previous -> (previous + fromInteger delta, previous))

atomicCompareExchange :: ConcurrentStore -> Int -> Integer -> Integer -> IO (IoOutcome Bool)
atomicCompareExchange store token expected desired = withAtomic store token $ \ref ->
  IoDone <$> atomicModifyIORef' ref (\current ->
    if current == (fromInteger expected :: Int64)
      then (fromInteger desired :: Int64, True)
      else (current, False))

atomicDispose :: ConcurrentStore -> Int -> IO (IoOutcome ())
atomicDispose store token =
  atomicModifyIORef' (atomicTable store) $ \table ->
    if IntMap.member token table
      then (IntMap.delete token table, IoDone ())
      else (table, IoFailed "no such atomic")

rwLockNew :: ConcurrentStore -> IO Int
rwLockNew store = do
  rw <- newTVarIO (RwLockState 0 Nothing 0)
  token <- freshToken store
  atomicModifyIORef' (rwLockTable store) (\table -> (IntMap.insert token rw table, ()))
  pure token

withRwLock :: ConcurrentStore -> Int -> (TVar RwLockState -> IO (IoOutcome a)) -> IO (IoOutcome a)
withRwLock store token action = do
  found <- IntMap.lookup token <$> readIORef (rwLockTable store)
  case found of
    Nothing -> pure (IoFailed "no such rwlock")
    Just rw -> action rw

rwLockReadAcquire :: ConcurrentStore -> Int -> IO (IoOutcome ())
rwLockReadAcquire store token = withRwLock store token $ \rw -> do
  owner <- myThreadId
  atomically $ do
    state <- readTVar rw
    case rwWriter state of
      Just w | w == owner -> pure (IoFailed "the rwlock is already write-locked by this thread")
      Just _ -> retry
      Nothing
        | rwWaitingWriters state > 0 -> retry
        | otherwise -> do
            writeTVar rw state{rwReaders = rwReaders state + 1}
            pure (IoDone ())

rwLockReadRelease :: ConcurrentStore -> Int -> IO (IoOutcome ())
rwLockReadRelease store token = withRwLock store token $ \rw -> atomically $ do
  state <- readTVar rw
  if rwReaders state <= 0
    then pure (IoFailed "the rwlock is not read-locked")
    else do
      writeTVar rw state{rwReaders = rwReaders state - 1}
      pure (IoDone ())

rwLockWriteAcquire :: ConcurrentStore -> Int -> IO (IoOutcome ())
rwLockWriteAcquire store token = withRwLock store token $ \rw -> do
  owner <- myThreadId
  entered <- atomically $ do
    state <- readTVar rw
    case rwWriter state of
      Just w | w == owner -> pure (Left "the rwlock is already write-locked by this thread")
      _ -> do
        writeTVar rw state{rwWaitingWriters = rwWaitingWriters state + 1}
        pure (Right ())
  case entered of
    Left problem -> pure (IoFailed problem)
    Right () -> atomically $ do
      state <- readTVar rw
      if rwReaders state == 0 && rwWriter state == Nothing
        then do
          writeTVar rw state{rwWaitingWriters = rwWaitingWriters state - 1, rwWriter = Just owner}
          pure (IoDone ())
        else retry

rwLockWriteRelease :: ConcurrentStore -> Int -> IO (IoOutcome ())
rwLockWriteRelease store token = withRwLock store token $ \rw -> do
  owner <- myThreadId
  atomically $ do
    state <- readTVar rw
    case rwWriter state of
      Nothing -> pure (IoFailed "the rwlock is not write-locked")
      Just w
        | w == owner -> do
            writeTVar rw state{rwWriter = Nothing}
            pure (IoDone ())
        | otherwise -> pure (IoFailed "the rwlock is write-locked by another thread")

rwLockDispose :: ConcurrentStore -> Int -> IO (IoOutcome ())
rwLockDispose store token = mask_ $ withRwLock store token $ \rw -> do
  canDrop <- atomically $ do
    state <- readTVar rw
    if rwReaders state > 0 || rwWriter state /= Nothing || rwWaitingWriters state > 0
      then pure False
      else pure True
  if not canDrop
    then pure (IoFailed "the rwlock is still held")
    else atomicModifyIORef' (rwLockTable store) (\table -> (IntMap.delete token table, IoDone ()))
