{-| @Repl.Shell.Module — the working directory, the shell, and argument words -}
module Pudu.Repl.Shell
  ( argumentWords
  , changeDirectory
  , quotedText
  , runShell
  ) where

import Control.Exception (IOException, try)
import Data.Text (Text)
import qualified Data.Text as Text
import System.Directory (getCurrentDirectory, getHomeDirectory, setCurrentDirectory)
import System.Exit (ExitCode (..))
import System.FilePath (isPathSeparator, (</>))
import System.Process (createProcess, delegate_ctlc, shell, waitForProcess)

{-| Run a command with the system's shell, as typed, and answer what there is to
    report. Its output goes to the terminal. -}
runShell :: Text -> IO [Text]
runShell command
  | Text.null command = pure ["usage: :! <command>"]
  | otherwise = do
      ended <- try $ do
        (_, _, _, handle) <- createProcess (shell (Text.unpack command)){delegate_ctlc = True}
        waitForProcess handle
      pure $ case ended :: Either IOException ExitCode of
        Left problem -> ["could not run the command: " <> Text.pack (show problem)]
        Right ExitSuccess -> []
        Right (ExitFailure code) -> ["the command ended with status " <> Text.pack (show code)]

{-| Change the working directory, or go home when none is given, and answer
    where the session is now. -}
changeDirectory :: Text -> IO Text
changeDirectory wanted = do
  home <- getHomeDirectory
  let typed = Text.unpack (Text.strip wanted)
      target = case typed of
        "" -> home
        "~" -> home
        '~' : separator : rest | isPathSeparator separator -> home </> rest
        _ -> typed
  moved <- try (setCurrentDirectory target) :: IO (Either IOException ())
  case moved of
    Left _ -> pure ("cannot enter " <> Text.pack target)
    Right () -> Text.pack <$> getCurrentDirectory

{-| Split arguments at spaces. A quoted part keeps its spaces, and an empty
    pair of quotes is an empty argument. -}
argumentWords :: Text -> Either Text [Text]
argumentWords = between . Text.stripStart
 where
  between rest
    | Text.null rest = Right []
    | otherwise = word "" rest
  word gathered rest = case Text.uncons rest of
    Nothing -> Right [gathered]
    Just (character, after)
      | isBlank character -> (gathered :) <$> between (Text.stripStart after)
      | isQuote character -> case Text.break (== character) after of
          (inside, closing)
            | Text.null closing -> Left ("a quote is not closed: " <> rest)
            | otherwise -> word (gathered <> inside) (Text.drop 1 closing)
      | otherwise ->
          let (plain, remaining) = Text.break (\next -> isBlank next || isQuote next) rest
           in word (gathered <> plain) remaining
  isBlank character = character == ' ' || character == '\t'
  isQuote character = character == '"' || character == '\''

{-| A text as a program would write it. -}
quotedText :: Text -> Text
quotedText value = "\"" <> Text.concatMap escaped value <> "\""
 where
  escaped character = case character of
    '\n' -> "\\n"
    '\t' -> "\\t"
    '\r' -> "\\r"
    _ | character `elem` ['"', '\\', '{', '}'] -> Text.pack ['\\', character]
      | otherwise -> Text.singleton character
