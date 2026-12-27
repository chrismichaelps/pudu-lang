{-| @Eval.Socket.Module — network endpoints the program has open -}
module Pudu.Eval.Socket
  ( SocketStore
  , acceptOn
  , awaitOn
  , readableWithin
  , closeSocketStore
  , closeSocketAt
  , connectTo
  , connectToWithin
  , listenOn
  , localPortOf
  , newSocketStore
  , peerOf
  , receiveFrom
  , receiveFromWithin
  , sendOn
  , sendOnWithin
  , shutdownWriteAt
  , takeSocket
  , udpBindOn
  , udpSendToOn
  , udpRecvFromWithinOn
  , unixListenOn
  , unixConnectTo
  , resolveHostAddresses
  , setNoDelayAt
  , setKeepAliveAt
  ) where

import Control.Concurrent (threadWaitRead)
import Control.Exception (IOException, SomeException, bracketOnError, try)
import qualified Data.ByteString as ByteString
import qualified Data.ByteString.Char8 as Char8
import Data.IORef (IORef, atomicModifyIORef', newIORef, readIORef)
import Data.IntMap.Strict (IntMap)
import qualified Data.IntMap.Strict as IntMap
import Data.List (nub)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (isJust, mapMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Network.Socket as Net
import qualified Network.Socket.ByteString as NetBytes
import Pudu.Eval.Io (IoOutcome (..), trySynchronous)
import Pudu.Eval.Listener (borrowListener, lenderVariable, openListener, ownSocket)
import qualified System.Directory as Directory
import System.Environment (lookupEnv)
import qualified System.Timeout as Timeout

{-| Every endpoint one evaluation has open. The store is shared by captured
    frames and child threads but never by independent evaluations. -}
data SocketStore = SocketStore
  { socketTable :: !(IORef (IntMap Net.Socket))
  , socketNextToken :: !(IORef Int)
  , socketAsked :: !(IORef (Map (Text, Int) [Int]))
  -- ^ What this evaluation has listened on through a watcher, under the
  -- address asked for.
  }

newSocketStore :: IO SocketStore
newSocketStore = SocketStore <$> newIORef IntMap.empty <*> newIORef 1 <*> newIORef Map.empty

remember :: SocketStore -> Net.Socket -> IO Int
remember store socket = do
  token <- atomicModifyIORef' (socketNextToken store) (\value -> (value + 1, value))
  atomicModifyIORef' (socketTable store) (\table -> (IntMap.insert token socket table, ()))
  pure token

lookupSocket :: SocketStore -> Int -> IO (Maybe Net.Socket)
lookupSocket store token = IntMap.lookup token <$> readIORef (socketTable store)

{-| Open an endpoint that waits for connections, or take the one a watcher
    keeps for this program. A port this program is still listening on is not
    asked of the watcher again: opening it a second time is refused as it
    would be without one. -}
listenOn :: SocketStore -> Text -> Int -> Int -> IO (IoOutcome Int)
listenOn store host port backlog = do
  watcher <- lookupEnv lenderVariable
  case watcher of
    Just path | not (null path) -> do
      table <- readIORef (socketTable store)
      earlier <- Map.findWithDefault [] address <$> readIORef (socketAsked store)
      let open = port /= 0 && any (`IntMap.member` table) earlier
          nth = if port == 0 then length earlier else 0
      borrowed <- if open then pure Nothing else borrowListener path host port backlog nth
      opened <- maybe (openListener host port backlog) pure borrowed >>= settled
      case opened of
        IoDone token -> atomicModifyIORef' (socketAsked store) (\asked -> (Map.insertWith (<>) address [token] asked, ()))
        IoFailed _ -> pure ()
      pure opened
    _ -> openListener host port backlog >>= settled
 where
  address = (host, port)
  settled = either (pure . IoFailed) (fmap IoDone . remember store)

{-| Wait for the next connection and answer the token naming it. -}
acceptOn :: SocketStore -> Int -> IO (IoOutcome Int)
acceptOn store token = withSocket store token $ \socket -> do
  attempted <- trySynchronous (Net.accept socket)
  case attempted of
    Left problem -> pure (IoFailed (Text.pack (show problem)))
    Right (connection, _) -> do
      _ <- trySynchronous (Net.setSocketOption connection Net.NoDelay 1)
      IoDone <$> remember store connection

{-| Open a connection to somewhere else. -}
connectTo :: SocketStore -> Text -> Int -> IO (IoOutcome Int)
connectTo store host port = connectToWithin store host port (-1)

{-| Open a connection, interrupting resolution or connection when the operation
    budget is exhausted. A negative budget retains the unbounded primitive. -}
connectToWithin :: SocketStore -> Text -> Int -> Integer -> IO (IoOutcome Int)
connectToWithin store host port millis = do
  attempted <- attemptWithin millis $ do
    resolved <- addressForRaw False (Text.unpack host) port
    case resolved of
      Left problem -> pure (Left problem)
      Right address ->
        Right
          <$> bracketOnError
            (ownSocket (Net.openSocket address))
            Net.close
            ( \socket -> do
                _ <- trySynchronous (Net.setSocketOption socket Net.NoDelay 1)
                Net.connect socket (Net.addrAddress address)
                pure socket
            )
  case attempted of
    Left problem -> pure (IoFailed (Text.pack (show problem)))
    Right Nothing -> pure (IoFailed timeoutMessage)
    Right (Just (Left problem)) -> pure (IoFailed problem)
    Right (Just (Right socket)) -> IoDone <$> remember store socket

{-| Send bytes, and keep sending until every one of them has gone.

    A single write is permitted to take fewer bytes than it was offered, so a
    sender that wrote once and moved on would silently truncate exactly the
    large messages it was most important not to. -}
sendOn :: SocketStore -> Int -> ByteString.ByteString -> IO (IoOutcome ())
sendOn store token payload = sendOnWithin store token payload (-1)

sendOnWithin :: SocketStore -> Int -> ByteString.ByteString -> Integer -> IO (IoOutcome ())
sendOnWithin store token payload millis = do
  found <- lookupSocket store token
  case found of
    Nothing -> pure (IoFailed "the endpoint is closed")
    Just socket -> do
      attempted <- attemptWithin millis (NetBytes.sendAll socket payload)
      case attempted of
        Left problem -> pure (IoFailed (Text.pack (show problem)))
        Right Nothing -> invalidateSocket store token >> pure (IoFailed timeoutMessage)
        Right (Just ()) -> pure (IoDone ())

{-| Read at most the requested count of bytes.

    Nothing means the other end has closed and will send no more, which is a
    different answer from an empty read: a reader that could not tell them
    apart would either stop on a slow peer or never stop on a finished one. -}
receiveFrom :: SocketStore -> Int -> Int -> IO (IoOutcome (Maybe ByteString.ByteString))
receiveFrom store token count = receiveFromWithin store token count (-1)

receiveFromWithin :: SocketStore -> Int -> Int -> Integer -> IO (IoOutcome (Maybe ByteString.ByteString))
receiveFromWithin store token count millis
  | count <= 0 = pure (IoDone (Just ByteString.empty))
  | otherwise = do
      found <- lookupSocket store token
      case found of
        Nothing -> pure (IoFailed "the endpoint is closed")
        Just socket -> do
          attempted <- attemptWithin millis (NetBytes.recv socket count)
          case attempted of
            Left problem -> pure (IoFailed (Text.pack (show problem)))
            Right Nothing -> invalidateSocket store token >> pure (IoFailed timeoutMessage)
            Right (Just chunk)
              | ByteString.null chunk -> pure (IoDone Nothing)
              | otherwise -> pure (IoDone (Just chunk))

{-| Wait until a read would answer at once, taking nothing. Unlike a read whose
    budget is spent, a wait that finds nothing leaves the endpoint as it was. -}
awaitOn :: SocketStore -> Int -> Integer -> IO (IoOutcome Bool)
awaitOn store token millis = withSocket store token (`readableWithin` millis)

{-| Whether a socket has something to read within a budget. No budget at all is
    still long enough to look once. -}
readableWithin :: Net.Socket -> Integer -> IO (IoOutcome Bool)
readableWithin socket millis = do
  attempted <- attemptWithin (if millis == 0 then 1 else millis) (Net.withFdSocket socket (threadWaitRead . fromIntegral))
  pure $ case attempted of
    Left problem -> IoFailed (Text.pack (show problem))
    Right found -> IoDone (isJust found)

{-| Say that nothing more will be sent, while still reading what arrives.

    This is what tells the other end that a request is complete where the
    protocol marks the end of a message by the sender closing. Closing outright
    would also discard the reply. -}
shutdownWriteAt :: SocketStore -> Int -> IO (IoOutcome ())
shutdownWriteAt store token = withSocket store token $ \socket -> do
  attempted <- try (Net.shutdown socket Net.ShutdownSend) :: IO (Either IOException ())
  pure $ case attempted of
    Left problem -> IoFailed (Text.pack (show problem))
    Right () -> IoDone ()

{-| Who is at the other end, as text. -}
peerOf :: SocketStore -> Int -> IO (IoOutcome Text)
peerOf store token = withSocket store token $ \socket -> do
  attempted <- trySynchronous (Net.getPeerName socket)
  pure $ case attempted of
    Left problem -> IoFailed (Text.pack (show problem))
    Right address -> IoDone (Text.pack (show address))

{-| Which port an endpoint is actually on.

    Binding to port zero asks the operating system to choose one, which is how
    a test starts a server without picking a number that something else on the
    machine may already hold. The choice is only knowable by asking. -}
localPortOf :: SocketStore -> Int -> IO (IoOutcome Int)
localPortOf store token = withSocket store token $ \socket -> do
  attempted <- trySynchronous (Net.getSocketName socket)
  pure $ case attempted of
    Left problem -> IoFailed (Text.pack (show problem))
    Right address -> pure' (portOf address)
 where
  pure' found = case found of
    Just port -> IoDone port
    Nothing -> IoFailed "the endpoint has no port"

portOf :: Net.SockAddr -> Maybe Int
portOf address = case address of
  Net.SockAddrInet port _ -> Just (fromIntegral port)
  Net.SockAddrInet6 port _ _ _ -> Just (fromIntegral port)
  _ -> Nothing

{-| Close an endpoint and forget its token.

    Closing one already closed is not a failure, for the reason a bracket's
    close is not: a caller who closed early should not be reported against for
    the scope doing what it promised. -}
closeSocketAt :: SocketStore -> Int -> IO (IoOutcome ())
closeSocketAt store token = do
  taken <-
    atomicModifyIORef' (socketTable store) $ \table ->
      (IntMap.delete token table, IntMap.lookup token table)
  case taken of
    Nothing -> pure (IoDone ())
    Just socket -> do
      attempted <- trySynchronous (Net.close socket)
      pure $ case attempted of
        Left problem -> IoFailed (Text.pack (show problem))
        Right () -> IoDone ()

{-| Close everything still open, so a program that ended holding an endpoint
    releases the port rather than leaving it held until the process is reaped. -}
closeSocketStore :: SocketStore -> IO ()
closeSocketStore store = do
  table <- atomicModifyIORef' (socketTable store) (\current -> (IntMap.empty, current))
  mapM_ closeQuietly (IntMap.elems table)
 where
  closeQuietly socket = do
    _ <- trySynchronous (Net.close socket)
    pure ()

withSocket :: SocketStore -> Int -> (Net.Socket -> IO (IoOutcome a)) -> IO (IoOutcome a)
withSocket store token action = do
  found <- lookupSocket store token
  case found of
    Nothing -> pure (IoFailed "the endpoint is closed")
    Just socket -> action socket

addressForRaw :: Bool -> String -> Int -> IO (Either Text Net.AddrInfo)
addressForRaw passive host port = do
  let hints =
        Net.defaultHints
          { Net.addrSocketType = Net.Stream
          , Net.addrFlags = if passive then [Net.AI_PASSIVE] else []
          }
      wanted = if passive && null host then Nothing else Just host
  found <- Net.getAddrInfo (Just hints) wanted (Just (show port))
  pure $ case found of
    [] -> Left (Text.pack ("no address for " <> host <> ":" <> show port))
    address : _ -> Right address

attemptWithin :: Integer -> IO a -> IO (Either SomeException (Maybe a))
attemptWithin millis action
  | millis < 0 = fmap (fmap Just) (trySynchronous action)
  | otherwise = trySynchronous (Timeout.timeout (microseconds millis) action)

microseconds :: Integer -> Int
microseconds millis =
  fromInteger (min (toInteger (maxBound :: Int)) (max 0 millis * 1000))

timeoutMessage :: Text
timeoutMessage = "operation timed out"

invalidateSocket :: SocketStore -> Int -> IO ()
invalidateSocket store token = do
  _ <- closeSocketAt store token
  pure ()

{-| Transfer ownership to a protocol upgrade. The plain token is retired before
    the handshake starts; the recipient must close on every failure path. -}
takeSocket :: SocketStore -> Int -> IO (Maybe Net.Socket)
takeSocket store token = atomicModifyIORef' (socketTable store) $ \table ->
  (IntMap.delete token table, IntMap.lookup token table)

{-| Bind a UDP datagram socket on host:port. -}
udpBindOn :: SocketStore -> Text -> Int -> IO (IoOutcome Int)
udpBindOn store host port
  | port < 0 || port > 65535 = pure (IoFailed "UDP port out of range")
  | otherwise = do
      let hints = Net.defaultHints {Net.addrSocketType = Net.Datagram, Net.addrFlags = [Net.AI_PASSIVE]}
          wanted = if Text.null host then Nothing else Just (Text.unpack host)
      found <- trySynchronous (Net.getAddrInfo (Just hints) wanted (Just (show port)))
      case found of
        Left err -> pure (IoFailed (Text.pack (show err)))
        Right [] -> pure (IoFailed ("no address for " <> host))
        Right (addr : _) -> do
          attempted <- trySynchronous $ bracketOnError (ownSocket (Net.openSocket addr)) Net.close $ \sock -> do
            Net.setSocketOption sock Net.ReuseAddr 1
            Net.bind sock (Net.addrAddress addr)
            pure sock
          case attempted of
            Left err -> pure (IoFailed (Text.pack (show err)))
            Right sock -> IoDone <$> remember store sock

{-| Send a UDP datagram to host:port. -}
udpSendToOn :: SocketStore -> Int -> Text -> Int -> ByteString.ByteString -> IO (IoOutcome Int)
udpSendToOn store token host port payload
  | port < 0 || port > 65535 = pure (IoFailed "UDP port out of range")
  | otherwise = withSocket store token $ \sock -> do
      let hints = Net.defaultHints {Net.addrSocketType = Net.Datagram}
      found <- trySynchronous (Net.getAddrInfo (Just hints) (Just (Text.unpack host)) (Just (show port)))
      case found of
        Left err -> pure (IoFailed (Text.pack (show err)))
        Right [] -> pure (IoFailed ("no address for " <> host))
        Right (addr : _) -> do
          sent <- trySynchronous (NetBytes.sendTo sock payload (Net.addrAddress addr))
          pure $ case sent of
            Left err -> IoFailed (Text.pack (show err))
            Right n -> IoDone n

{-| Receive a UDP datagram with timeout, returning "<peer>\n<payload>" bytes. -}
udpRecvFromWithinOn :: SocketStore -> Int -> Int -> Integer -> IO (IoOutcome ByteString.ByteString)
udpRecvFromWithinOn store token maxBytes millis = withSocket store token $ \sock -> do
  let cap = max 1 (min 65535 maxBytes)
  attempted <- attemptWithin millis (NetBytes.recvFrom sock cap)
  pure $ case attempted of
    Left err -> IoFailed (Text.pack (show err))
    Right Nothing -> IoFailed timeoutMessage
    Right (Just (datagram, peerAddr)) ->
      let prefix = Char8.pack (show peerAddr <> "\n")
       in IoDone (prefix <> datagram)

{-| Bind and listen on a Unix domain stream socket (restricted to owner 0600). -}
unixListenOn :: SocketStore -> Text -> Int -> IO (IoOutcome Int)
unixListenOn store path backlog
  | Text.null path || Text.length path >= 100 || Text.any (== '\0') path =
      pure (IoFailed "Unix socket path length invalid")
  | otherwise = do
      let cpath = Text.unpack path
      attempted <- trySynchronous $ bracketOnError (ownSocket (Net.socket Net.AF_UNIX Net.Stream Net.defaultProtocol)) Net.close $ \sock -> do
        Net.bind sock (Net.SockAddrUnix cpath)
        Directory.setPermissions cpath (Directory.emptyPermissions {Directory.readable = True, Directory.writable = True})
        Net.listen sock (max 1 backlog)
        pure sock
      case attempted of
        Left err -> pure (IoFailed (Text.pack (show err)))
        Right sock -> IoDone <$> remember store sock

{-| Connect to a Unix domain stream socket. -}
unixConnectTo :: SocketStore -> Text -> IO (IoOutcome Int)
unixConnectTo store path
  | Text.null path || Text.length path >= 100 || Text.any (== '\0') path =
      pure (IoFailed "Unix socket path length invalid")
  | otherwise = do
      attempted <- trySynchronous $ bracketOnError (ownSocket (Net.socket Net.AF_UNIX Net.Stream Net.defaultProtocol)) Net.close $ \sock -> do
        Net.connect sock (Net.SockAddrUnix (Text.unpack path))
        pure sock
      case attempted of
        Left err -> pure (IoFailed (Text.pack (show err)))
        Right sock -> IoDone <$> remember store sock

{-| Resolve a hostname to newline-separated deduplicated numeric IP addresses. -}
resolveHostAddresses :: Text -> IO (IoOutcome Text)
resolveHostAddresses host = do
  let hints = Net.defaultHints {Net.addrSocketType = Net.Stream}
  found <- trySynchronous (Net.getAddrInfo (Just hints) (Just (Text.unpack host)) Nothing)
  case found of
    Left err -> pure (IoFailed (Text.pack (show err)))
    Right [] -> pure (IoFailed ("no address for " <> host))
    Right addrs -> do
      names <- mapM (\a -> fst <$> Net.getNameInfo [Net.NI_NUMERICHOST] True False (Net.addrAddress a)) addrs
      let ips = nub (map Text.pack (mapMaybe id names))
      pure $ if null ips then IoFailed "no address resolved" else IoDone (Text.intercalate "\n" ips)

{-| Set TCP_NODELAY on a socket. -}
setNoDelayAt :: SocketStore -> Int -> Bool -> IO (IoOutcome ())
setNoDelayAt store token enabled = withSocket store token $ \sock -> do
  attempted <- trySynchronous (Net.setSocketOption sock Net.NoDelay (if enabled then 1 else 0))
  pure $ case attempted of
    Left err -> IoFailed (Text.pack (show err))
    Right () -> IoDone ()

{-| Set SO_KEEPALIVE on a socket. -}
setKeepAliveAt :: SocketStore -> Int -> Bool -> IO (IoOutcome ())
setKeepAliveAt store token enabled = withSocket store token $ \sock -> do
  attempted <- trySynchronous (Net.setSocketOption sock Net.KeepAlive (if enabled then 1 else 0))
  pure $ case attempted of
    Left err -> IoFailed (Text.pack (show err))
    Right () -> IoDone ()
