{-| @Repl.Setting.Module — the settings `:set` and `:unset` change -}
module Pudu.Repl.Setting
  ( changeSetting
  ) where

import Data.IORef (IORef, modifyIORef')
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Repl.Options (ReplSettings (..), defaultReplSettings)
import Pudu.Repl.Shell (argumentWords)

{-| How a setting is written into the others. -}
data Setting
  = Switch !(Bool -> ReplSettings -> ReplSettings)
  {-| Takes the words after its name; no words restore what a session starts
      with. -}
  | Valued !(Maybe [Text] -> ReplSettings -> ReplSettings)

settings :: Map Text Setting
settings = Map.fromList
  [ ("t", Switch (\wanted held -> held{settingShowTypes = wanted}))
  , ("s", Switch (\wanted held -> held{settingShowTiming = wanted}))
  , ("trunc", Switch (\wanted held -> held{settingTruncate = wanted}))
  , ("stop", Switch (\wanted held -> held{settingStopOnFailure = wanted}))
  , ("prompt", Valued (\given held ->
      held{settingPrompt = maybe (settingPrompt defaultReplSettings) Text.unwords given}))
  , ("continuation", Valued (\given held ->
      held{settingContinuation = maybe (settingContinuation defaultReplSettings) Text.unwords given}))
  , ("editor", Valued (\given held -> held{settingEditor = Text.unwords <$> given}))
  , ("args", Valued (\given held -> held{settingArguments = fromMaybe [] given}))
  ]

{-| Apply `:set` or `:unset` to one setting, answering what was wrong. -}
changeSetting :: IORef ReplSettings -> Text -> Bool -> IO [Text]
changeSetting held argument wanted = case Map.lookup (Text.dropWhile (== '+') name) settings of
  Nothing ->
    pure
      [ "unknown setting '" <> name <> "'"
      , "known settings: +t (show types), +s (show timing), +trunc (truncate collections), +stop (stop where a run fails), prompt, continuation, editor, args"
      ]
  Just (Switch change) -> [] <$ modifyIORef' held (change wanted)
  Just (Valued change)
    | not wanted -> [] <$ modifyIORef' held (change Nothing)
    | otherwise -> case argumentWords rest of
        Left problem -> pure [problem]
        Right [] -> pure ["usage: :set " <> name <> " <value>"]
        Right given -> [] <$ modifyIORef' held (change (Just given))
 where
  (name, rest) = Text.break (`elem` [' ', '\t']) (Text.strip argument)
