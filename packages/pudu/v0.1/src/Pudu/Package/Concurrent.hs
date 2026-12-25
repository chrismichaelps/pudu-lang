{-| @Package.Concurrent — bounded concurrent map over independent work

    `forConcurrently limit items work` runs `work` on each item in its own
    thread, at most `limit` at a time, and returns the results in item order.
    If any item throws, the first exception in item order is rethrown after
    every thread has finished.

    `inOrderConcurrently limit items work present` also hands each result to
    `present` in item order, as soon as it and all before it are known. An
    exception is rethrown at its item, after the earlier ones were presented.

    An `Asking` answers questions named by a key, each asked once: `begin`
    starts one in the background, `await` returns its answer, starting it if
    need be, and `stop` ends those still running. -}
module Pudu.Package.Concurrent
  ( forConcurrently
  , inOrderConcurrently
  , concurrentLimit
  , Asking
  , newAsking
  , begin
  , await
  , stop
  ) where

import Control.Concurrent (ThreadId, forkIO, killThread)
import Control.Concurrent.MVar (MVar, modifyMVar, newEmptyMVar, newMVar, putMVar, readMVar, takeMVar)
import Control.Concurrent.QSem (QSem, newQSem, signalQSem, waitQSem)
import Control.Exception (SomeException, bracket_, throwIO, try)
import Control.Monad (forM)
import qualified Data.Map.Strict as Map

{-| Maximum number of fetches or copies in flight during one install. -}
concurrentLimit :: Int
concurrentLimit = 8

forConcurrently :: Int -> [a] -> (a -> IO b) -> IO [b]
forConcurrently _ [] _ = pure []
forConcurrently _ [item] work = (: []) <$> work item
forConcurrently limit items work = do
  results <- startAll limit items work >>= mapM takeMVar
  mapM settle results

inOrderConcurrently :: Int -> [a] -> (a -> IO b) -> (b -> IO c) -> IO [c]
inOrderConcurrently limit items work present =
  startAll limit items work >>= mapM (\slot -> takeMVar slot >>= settle >>= present)

startAll :: Int -> [a] -> (a -> IO b) -> IO [MVar (Either SomeException b)]
startAll limit items work = do
  gate <- newQSem (max 1 limit)
  forM items $ \item -> do
    slot <- newEmptyMVar
    _ <- forkIO (bracket_ (waitQSem gate) (signalQSem gate) (try (work item)) >>= putMVar slot)
    pure slot

settle :: Either SomeException b -> IO b
settle = either throwIO pure

data Asking key answer = Asking
  { askingWork :: !(key -> IO answer)
  , askingGate :: !QSem
  , askingAnswers :: !(MVar (Map.Map key (ThreadId, MVar (Either SomeException answer))))
  }

newAsking :: (key -> IO answer) -> IO (Asking key answer)
newAsking work = Asking work <$> newQSem concurrentLimit <*> newMVar Map.empty

begin :: Ord key => Asking key answer -> key -> IO ()
begin asking key = () <$ slotFor asking key

await :: Ord key => Asking key answer -> key -> IO answer
await asking key = slotFor asking key >>= readMVar >>= settle

stop :: Asking key answer -> IO ()
stop asking = readMVar (askingAnswers asking) >>= mapM_ (killThread . fst)

slotFor :: Ord key => Asking key answer -> key -> IO (MVar (Either SomeException answer))
slotFor asking key = modifyMVar (askingAnswers asking) $ \answers -> case Map.lookup key answers of
  Just (_, slot) -> pure (answers, slot)
  Nothing -> do
    slot <- newEmptyMVar
    let gate = askingGate asking
    thread <- forkIO (try (bracket_ (waitQSem gate) (signalQSem gate) (askingWork asking key)) >>= putMVar slot)
    pure (Map.insert key (thread, slot) answers, slot)
