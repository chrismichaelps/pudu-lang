{-| @Json.Escape — JSON string escaping -}
module Pudu.Json.Escape
  ( escapeJson
  ) where

import Data.Text (Text)
import qualified Data.Text as Text

{-| Text escaped for a JSON string literal, without quotes. Scalars below U+0020 are escaped numerically. -}
escapeJson :: Text -> Text
escapeJson = Text.concatMap escape
 where
  escape scalar = case scalar of
    '"' -> "\\\""
    '\\' -> "\\\\"
    '\n' -> "\\n"
    '\r' -> "\\r"
    '\t' -> "\\t"
    _
      | scalar < ' ' -> "\\u" <> Text.justifyRight 4 '0' (Text.pack (hex (fromEnum scalar)))
      | otherwise -> Text.singleton scalar

  hex value
    | value == 0 = "0"
    | otherwise = go value ""
   where
    go remaining accumulated
      | remaining == 0 = accumulated
      | otherwise =
          go (remaining `div` 16) (digits !! (remaining `mod` 16) : accumulated)
    digits = "0123456789abcdef"
