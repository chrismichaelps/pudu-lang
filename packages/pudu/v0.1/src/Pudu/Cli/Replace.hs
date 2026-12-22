{-| @Cli.Replace — replaces a file's text by renaming a finished copy into place. -}
module Pudu.Cli.Replace
  ( replaceFile
  ) where

import Control.Exception (IOException, bracketOnError, try)
import Data.Text (Text)
import qualified Data.Text.IO as TextIO
import System.Directory (getPermissions, removeFile, renameFile, setPermissions)
import System.FilePath (takeDirectory, takeFileName)
import System.IO (hClose, hSetEncoding, openTempFile, utf8)

{-| Write the copy beside the file, so the rename stays within one filesystem.
    A failure removes the copy and leaves the file as it was. -}
replaceFile :: FilePath -> Text -> IO (Either IOException ())
replaceFile path contents = try $ do
  permissions <- getPermissions path
  bracketOnError (openTempFile (takeDirectory path) (takeFileName path <> ".pudu-write")) discard $
    \(temporary, handle) -> do
      hSetEncoding handle utf8
      TextIO.hPutStr handle contents
      hClose handle
      setPermissions temporary permissions
      renameFile temporary path
 where
  discard (temporary, handle) = do
    _ <- try (hClose handle) :: IO (Either IOException ())
    _ <- try (removeFile temporary) :: IO (Either IOException ())
    pure ()
