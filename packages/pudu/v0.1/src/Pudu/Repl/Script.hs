{-| @Repl.Script.Module — lines read before the terminal is asked for more -}
module Pudu.Repl.Script
  ( Pending
  , abandon
  , deepestScript
  , enqueue
  , nextContinuation
  , nextLine
  ) where

import Control.Monad.IO.Class (liftIO)
import Data.IORef (IORef, atomicModifyIORef', writeIORef)
import Data.Text (Text)
import Pudu.Repl.Input (readEntry)
import System.Console.Haskeline (InputT)

{-| @Repl.Script.Pending — a waiting line, or the end of the text it came from -}
data Pending
  = PendingLine !Text
  | PendingEnd

{-| Put a text's lines in front of what is waiting, so a file that reads another
    goes on after it. Whether they were taken: a text inside `deepestScript`
    others is not, and what is waiting is dropped, since a text that reads
    itself would never end. -}
enqueue :: IORef [Pending] -> [Text] -> IO Bool
enqueue waiting texts = atomicModifyIORef' waiting $ \queue ->
  if length (filter ends queue) >= deepestScript
    then ([], False)
    else (map PendingLine texts <> (PendingEnd : queue), True)
 where
  ends entry = case entry of
    PendingEnd -> True
    PendingLine _ -> False

{-| How many texts may be reading one another at once. -}
deepestScript :: Int
deepestScript = 64

abandon :: IORef [Pending] -> IO ()
abandon waiting = writeIORef waiting []

{-| The next line of an entry not begun yet. -}
nextLine :: IORef [Pending] -> Text -> InputT IO (Maybe Text)
nextLine waiting shown = do
  next <- takePending waiting
  case next of
    Nothing -> readEntry shown
    Just PendingEnd -> nextLine waiting shown
    Just (PendingLine line) -> pure (Just line)

{-| The next line of an entry already begun. A text that ends inside an entry
    ends the entry: the rest is not asked of the reader. -}
nextContinuation :: IORef [Pending] -> Text -> InputT IO (Maybe Text)
nextContinuation waiting shown = do
  next <- takePending waiting
  case next of
    Nothing -> readEntry shown
    Just PendingEnd -> pure Nothing
    Just (PendingLine line) -> pure (Just line)

takePending :: IORef [Pending] -> InputT IO (Maybe Pending)
takePending waiting = liftIO (atomicModifyIORef' waiting split)
 where
  split queue = case queue of
    [] -> ([], Nothing)
    first : rest -> (rest, Just first)
