{-| @Program.Lsp.Quotation — the quoted text a cursor stands in.

    An interpolation being written leaves its string without an end, so the
    lexer answers one invalid literal and the expression inside has no tokens.
    The place is read from the scalars of the cursor's line instead: a string
    never holds a line break, so nothing before the line can decide it. -}
module Pudu.Lsp.Quotation
  ( Quotation (..)
  , quotationAt
  , unquoted
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Lsp.Repair (lineBounds)

{-| Where the cursor stands in a string. -}
data Quotation
  {-| In the text itself, where no name is being written. -}
  = QuotedText
  {-| In an interpolation: the offset of the outermost opening quote, and the
      offset where the innermost hole's expression starts. -}
  | QuotedHole !Int !Int
  deriving stock (Eq, Show)

{-| What encloses the scalar being read, innermost first. -}
data Enclosing
  = InString !Int
  | InHole !Int
  | InBrace
  deriving stock (Eq, Show)

{-| The string the cursor at `offset` stands in, or nothing in plain code. -}
quotationAt :: Text -> Int -> Maybe Quotation
quotationAt content offset = place (enclosingAt lineStart (Text.take (offset - lineStart) (Text.drop lineStart content)))
 where
  (lineStart, _) = lineBounds content offset
  place enclosing = case enclosing of
    InString _ : _ -> Just QuotedText
    _ -> case ([start | InHole start <- enclosing], [quote | InString quote <- enclosing]) of
      (hole : _, quotes@(_ : _)) -> Just (QuotedHole (last quotes) hole)
      _ -> Nothing

{-| What is still open at the end of `text`, which starts at `from`. -}
enclosingAt :: Int -> Text -> [Enclosing]
enclosingAt = go []
 where
  go enclosing at text = case (enclosing, Text.uncons text) of
    (_, Nothing) -> enclosing
    (InString _ : outer, Just (scalar, rest)) -> case scalar of
      '\\' -> go enclosing (at + 2) (Text.drop 1 rest)
      '"' -> go outer (at + 1) rest
      '{' -> go (InHole (at + 1) : enclosing) (at + 1) rest
      _ -> go enclosing (at + 1) rest
    (_, Just (scalar, rest)) -> case scalar of
      '"' -> go (InString at : enclosing) (at + 1) rest
      '\'' -> let width = characterWidth rest in go enclosing (at + 1 + width) (Text.drop width rest)
      '/' | Text.isPrefixOf "/" rest -> enclosing
      '{' -> go (InBrace : enclosing) (at + 1) rest
      '}' -> go (drop 1 enclosing) (at + 1) rest
      _ -> go enclosing (at + 1) rest

{-| How much of the text after an opening apostrophe the character takes, its
    closing apostrophe included. -}
characterWidth :: Text -> Int
characterWidth text
  | Text.isPrefixOf "\\" text = 2 + closing (Text.drop 2 text)
  | otherwise = 1 + closing (Text.drop 1 text)
 where
  closing rest = let body = Text.length (Text.takeWhile (/= '\'') rest) in min (Text.length rest) (body + 1)

{-| The text with the string around a hole written over by spaces, leaving the
    expression that ends at the cursor where it was. What follows the cursor on
    its line belonged to the string and is left out. -}
unquoted :: Text -> Int -> Int -> Int -> Text
unquoted content quote hole offset =
  Text.take quote content
    <> Text.replicate (hole - quote) " "
    <> Text.take (offset - hole) (Text.drop hole content)
    <> Text.drop lineEnd content
 where
  (_, lineEnd) = lineBounds content offset
