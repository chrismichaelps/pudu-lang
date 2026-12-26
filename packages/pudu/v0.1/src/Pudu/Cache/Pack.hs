{-| @Cache.Pack.Module — compiled products carried in one file that is only read

    An installation or a deployment ships the products of its library beside
    the library, so the first program run there compiles none of it. The file
    begins with the identity of the compiler that made it and a table of
    entries in name order; an entry is read when it is asked for, so opening a
    pack costs its table however much it holds. -}
module Pudu.Cache.Pack
  ( Pack
  , openPack
  , readPacked
  , writePack
  ) where

import Control.Concurrent.MVar (MVar, newMVar, withMVar)
import Control.Exception (IOException, onException, try)
import Data.Bits (shiftL, (.|.))
import qualified Data.ByteString as ByteString
import Data.ByteString (ByteString)
import qualified Data.ByteString.Builder as Builder
import qualified Data.ByteString.Char8 as Char8
import qualified Data.ByteString.Lazy as Lazy
import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import Data.Text (Text)
import qualified Data.Text.Encoding as Encoding
import System.Directory (removeFile, renameFile)
import System.FilePath (takeDirectory, takeFileName)
import System.IO

{-| An open pack. One handle serves every reader, so each read is a seek and a
    read that no other comes between. -}
data Pack = Pack
  { packHandle :: !(MVar Handle)
  , packTable :: !ByteString
  , packSize :: !Int
  -- ^ The length of the file. A row that claims more names no entry.
  }

{-| Open a pack made by the compiler named, or nothing: a pack that is absent,
    was made by another compiler, or is cut short is no pack. -}
openPack :: Text -> FilePath -> IO (Maybe Pack)
openPack identity path = do
  opened <- try (openBinaryFile path ReadMode) :: IO (Either IOException Handle)
  case opened of
    Left _ -> pure Nothing
    Right handle -> do
      found <- try (readTable handle) :: IO (Either IOException (Maybe (ByteString, Int)))
      case found of
        Right (Just (table, size)) -> do
          held <- newMVar handle
          pure (Just (Pack held table size))
        _ -> Nothing <$ hClose handle
 where
  heading = headingFor identity
  readTable handle = do
    start <- ByteString.hGet handle (ByteString.length heading + numberWidth)
    if ByteString.length start /= ByteString.length heading + numberWidth || not (heading `ByteString.isPrefixOf` start)
      then pure Nothing
      else do
        whole <- fromIntegral <$> hFileSize handle
        let rows = numberAt start (ByteString.length heading)
        if rows < 0 || rows > whole `div` rowWidth
          then pure Nothing
          else do
            table <- ByteString.hGet handle (rows * rowWidth)
            pure (if ByteString.length table == rows * rowWidth then Just (table, whole) else Nothing)

{-| The entry stored under a name, or nothing. The table is searched by
    halves, since its rows are in name order. -}
readPacked :: Pack -> String -> IO (Maybe ByteString)
readPacked pack name
  | ByteString.length wanted /= nameWidth = pure Nothing
  | otherwise = search 0 (ByteString.length table `div` rowWidth)
 where
  wanted = Char8.pack (nameDigest name)
  table = packTable pack
  search low high
    | low >= high = pure Nothing
    | otherwise =
        let middle = (low + high) `div` 2
            row = middle * rowWidth
         in case compare wanted (ByteString.take nameWidth (ByteString.drop row table)) of
              LT -> search low middle
              GT -> search (middle + 1) high
              EQ -> payload (numberAt table (row + nameWidth)) (numberAt table (row + nameWidth + numberWidth))
  payload offset size
    | offset < 0 || size < 0 || offset > packSize pack || size > packSize pack - offset = pure Nothing
    | otherwise = do
        found <- try (withMVar (packHandle pack) $ \handle -> do
          hSeek handle AbsoluteSeek (fromIntegral offset)
          ByteString.hGet handle size) :: IO (Either IOException ByteString)
        pure (either (const Nothing) (\bytes -> if ByteString.length bytes == size then Just bytes else Nothing) found)

{-| Write every entry whose name is one the table can hold, answering how many.
    The file is written beside its final name and renamed, so a compiler
    starting meanwhile opens a whole pack or none, and anyone who can read the
    library can read it. -}
writePack :: Text -> FilePath -> Map String ByteString -> IO Int
writePack identity path entries = do
  (temporary, handle) <- openBinaryTempFileWithDefaultPermissions (takeDirectory path) (takeFileName path)
  let discard = hClose handle >> removeFile temporary
  (do Lazy.hPut handle (Builder.toLazyByteString (Builder.byteString heading <> number (length rows) <> foldMap row rows <> foldMap (Builder.byteString . snd) held))
      hClose handle
      renameFile temporary path) `onException` discard
  pure (length rows)
 where
  heading = headingFor identity
  held = Map.toAscList (Map.filterWithKey (\name _ -> length name == nameWidth) (Map.mapKeys nameDigest entries))
  start = ByteString.length heading + numberWidth + length held * rowWidth
  rows = zip3 (map fst held) (scanl (+) start sizes) sizes
  sizes = map (ByteString.length . snd) held
  row (name, offset, size) = Builder.string7 name <> number offset <> number size
  number = Builder.word64LE . fromIntegral

{-| The first bytes of a pack: what the file is, then the compiler it is for. -}
headingFor :: Text -> ByteString
headingFor identity = Char8.pack "pudu-products-1\n" <> Encoding.encodeUtf8 identity <> Char8.pack "\n"

numberAt :: ByteString -> Int -> Int
numberAt bytes position = ByteString.foldr' (\byte higher -> (higher `shiftL` 8) .|. fromIntegral byte) 0
  (ByteString.take numberWidth (ByteString.drop position bytes))

{-| The digest a name ends in. It was taken of the entry's kind too, so what a
    kind writes before it tells no two entries apart. -}
nameDigest :: String -> String
nameDigest name = drop (length name - nameWidth) name

{-| A product is named by a digest in hexadecimal. -}
nameWidth :: Int
nameWidth = 64

numberWidth :: Int
numberWidth = 8

rowWidth :: Int
rowWidth = nameWidth + 2 * numberWidth
