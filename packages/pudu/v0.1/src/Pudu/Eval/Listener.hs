{-# LANGUAGE CPP #-}

{-| @Eval.Listener.Module — listening sockets, opened here or kept by a watcher

    A watcher starts a program again and again. A program that opened its own
    listening socket would close it at every stop, and a request sent before
    the next start would be refused. The watcher opens the socket instead and
    hands the program a descriptor of it, so what arrives between two starts
    waits for the second. -}
module Pudu.Eval.Listener
  ( Lender
  , addressFor
  , openListener
  , ownSocket
  , borrowListener
  , lenderVariable
  , withLender
  , nextBorrower
  , releaseUnclaimed
  , releaseAll
  ) where

import Control.Exception (bracketOnError)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Network.Socket as Net
import Pudu.Eval.Io (trySynchronous)
#if defined(PUDU_POSIX_SIGNALS)
import Control.Concurrent (forkIO, killThread)
import Control.Concurrent.MVar (MVar, modifyMVar, modifyMVar_, newMVar)
import Control.Exception (bracket, finally)
import Control.Monad (forever, void)
import qualified Data.ByteString as ByteString
import qualified Data.ByteString.Char8 as Char8
import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import qualified Data.Text.Encoding as Encoding
import Data.Word (Word64)
import GHC.Clock (getMonotonicTimeNSec)
import qualified Network.Socket.ByteString as NetBytes
import Text.Read (readMaybe)
#endif

{-| Where a program is told a watcher keeps its listening sockets. -}
lenderVariable :: String
lenderVariable = "PUDU_WATCH_LISTENERS"

{-| The address a host and port name.

    Asked of the resolver rather than parsed here, so a name, a numeric
    address, and either family of address all arrive the same way. A library
    that read the text itself would have to decide what a name meant, which is
    a question only the machine's own configuration can answer. -}
addressFor :: Bool -> String -> Int -> IO (Either Text Net.AddrInfo)
addressFor passive host port = do
  let hints =
        Net.defaultHints
          { Net.addrSocketType = Net.Stream
          , Net.addrFlags = if passive then [Net.AI_PASSIVE] else []
          }
      wanted = if passive && null host then Nothing else Just host
  found <- trySynchronous (Net.getAddrInfo (Just hints) wanted (Just (show port)))
  pure $ case found of
    Left problem -> Left (Text.pack (show problem))
    Right [] -> Left (Text.pack ("no address for " <> host <> ":" <> show port))
    Right (address : _) -> Right address

{-| Make a socket that the processes this program starts do not inherit.

    A process that inherits one holds its address, or its connection, for as
    long as that process runs, whatever this program closes. A connection that
    was accepted is made so by the accept itself, and needs no second call. -}
ownSocket :: IO Net.Socket -> IO Net.Socket
ownSocket make = do
  socket <- make
  Net.withFdSocket socket Net.setCloseOnExecIfNeeded
  pure socket

{-| Open an endpoint that waits for connections.

    The address is marked reusable before it is bound. Without that, an
    endpoint that has just closed keeps its port reserved while the operating
    system waits out the connections that may still be in flight, and a server
    restarted inside that window cannot bind the port it just had. -}
openListener :: Text -> Int -> Int -> IO (Either Text Net.Socket)
openListener host port backlog = do
  resolved <- addressFor True (Text.unpack host) port
  case resolved of
    Left problem -> pure (Left problem)
    Right address -> do
      attempted <- trySynchronous $
        bracketOnError (ownSocket (Net.openSocket address)) Net.close $ \socket -> do
          Net.setSocketOption socket Net.ReuseAddr 1
          Net.bind socket (Net.addrAddress address)
          Net.listen socket backlog
          pure socket
      pure (either (Left . Text.pack . show) Right attempted)

#if defined(PUDU_POSIX_SIGNALS)

{-| The sockets kept, each under the host and port asked for and which of the
    program's requests for that port it answers, with the start that last
    asked. Only port 0 is asked for more than once: each request is another
    port the system chooses. -}
newtype Lender = Lender (MVar Kept)

data Kept = Kept
  { keptStart :: !Int
  , keptBegan :: !Word64
  -- ^ When the running start began, in monotonic nanoseconds.
  , keptSlowest :: !Word64
  -- ^ The longest any start has taken to ask for its first socket.
  , keptSockets :: !(Map (Text, Int, Int) (Net.Socket, Int))
  }

{-| Keep listening sockets for the programs told of this path while the action
    runs. Nothing is kept when the path cannot be listened on, and a program
    that finds no lender opens its own. -}
withLender :: FilePath -> (Lender -> IO a) -> IO a
withLender path action = do
  lender <- Lender <$> newMVar (Kept 0 0 0 Map.empty)
  opened <- trySynchronous $
    bracketOnError (ownSocket (Net.socket Net.AF_UNIX Net.Stream Net.defaultProtocol)) Net.close $ \socket -> do
      Net.bind socket (Net.SockAddrUnix path)
      Net.listen socket requestBacklog
      pure socket
  (case opened of
    Left _ -> action lender
    Right socket -> bracket (forkIO (serve lender socket)) killThread (const (action lender)) `finally` Net.close socket)
    `finally` releaseAll lender
 where
  serve lender socket = forever $ do
    accepted <- trySynchronous (Net.accept socket)
    case accepted of
      Left _ -> pure ()
      Right (connection, _) -> void . forkIO $
        void (trySynchronous (answer lender connection)) `finally` Net.close connection

answer :: Lender -> Net.Socket -> IO ()
answer lender connection = do
  asked <- readRequest connection ByteString.empty
  case asked of
    Nothing -> pure ()
    Just (host, port, backlog, nth) -> do
      found <- keep lender host port backlog nth
      case found of
        Left problem -> NetBytes.sendAll connection (refusedMark <> Encoding.encodeUtf8 problem)
        Right socket -> do
          NetBytes.sendAll connection grantedMark
          Net.withFdSocket socket (Net.sendFd connection)

{-| The socket for a request: the one kept, or one opened now. A socket kept
    from an earlier start on the same port under another host is closed first,
    since it can stop this one from opening. -}
keep :: Lender -> Text -> Int -> Int -> Int -> IO (Either Text Net.Socket)
keep (Lender held) host port backlog nth = modifyMVar held $ \found -> do
  asked <- getMonotonicTimeNSec
  let key = (host, port, nth)
      start = keptStart found
      first = all ((< start) . snd) (keptSockets found)
      kept = if first then found {keptSlowest = max (keptSlowest found) (asked - keptBegan found)} else found
      stale (_, other, _) (_, claimed) = port /= 0 && other == port && claimed < start
  case Map.lookup key (keptSockets kept) of
    Just (socket, _) -> do
      Net.listen socket backlog
      pure (kept {keptSockets = Map.insert key (socket, start) (keptSockets kept)}, Right socket)
    Nothing -> do
      let (closing, staying) = Map.partitionWithKey stale (keptSockets kept)
      mapM_ (Net.close . fst) closing
      opened <- openListener host port backlog
      pure $ case opened of
        Left problem -> (kept {keptSockets = staying}, Left problem)
        Right socket -> (kept {keptSockets = Map.insert key (socket, start) staying}, Right socket)

{-| The next program is starting; what it asks for is claimed anew. -}
nextBorrower :: Lender -> IO ()
nextBorrower (Lender held) = modifyMVar_ held $ \kept -> do
  now <- getMonotonicTimeNSec
  pure kept {keptStart = keptStart kept + 1, keptBegan = now}

{-| Close what the running program has not asked for in the time it has: an
    address an earlier start listened on and this one does not.

    A start compiles the program before it listens, so the time it has grows
    with the program: it is measured on the starts before it. -}
releaseUnclaimed :: Lender -> IO ()
releaseUnclaimed (Lender held) = modifyMVar_ held $ \kept -> do
  now <- getMonotonicTimeNSec
  let (staying, closing) = Map.partition ((== keptStart kept) . snd) (keptSockets kept)
  if now - keptBegan kept <= claimAllowance (keptSlowest kept) then pure kept else do
    mapM_ (Net.close . fst) closing
    pure kept {keptSockets = staying}

{-| How long a start has to ask for the sockets kept for it, in nanoseconds,
    where the slowest one so far took the time given. -}
claimAllowance :: Word64 -> Word64
claimAllowance slowest = shortestClaim + 2 * slowest

shortestClaim :: Word64
shortestClaim = 10000000000

{-| Close every socket, so a request is refused instead of waiting for a
    program that is not coming back by itself. -}
releaseAll :: Lender -> IO ()
releaseAll (Lender held) = modifyMVar_ held $ \kept -> do
  mapM_ (Net.close . fst) (keptSockets kept)
  pure kept {keptSockets = Map.empty}

{-| Ask the lender at a path for a listening socket: nothing when there is no
    lender to ask, else the socket or why it could not be opened. -}
borrowListener :: FilePath -> Text -> Int -> Int -> Int -> IO (Maybe (Either Text Net.Socket))
borrowListener path host port backlog nth = do
  asked <- trySynchronous $
    bracket (ownSocket (Net.socket Net.AF_UNIX Net.Stream Net.defaultProtocol)) Net.close $ \socket -> do
      Net.connect socket (Net.SockAddrUnix path)
      NetBytes.sendAll socket (Char8.unlines [Encoding.encodeUtf8 host, shown port, shown backlog, shown nth])
      mark <- NetBytes.recv socket 1
      if mark == grantedMark
        then Net.recvFd socket >>= \descriptor -> if descriptor < 0 then pure Nothing else Just . Right <$> adopted descriptor
        else if mark == refusedMark
          then Just . Left . Encoding.decodeUtf8Lenient <$> readAll socket ByteString.empty
          else pure Nothing
  pure (either (const Nothing) id asked)
 where
  shown = Char8.pack . show
  adopted descriptor = do
    Net.setNonBlockIfNeeded descriptor
    ownSocket (Net.mkSocket descriptor)

readRequest :: Net.Socket -> ByteString.ByteString -> IO (Maybe (Text, Int, Int, Int))
readRequest socket held
  | Char8.count '\n' held >= requestLines = pure $ case Char8.lines held of
      host : numbers | Just [port, backlog, nth] <- mapM (readMaybe . Char8.unpack) numbers ->
        Just (Encoding.decodeUtf8Lenient host, port, backlog, nth)
      _ -> Nothing
  | ByteString.length held > requestLimit = pure Nothing
  | otherwise = do
      more <- NetBytes.recv socket requestLimit
      if ByteString.null more then pure Nothing else readRequest socket (held <> more)

readAll :: Net.Socket -> ByteString.ByteString -> IO ByteString.ByteString
readAll socket held = do
  more <- NetBytes.recv socket requestLimit
  if ByteString.null more then pure held else readAll socket (held <> more)

{-| The first byte of an answer: the descriptor follows, or the reason does. -}
grantedMark, refusedMark :: ByteString.ByteString
grantedMark = "+"
refusedMark = "-"

requestLines, requestLimit, requestBacklog :: Int
requestLines = 4
requestLimit = 4096
requestBacklog = 16

#else

{-| A descriptor cannot be handed over here: every program opens its own. -}
data Lender = Lender

withLender :: FilePath -> (Lender -> IO a) -> IO a
withLender _ action = action Lender

nextBorrower, releaseUnclaimed, releaseAll :: Lender -> IO ()
nextBorrower Lender = pure ()
releaseUnclaimed Lender = pure ()
releaseAll Lender = pure ()

borrowListener :: FilePath -> Text -> Int -> Int -> Int -> IO (Maybe (Either Text Net.Socket))
borrowListener _ _ _ _ _ = pure Nothing

#endif
