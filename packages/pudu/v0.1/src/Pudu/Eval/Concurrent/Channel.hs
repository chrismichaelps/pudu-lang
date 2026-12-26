{-| @Eval.Concurrent.Channel — Layer 1: a queue with a bound.

    The bound is what makes a channel apply back-pressure: a queue that grew
    without limit would turn a slow consumer into unbounded memory. Senders
    waiting for room and receivers waiting for an item stand in lines of their
    own, so one item wakes one receiver. -}
module Pudu.Eval.Concurrent.Channel
  ( Channel
  , closeChannel
  , newChannel
  , pendingIn
  , receiveFrom
  , receiveFromWithin
  , sendTo
  ) where

import Control.Concurrent.STM (STM, TVar, atomically, newTVarIO, readTVar, readTVarIO, writeTVar)
import Control.Monad (unless, when)
import Data.Sequence (Seq, ViewL (..), (|>))
import qualified Data.Sequence as Seq
import Pudu.Eval.Concurrent.Line (Line, newLine, waitInLine, waitInLineWithin, wakeAll, wakeNext)
import Pudu.Eval.Io (IoOutcome (..))
import Pudu.Eval.Value (Value)

data Channel = Channel
  { channelItems :: !(TVar (Seq Value))
  , channelLimit :: !Int
  , channelClosed :: !(TVar Bool)
  , channelSenders :: !Line
  , channelReceivers :: !Line
  }

{-| A bound of zero or less is taken as one: a channel with no room could never
    be sent to, and a caller writing zero meant the smallest useful channel. -}
newChannel :: Int -> IO Channel
newChannel limit = do
  items <- newTVarIO Seq.empty
  closed <- newTVarIO False
  Channel items (max 1 limit) closed <$> newLine <*> newLine

-- | Puts an item in once there is room; a closed channel refuses it.
sendTo :: Channel -> Value -> IO (IoOutcome ())
sendTo channel value = waitInLine (channelSenders channel) $ do
  closed <- readTVar (channelClosed channel)
  items <- readTVar (channelItems channel)
  case () of
    _ | closed -> pure (Just (IoFailed "the channel is closed"))
      | Seq.length items >= channelLimit channel -> pure Nothing
      | otherwise -> do
          writeTVar (channelItems channel) (items |> value)
          wakeNext (channelReceivers channel)
          -- Room left over is the next sender's.
          when (Seq.length items + 1 < channelLimit channel) (wakeNext (channelSenders channel))
          pure (Just (IoDone ()))

-- | The next item once there is one; `Nothing` when the channel is closed and empty.
receiveFrom :: Channel -> IO (Maybe Value)
receiveFrom channel = waitInLine (channelReceivers channel) (taken channel)

-- | The same for at most `millis`, answering `Nothing` when they have passed.
receiveFromWithin :: Integer -> Channel -> IO (Maybe (Maybe Value))
receiveFromWithin millis channel = waitInLineWithin millis (channelReceivers channel) (taken channel)

taken :: Channel -> STM (Maybe (Maybe Value))
taken channel = do
  items <- readTVar (channelItems channel)
  case Seq.viewl items of
    first :< rest -> do
      writeTVar (channelItems channel) rest
      wakeNext (channelSenders channel)
      -- An item left over is the next receiver's.
      unless (Seq.null rest) (wakeNext (channelReceivers channel))
      pure (Just (Just first))
    EmptyL -> do
      closed <- readTVar (channelClosed channel)
      pure (if closed then Just Nothing else Nothing)

pendingIn :: Channel -> IO Int
pendingIn channel = Seq.length <$> readTVarIO (channelItems channel)

closeChannel :: Channel -> IO ()
closeChannel channel = atomically $ do
  writeTVar (channelClosed channel) True
  wakeAll (channelSenders channel)
  wakeAll (channelReceivers channel)
