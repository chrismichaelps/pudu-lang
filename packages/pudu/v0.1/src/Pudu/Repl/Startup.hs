{-| @Repl.Startup.Module — the entries every session of a person or a directory
    begins with -}
module Pudu.Repl.Startup
  ( directoryScript
  , startupScripts
  , trustDirectory
  , untrustDirectory
  ) where

import Control.Exception (IOException, try)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import System.Directory (canonicalizePath, doesFileExist, getCurrentDirectory, getHomeDirectory)
import System.Environment (lookupEnv)
import System.FilePath ((</>))
import System.IO (hIsTerminalDevice, stdin)

{-| The entries to read before the first prompt, and what to tell the reader. A
    working directory's file is read only when the reader allowed that
    directory: opening a session in a folder must not run the folder's code.

    Input that is not a terminal is a script of its own and reads none. -}
startupScripts :: IO ([[Text]], [Text])
startupScripts = do
  chosen <- lookupEnv startupVariable
  terminal <- hIsTerminalDevice stdin
  case chosen of
    Just "off" -> pure ([], [])
    Just path | not (null path) -> do
      found <- linesOf path
      pure $ case found of
        Nothing -> ([], ["cannot read " <> Text.pack path])
        Just entries -> ([entries], [])
    _ | not terminal -> pure ([], [])
      | otherwise -> do
          home <- getHomeDirectory >>= canonicalizePath
          here <- getCurrentDirectory >>= canonicalizePath
          own <- linesOf (home </> startupFile)
          if here == home
            then pure (foldMap pure own, [])
            else do
              present <- doesFileExist (here </> startupFile)
              allowed <- elem here <$> trustedDirectories
              local <- if present && allowed then linesOf (here </> startupFile) else pure Nothing
              pure
                ( foldMap pure own <> foldMap pure local
                , [ "this directory has a " <> Text.pack startupFile <> "; :trust allows it to run"
                  | present, not allowed
                  ]
                )

{-| The working directory's own startup entries. -}
directoryScript :: IO (Maybe [Text])
directoryScript = do
  here <- getCurrentDirectory
  linesOf (here </> startupFile)

trustDirectory :: IO Text
trustDirectory = changeTrust $ \here allowed ->
  if any (`elem` ['\n', '\r']) here
    then (allowed, "a directory whose name holds a line break cannot be allowed")
    else (if here `elem` allowed then allowed else allowed <> [here], "allowed " <> Text.pack here)

untrustDirectory :: IO Text
untrustDirectory = changeTrust $ \here allowed ->
  (filter (/= here) allowed, "no longer allowed: " <> Text.pack here)

changeTrust :: (FilePath -> [FilePath] -> ([FilePath], Text)) -> IO Text
changeTrust change = do
  here <- getCurrentDirectory >>= canonicalizePath
  allowed <- trustedDirectories
  file <- trustFile
  let (next, answer) = change here allowed
  written <- try (TextIO.writeFile file (Text.unlines (map Text.pack next))) :: IO (Either IOException ())
  pure $ case written of
    Left problem -> "could not write " <> Text.pack file <> ": " <> Text.pack (show problem)
    Right () -> answer

trustedDirectories :: IO [FilePath]
trustedDirectories = maybe [] (map Text.unpack . filter (not . Text.null)) <$> (trustFile >>= linesOf)

trustFile :: IO FilePath
trustFile = (</> ".puduci_trust") <$> getHomeDirectory

linesOf :: FilePath -> IO (Maybe [Text])
linesOf path = do
  contents <- try (TextIO.readFile path) :: IO (Either IOException Text)
  pure (either (const Nothing) (Just . Text.lines) contents)

startupFile :: FilePath
startupFile = ".puducirc"

{-| Names a file to read instead of the usual ones, or `off` for none. -}
startupVariable :: String
startupVariable = "PUDUCI_STARTUP"
