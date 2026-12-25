{-| @Cli.Options — reads a command's options and paths, checking the options switched off in place. -}
module Pudu.Cli.Options
  ( OptionForm (..)
  , readOptions
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text

{-| How an option is written: alone, or before a value that it may refuse. -}
data OptionForm setting
  = Switch !setting
  | Taking !Text !(Text -> Either Text setting)

{-| The settings in the order written, and the paths.

    `-/-name` is `--name` switched off: it is read and refused as the option it
    names would be, and answers no setting. -}
readOptions :: Text -> Map Text (OptionForm setting) -> [String] -> Either Text ([setting], [FilePath])
readOptions command table = go [] []
 where
  go settings paths remaining = case remaining of
    [] -> Right (reverse settings, reverse paths)
    "--" : rest -> Right (reverse settings, reverse paths <> rest)
    argument : rest -> case optionWritten (Text.pack argument) of
      Nothing -> go settings (argument : paths) rest
      Just (on, name) -> do
        (setting, after) <- readOne (Text.pack argument) name rest
        go (if on then setting : settings else settings) paths after
  readOne written name rest = case (Map.lookup name table, rest) of
    (Nothing, _) -> refuse ("unknown option " <> written)
    (Just (Switch setting), _) -> Right (setting, rest)
    (Just (Taking what _), []) -> refuse (name <> " requires " <> what)
    (Just (Taking _ accept), value : after) -> do
      setting <- accept (Text.pack value)
      Right (setting, after)
  refuse problem = Left (command <> ": " <> problem)

{-| Whether an argument is an option, whether it is on, and its name. -}
optionWritten :: Text -> Maybe (Bool, Text)
optionWritten argument = case Text.stripPrefix "-/" argument of
  Just named -> Just (False, "-" <> named)
  Nothing
    | "-" `Text.isPrefixOf` argument, argument /= "-" -> Just (True, argument)
    | otherwise -> Nothing
