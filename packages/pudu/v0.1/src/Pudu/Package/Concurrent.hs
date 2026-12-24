{-| @Package.Concurrent — bounded concurrent map over independent work

    `forConcurrently limit items work` runs `work` on each item in its own
    thread, at most `limit` at a time, and returns the results in item order.
    If any item throws, the first exception in item order is rethrown after
    every thread has finished.

    `inOrderConcurrently limit items work present` also hands each result to
    `present` in item order, as soon as it and all before it are known. An
    exception is rethrown at its item, after the earlier ones were presented. -}
module Pudu.Package.Concurrent
  ( forConcurrently
  , inOrderConcurrently
  , concurrentLimit
  ) where

import Control.Concurrent (forkIO)
import Control.Concurrent.MVar (MVar, newEmptyMVar, putMVar, takeMVar)
import Control.Concurrent.QSem (newQSem, signalQSem, waitQSem)
import Control.Exception (SomeException, bracket_, throwIO, try)
import Control.Monad (forM)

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
