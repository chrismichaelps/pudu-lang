{-| @Cli.Replace — replaces a file's text by renaming a finished copy into place. -}
module Pudu.Cli.Replace
  ( replaceFile
  ) where

import Control.Exception (IOException, bracketOnError, try)
import Data.Text (Text)
import qualified Data.Text.IO as TextIO
import System.Directory (canonicalizePath, copyPermissions, removeFile, renameFile)
import System.FilePath (takeDirectory, takeFileName)
import System.IO (IOMode (AppendMode), hClose, hSetEncoding, openFile, openTempFile, utf8)

{-| Write the copy beside the file, so the rename stays within one filesystem.
    A symbolic link keeps pointing at the file it names, and that file is the
    one replaced. A file that may not be written is refused before the copy is
    made, since a rename asks only for permission on the directory. A failure
    removes the copy and leaves the file as it was. -}
replaceFile :: FilePath -> Text -> IO (Either IOException ())
replaceFile path contents = try $ do
  target <- canonicalizePath path
  openFile target AppendMode >>= hClose
  bracketOnError (openTempFile (takeDirectory target) (takeFileName target <> ".pudu-write")) discard $
    \(temporary, handle) -> do
      hSetEncoding handle utf8
      TextIO.hPutStr handle contents
      hClose handle
      copyPermissions target temporary
      renameFile temporary target
 where
  discard (temporary, handle) = do
    _ <- try (hClose handle) :: IO (Either IOException ())
    _ <- try (removeFile temporary) :: IO (Either IOException ())
    pure ()
