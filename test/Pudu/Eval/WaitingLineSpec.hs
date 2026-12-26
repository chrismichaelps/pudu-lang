{-| @Test.Eval.WaitingLineSpec — threads that wait on one lock or channel are
    woken one at a time, and none is left waiting for something that is ready. -}
module Pudu.Eval.WaitingLineSpec (waitingLineProperties) where

import Control.Concurrent (forkIO, killThread, threadDelay)
import Control.Concurrent.MVar (newEmptyMVar, putMVar, takeMVar)
import Control.Monad (forM, forM_, replicateM, replicateM_, when)
import Data.IORef (atomicModifyIORef', newIORef, readIORef, writeIORef)
import System.Timeout (timeout)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

import Pudu.Eval.Concurrent.Channel (closeChannel, newChannel, receiveFrom, receiveFromWithin, sendTo)
import Pudu.Eval.Concurrent.Mutex (lockMutex, lockMutexWithin, newMutex, unlockMutex)
import Pudu.Eval.Io (IoOutcome (..))
import Pudu.Eval.Value (Value (..))
import Pudu.IntegerLiteral (IntegerKind (..))

waitingLineProperties :: [(String, IO Property)]
waitingLineProperties =
  [ ("waiting lines: a shared lock admits one thread at a time and all in the end", sharedLock)
  , ("waiting lines: every item sent is received once by some receiver", manyEnds)
  , ("waiting lines: a waiter that is stopped passes its waking on", stoppedWaiters)
  , ("waiting lines: waits that expire take nothing and hold up no one", expiringWaits)
  , ("waiting lines: closing a channel answers everyone waiting", closing)
  ]

number :: Int -> Value
number = IntValue PlatformSigned . toInteger

numberOf :: Value -> Int
numberOf value = case value of
  IntValue _ n -> fromInteger n
  _ -> -1

-- | Runs the actions on threads of their own; `Nothing` when some never ends.
together :: [IO a] -> IO (Maybe [a])
together actions = do
  slots <- forM actions $ \action -> do
    slot <- newEmptyMVar
    thread <- forkIO (action >>= putMVar slot)
    pure (thread, slot)
  answers <- timeout 20000000 (mapM (takeMVar . snd) slots)
  mapM_ (killThread . fst) slots
  pure answers

sharedLock :: IO Property
sharedLock = do
  lock <- newMutex
  total <- newIORef (0 :: Int)
  done <- together $ replicate 8 $ replicateM_ 2000 $ do
    _ <- lockMutex lock
    held <- readIORef total
    writeIORef total (held + 1)
    unlockMutex lock
  counted <- readIORef total
  pure (conjoin [counterexample "a thread never got the lock" (done === Just (replicate 8 ())), counted === 16000])

manyEnds :: IO Property
manyEnds = conjoin <$> mapM trial [1, 2, 7, 64]
 where
  trial bound = do
    channel <- newChannel bound
    let sender from = [] <$ forM_ [from * 1000 .. from * 1000 + 499] (sendTo channel . number)
        receiver got = receiveFrom channel >>= maybe (pure got) (\value -> receiver (numberOf value : got))
    ended <- newEmptyMVar
    _ <- forkIO (together (replicate 5 (receiver [])) >>= putMVar ended)
    sent <- together (map sender [0 .. 3])
    closeChannel channel
    received <- takeMVar ended
    pure $ conjoin
      [ counterexample ("senders stuck at bound " <> show bound) (fmap length sent === Just 4)
      , fmap (sum . concat) received === Just (sum [from * 1000 + n | from <- [0 .. 3], n <- [0 .. 499]])
      , fmap (length . concat) received === Just 2000
      ]

stoppedWaiters :: IO Property
stoppedWaiters = conjoin <$> replicateM 200 round'
 where
  round' = do
    channel <- newChannel 4
    slots <- replicateM 6 $ do
      slot <- newEmptyMVar
      thread <- forkIO (receiveFrom channel >>= putMVar slot)
      pure (thread, slot)
    threadDelay 50
    let (doomed, kept) = splitAt 3 slots
    stopping <- newEmptyMVar
    _ <- forkIO (mapM_ (killThread . fst) doomed >> putMVar stopping ())
    forM_ [1 .. 6] (sendTo' channel)
    takeMVar stopping
    answers <- timeout 5000000 (mapM (takeMVar . snd) kept)
    mapM_ (killThread . fst) kept
    pure (counterexample "a receiver waits beside an item" (fmap length answers === Just 3))
  sendTo' channel n = timeout 1000000 (sendTo channel (number n))

expiringWaits :: IO Property
expiringWaits = do
  channel <- newChannel 2
  lock <- newMutex
  taken <- newIORef (0 :: Int)
  let impatient left = when (left > (0 :: Int)) $ do
        found <- receiveFromWithin 1 channel
        case found of
          Just (Just _) -> atomicModifyIORef' taken (\n -> (n + 1, ()))
          _ -> pure ()
        locked <- lockMutexWithin 1 lock
        when (locked == IoDone True) (() <$ unlockMutex lock)
        impatient (left - 1)
      patient = receiveFrom channel >>= maybe (pure ()) (const (atomicModifyIORef' taken (\n -> (n + 1, ())) >> patient))
      sender = forM_ [1 .. 300 :: Int] $ \n -> sendTo channel (number n) >> when (n `mod` 50 == 0) (threadDelay 1500)
  finished <- newEmptyMVar
  _ <- forkIO (together (patient : replicate 4 (impatient 100)) >>= putMVar finished)
  sent <- together [sender, sender]
  closeChannel channel
  ended <- takeMVar finished
  count <- readIORef taken
  free <- timeout 1000000 (lockMutex lock)
  pure (conjoin [sent === Just [(), ()], ended === Just (replicate 5 ()), count === 600, free === Just (IoDone ())])

closing :: IO Property
closing = do
  empty <- newChannel 1
  full <- newChannel 1
  _ <- sendTo full (number 0)
  answered <- newEmptyMVar
  _ <- forkIO $ do
    answers <- together (replicate 4 (IoDone . fmap numberOf <$> receiveFrom empty) <> replicate 4 (fmap (const Nothing) <$> sendTo full (number 1)))
    putMVar answered answers
  threadDelay 20000
  closeChannel empty
  closeChannel full
  answers <- takeMVar answered
  pure (answers === Just (replicate 4 (IoDone Nothing) <> replicate 4 (IoFailed "the channel is closed")))
