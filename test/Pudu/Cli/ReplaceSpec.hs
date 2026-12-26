{-| @Test.Cli.ReplaceSpec — a replaced file keeps its permissions, its links, and its refusals -}
module Pudu.Cli.ReplaceSpec
  ( replaceProperties
  ) where

import Data.Either (isLeft)
import qualified Data.Text.IO as TextIO
import System.Directory
  ( createFileLink, getPermissions, listDirectory, pathIsSymbolicLink, setOwnerExecutable, setOwnerWritable, setPermissions )
import System.FilePath ((</>))
import System.Info (os)
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

import Pudu.Cli.Replace (replaceFile)

replaceProperties :: [(String, IO Property)]
replaceProperties =
  [ ("a replaced file keeps its permissions and leaves no copy", testPermissions)
  , ("a file that may not be written is refused and unchanged", testReadOnly)
  , ("a symbolic link stays a link and its file is replaced", testLink)
  ]

inScratch :: (FilePath -> FilePath -> IO Property) -> IO Property
inScratch run = withSystemTempDirectory "pudu-replace" $ \root -> do
  let path = root </> "File.pudu"
  TextIO.writeFile path "old"
  run root path

testPermissions :: IO Property
testPermissions = inScratch $ \root path -> do
  getPermissions path >>= setPermissions path . setOwnerExecutable True
  before <- getPermissions path
  outcome <- replaceFile path "new"
  after <- getPermissions path
  text <- TextIO.readFile path
  names <- listDirectory root
  pure $ conjoin
    [ counterexample (show outcome) (not (isLeft outcome))
    , after === before
    , text === "new"
    , names === ["File.pudu"]
    ]

testReadOnly :: IO Property
testReadOnly = inScratch $ \root path -> do
  getPermissions path >>= setPermissions path . setOwnerWritable False
  outcome <- replaceFile path "new"
  text <- TextIO.readFile path
  names <- listDirectory root
  getPermissions path >>= setPermissions path . setOwnerWritable True
  pure (conjoin [property (isLeft outcome), text === "old", names === ["File.pudu"]])

{-| Creating a link asks for a privilege on Windows that a test run lacks. -}
testLink :: IO Property
testLink
  | os == "mingw32" = pure (property True)
  | otherwise = inScratch $ \root path -> do
      let link = root </> "Link.pudu"
      createFileLink path link
      outcome <- replaceFile link "new"
      stays <- pathIsSymbolicLink link
      text <- TextIO.readFile path
      pure (conjoin [property (not (isLeft outcome)), property stays, text === "new"])
