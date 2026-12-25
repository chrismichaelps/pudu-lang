{-| @Diagnostic.Calls.Module — how a run reached the failure a diagnostic reports -}
module Pudu.Diagnostic.Calls (renderCalls, renderPlace) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Diagnostic (Call (..), Diagnostic, diagnosticCalls, diagnosticSpan)
import Pudu.Source
  ( Position (..)
  , Source
  , SourceName
  , Span
  , offsetPosition
  , spanSource
  , spanStart
  , unSourceName
  )

{-| The functions running when the failure happened, innermost first, each with
    the position it had reached. A failure in the program's entry has only the
    position its diagnostic already gives, and answers nothing.

    A call records the function called and where from, so the position reached
    in a function is where it called the one before it. -}
renderCalls :: Map SourceName Source -> Diagnostic -> Maybe Text
renderCalls sources value = case diagnosticCalls value of
  (inner, omitted, outer)
    | length inner + length outer < 2 -> Nothing
    | omitted == 0 -> Just (listed (placed (Just (diagnosticSpan value)) (inner <> outer)) [])
    | otherwise ->
        {-| The first call after those left out is known by name alone: the one
            that says where it had got to is among them. -}
        Just (listed (placed (Just (diagnosticSpan value)) inner)
          (("... " <> Text.pack (show omitted) <> " more calls", Nothing) : placed Nothing outer))
 where
  placed first calls = zip (map callName calls) (first : map callSite calls)
  listed innermost rest =
    Text.intercalate "\n" ("   = calls, innermost first:" : map line (innermost <> rest))
   where
    width = maximum (map (Text.length . fst) (innermost <> rest))
    line (name, at) = Text.stripEnd
      ("       " <> Text.justifyLeft width ' ' name <> "  " <> maybe "" (locationOf sources) at)

{-| Where a failure happened and the calls it passed through, for a program
    that reports its own failures. -}
renderPlace :: Map SourceName Source -> Diagnostic -> Text
renderPlace sources value =
  "  --> " <> locationOf sources (diagnosticSpan value) <> maybe "" ("\n" <>) (renderCalls sources value)

locationOf :: Map SourceName Source -> Span -> Text
locationOf sources at = unSourceName (spanSource at) <> case Map.lookup (spanSource at) sources >>= (`offsetPosition` spanStart at) of
  Just found -> ":" <> Text.pack (show (positionLine found)) <> ":" <> Text.pack (show (positionColumn found))
  Nothing -> ""
