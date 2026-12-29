{-# LANGUAGE InterruptibleFFI #-}
{-| @Eval.Handle.Module — open files, held for the length of a bracket -}
module Pudu.Eval.Handle
  ( HandleStore
  , closeHandleStore
  , closeHandleAt
  , flushHandleAt
  , openAppendHandle
  , openReadHandle
  , openWriteHandle
  , readHandleChunk
  , newHandleStore
  , seekHandleAt
  , writeHandleChunk
  ) where

import Control.Concurrent (forkIO)
import Control.Concurrent.MVar (MVar, newMVar, takeMVar, tryTakeMVar, withMVar)
import Control.Exception (IOException, catch, throwIO, try)
import qualified Data.ByteString as ByteString
import qualified Data.ByteString.Internal as ByteString.Internal
import Data.IORef (IORef, atomicModifyIORef', newIORef, readIORef)
import Data.IntMap.Strict (IntMap)
import qualified Data.IntMap.Strict as IntMap
import qualified Data.Text as Text
import Data.Word (Word8)
import Foreign.C.Error (throwErrnoIfMinus1Retry)
import Foreign.C.Types (CInt (..), CSize (..))
import Foreign.Ptr (Ptr, plusPtr)
import GHC.IO.Device (IODeviceType (Stream), devType)
import qualified GHC.IO.FD as Descriptor
import GHC.IO.Handle.FD (handleToFd, openFileBlocking)
import Pudu.Eval.Io (IoOutcome (..))
import System.IO
  ( BufferMode (BlockBuffering)
  , Handle
  , IOMode (AppendMode, ReadMode, WriteMode)
  , SeekMode (AbsoluteSeek)
  , hClose
  , hFlush
  , hSeek
  , hSetBinaryMode
  , hSetBuffering
  )
import System.Info (os)
import System.IO.Error (ioeSetLocation)
import System.Posix.Types (CSsize (..))

{-| @Eval.Handle.Open — one file the program has open, and which way.

    The direction is kept because the operations differ by it: reading from a
    handle opened for writing is a mistake worth naming rather than an error
    from the operating system about a file descriptor the program never saw.
    A pipe is read from its descriptor, and its lock is held while a read
    waits, so the descriptor stays open until that read ends. -}
data OpenHandle
  = OpenReader !Handle
  | OpenPipe !Handle !CInt !(MVar ())
  | OpenWriter !Handle

{-| Every handle one evaluation has open, keyed by its opaque token.

    The environment carries this store by identity, so copied frames and child
    threads observe the same close while concurrent evaluations remain
    isolated. -}
data HandleStore = HandleStore
  { handleTable :: !(IORef (IntMap OpenHandle))
  , handleNextToken :: !(IORef Int)
  }

{-| Allocate an isolated handle store. Tokens are never reused within it. -}
newHandleStore :: IO HandleStore
newHandleStore = HandleStore <$> newIORef IntMap.empty <*> newIORef 1

{-| Open a file for reading, answering the token that names it. -}
openReadHandle :: HandleStore -> FilePath -> IO (IoOutcome Int)
openReadHandle store path = openWith store path ReadMode readerOf

{-| Open a file for writing, replacing whatever it held. -}
openWriteHandle :: HandleStore -> FilePath -> IO (IoOutcome Int)
openWriteHandle store path = openWith store path WriteMode (pure . OpenWriter)

{-| Open a file for writing after what it already holds. -}
openAppendHandle :: HandleStore -> FilePath -> IO (IoOutcome Int)
openAppendHandle store path = openWith store path AppendMode (pure . OpenWriter)

openWith :: HandleStore -> FilePath -> IOMode -> (Handle -> IO OpenHandle) -> IO (IoOutcome Int)
openWith store path mode wrap = do
  attempted <- try (openWaiting path mode) :: IO (Either IOException Handle)
  case attempted of
    Left problem -> pure (IoFailed (Text.pack (show problem)))
    Right handle -> do
      hSetBinaryMode handle True
      hSetBuffering handle (BlockBuffering Nothing)
      entry <- wrap handle
      token <- atomicModifyIORef' (handleNextToken store) (\value -> (value + 1, value))
      atomicModifyIORef' (handleTable store) (\table -> (IntMap.insert token entry table, ()))
      pure (IoDone token)

{-| How an open file is read: a pipe or a device from its descriptor, and any
    other file through its buffer. Windows keeps its pipes out of the file
    system, so there every file is read through its buffer. -}
readerOf :: Handle -> IO OpenHandle
readerOf handle
  | os == "mingw32" = pure (OpenReader handle)
  | otherwise = do
      descriptor <- handleToFd handle
      kind <- devType descriptor
      case kind of
        Stream -> OpenPipe handle (Descriptor.fdFD descriptor) <$> newMVar ()
        _ -> pure (OpenReader handle)

foreign import ccall interruptible "read"
  waitingRead :: CInt -> Ptr Word8 -> CSize -> IO CSsize

{-| Open a file, waiting for the other end when it is a pipe. Only the thread
    that opens it is held. A failure names the operation `openFile`, as the
    native runtime does. -}
openWaiting :: FilePath -> IOMode -> IO Handle
openWaiting path mode = openFileBlocking path mode `catch` (throwIO . (`ioeSetLocation` "openFile"))

{-| Read at most the requested count of bytes.

    An answer of `Nothing` is the end of the input, and is distinct from an
    answer of zero bytes: a reader that could not tell them apart would either
    stop early on a slow source or never stop at all. -}
readHandleChunk :: HandleStore -> Int -> Int -> IO (IoOutcome (Maybe ByteString.ByteString))
readHandleChunk store token count
  | count <= 0 = pure (IoDone (Just ByteString.empty))
  | otherwise = do
      found <- lookupHandle store token
      case found of
        Nothing -> pure closedFailure
        Just (OpenWriter _) -> pure (IoFailed "the handle was opened for writing")
        Just (OpenReader handle) -> chunkOf (ByteString.hGet handle count)
        Just (OpenPipe _ descriptor lock) -> chunkOf (withMVar lock (\_ -> readPipe descriptor count))
 where
  chunkOf action = do
    attempted <- try action :: IO (Either IOException ByteString.ByteString)
    pure $ case attempted of
      Left problem -> IoFailed (Text.pack (show problem))
      Right chunk
        | ByteString.null chunk -> IoDone Nothing
        | otherwise -> IoDone (Just chunk)

{-| Read a pipe until the count is met or its writers are gone. The system call
    itself waits: the event manager does not report the end of a named pipe on
    every platform. -}
readPipe :: CInt -> Int -> IO ByteString.ByteString
readPipe descriptor count = ByteString.Internal.createAndTrim count (fill 0)
 where
  fill held target
    | held == count = pure held
    | otherwise = do
        got <- throwErrnoIfMinus1Retry "hGetBuf"
          (waitingRead descriptor (target `plusPtr` held) (fromIntegral (count - held)))
        if got == 0 then pure held else fill (held + fromIntegral got) target

{-| Write bytes to an open handle. -}
writeHandleChunk :: HandleStore -> Int -> ByteString.ByteString -> IO (IoOutcome ())
writeHandleChunk store token chunk = do
  found <- lookupHandle store token
  case found of
    Nothing -> pure closedFailure
    Just (OpenWriter handle) -> guarded (ByteString.hPut handle chunk)
    Just _ -> pure (IoFailed "the handle was opened for reading")

{-| Move a reader to a byte counted from the start of its file. A position past
    the end is where the next read finds the end. -}
seekHandleAt :: HandleStore -> Int -> Int -> IO (IoOutcome ())
seekHandleAt store token position
  | position < 0 = pure (IoFailed "a file has no position before its start")
  | otherwise = do
      found <- lookupHandle store token
      case found of
        Nothing -> pure closedFailure
        Just (OpenWriter _) -> pure (IoFailed "the handle was opened for writing")
        Just entry -> guarded (hSeek (handleOf entry) AbsoluteSeek (toInteger position))

{-| Push what is buffered out to the file. -}
flushHandleAt :: HandleStore -> Int -> IO (IoOutcome ())
flushHandleAt store token = do
  found <- lookupHandle store token
  case found of
    Nothing -> pure closedFailure
    Just (OpenWriter handle) -> guarded (hFlush handle)
    Just _ -> pure (IoDone ())

{-| Close a handle and forget its token.

    Closing one that is already closed is not a failure. A bracket closes on
    every path out of it, and a caller who closed early should not be reported
    against for the bracket doing what it promised. -}
closeHandleAt :: HandleStore -> Int -> IO (IoOutcome ())
closeHandleAt store token = do
  taken <-
    atomicModifyIORef' (handleTable store) $ \table ->
      (IntMap.delete token table, IntMap.lookup token table)
  case taken of
    Nothing -> pure (IoDone ())
    Just entry -> guarded (closeEntry entry)

{-| Close everything this evaluation still has open.

    A program that ended holding a handle has buffered writes that nothing has
    pushed to the file yet, and a process exiting does not push them. This is
    what makes the last bytes a program wrote actually reach the disk. -}
closeHandleStore :: HandleStore -> IO ()
closeHandleStore store = do
  table <-
    atomicModifyIORef' (handleTable store) (\current -> (IntMap.empty, current))
  mapM_ closeQuietly (IntMap.elems table)
 where
  closeQuietly entry = do
    _ <- try (closeEntry entry) :: IO (Either IOException ())
    pure ()

{-| Close what an entry holds. A pipe that another thread is reading closes
    once that read ends, and the caller does not wait for it. -}
closeEntry :: OpenHandle -> IO ()
closeEntry entry = case entry of
  OpenPipe handle _ lock -> do
    free <- tryTakeMVar lock
    case free of
      Just () -> hClose handle
      Nothing -> () <$ forkIO (takeMVar lock >> hClose handle)
  _ -> hClose (handleOf entry)

handleOf :: OpenHandle -> Handle
handleOf entry = case entry of
  OpenReader handle -> handle
  OpenPipe handle _ _ -> handle
  OpenWriter handle -> handle

lookupHandle :: HandleStore -> Int -> IO (Maybe OpenHandle)
lookupHandle store token = IntMap.lookup token <$> readIORef (handleTable store)

closedFailure :: IoOutcome a
closedFailure = IoFailed "the handle is closed"

guarded :: IO () -> IO (IoOutcome ())
guarded action = do
  attempted <- try action :: IO (Either IOException ())
  pure $ case attempted of
    Left problem -> IoFailed (Text.pack (show problem))
    Right () -> IoDone ()
