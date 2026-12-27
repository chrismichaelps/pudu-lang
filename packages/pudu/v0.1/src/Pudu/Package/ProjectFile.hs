{-| @Package.ProjectFile — reads the text of `pudu.toml` and `pudu.lock` -}
module Pudu.Package.ProjectFile (readProjectFile) where

import Control.Exception (IOException, try)
import qualified Data.ByteString as ByteString
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding

{-| The text of a file, or why there is none. A file that is not UTF-8 is an
    answer like any other, whatever the encoding of the terminal. -}
readProjectFile :: FilePath -> IO (Either Text Text)
readProjectFile path = do
  loaded <- try (ByteString.readFile path) :: IO (Either IOException ByteString.ByteString)
  pure $ case loaded of
    Left problem -> Left (Text.pack (show problem))
    Right bytes -> case Encoding.decodeUtf8' bytes of
      Left _ -> Left (Text.pack path <> " is not UTF-8 text")
      Right text -> Right text
