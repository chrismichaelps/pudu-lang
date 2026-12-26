{-| @Repl.Place.Module — keeps an entry's reports on the entry -}
module Pudu.Repl.Place
  ( EntryRegion (..)
  , placeReports
  ) where

import Data.Maybe (fromMaybe)
import Data.List (partition)
import qualified Data.Text as Text
import Data.Text (Text)
import Pudu.Diagnostic (Diagnostic, diagnosticCode, diagnosticCodeText, diagnosticSpan, withSpan)
import Pudu.Source (Source, offsetFromInt, spanStart, unOffset, zeroWidthSpan)

{-| @Repl.Place.Region — where an entry stands in the text that is compiled -}
data EntryRegion = EntryRegion
  { regionStart :: !Int
  , regionText :: !Text
  {-| Whether nothing the reader wrote follows the entry. -}
  , regionLast :: !Bool
  }

{-| Move a report made after the entry to where the entry ends.

    An entry that stops too soon is noticed at the text put after it, which the
    reader did not write. What follows the first such report is the parser
    going on from the same place, so only the first is kept. A report about a
    declaration that stands after the entry is about that declaration, unless
    it is a parser's. -}
placeReports :: Source -> EntryRegion -> [Diagnostic] -> [Diagnostic]
placeReports source region reports = kept <> map atEnd (take 1 after)
 where
  (after, kept) = partition misplaced reports
  end = regionStart region + Text.length (Text.stripEnd (regionText region))
  misplaced report =
    unOffset (spanStart (diagnosticSpan report)) > end && (regionLast region || fromParser report)
  fromParser report = "E1" `Text.isPrefixOf` diagnosticCodeText (diagnosticCode report)
  atEnd report = fromMaybe report $ do
    place <- offsetFromInt end >>= zeroWidthSpan source
    pure (withSpan place report)
