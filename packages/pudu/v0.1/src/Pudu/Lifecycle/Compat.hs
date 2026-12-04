{-| @Lifecycle.Compat — compatibility findings between two schema-2 API indexes -}
module Pudu.Lifecycle.Compat
  ( Change (..)
  , Finding (..)
  , compareIndexes
  , verdict
  ) where

import Data.List (sortOn)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (catMaybes)
import Data.Text (Text)
import Pudu.Lifecycle.Constants (sinceContradicted)
import Pudu.Lsp.Json (Json (..), lookupField, textOf)

{-| Release class of a change, in increasing order. -}
data Change = Patch | Minor | Breaking | SinceRewritten
  deriving stock (Eq, Ord, Show)

{-| One difference between the baseline and the current index. -}
data Finding = Finding
  { findingChange :: !Change
  , findingPath :: !Text
  , findingMessage :: !Text
  }
  deriving stock (Eq, Show)

{-| Findings for every export of either index; unstable exports are skipped. -}
compareIndexes :: Json -> Json -> [Finding]
compareIndexes baseline current =
  sortOn findingPath $
    concat (Map.elems (Map.mergeWithKey both removed added (exports baseline) (exports current)))
 where
  both path old new = Just (changed path old new)
  removed = Map.mapMaybeWithKey (\path old -> if unstable old then Nothing else Just [Finding Breaking path "removed"])
  added = Map.mapMaybeWithKey (\path new -> if unstable new then Nothing else Just [Finding Minor path "added"])

{-| The highest change class, or `Patch` when nothing changed. -}
verdict :: [Finding] -> Change
verdict findings = maximum (Patch : map findingChange findings)

changed :: Text -> Json -> Json -> [Finding]
changed path old new
  | unstable new = []
  | unstable old = [Finding Minor path "stabilized" | stateOf new == Just "stabilized"]
  | otherwise =
      catMaybes
        [ case (text "since" old, text "since" new) of
            (Just before, Just after) | before /= after ->
              Just (Finding SinceRewritten path (sinceContradicted <> ": since " <> before <> " became " <> after))
            _ -> Nothing
        , if signature old /= signature new then Just (Finding Breaking path "signature changed") else Nothing
        , case (lookupField "deprecated" old, lookupField "deprecated" new) of
            (Nothing, Just _) -> Just (Finding Minor path "deprecated")
            _ -> Nothing
        ]
 where
  signature entry = lookupField "shape" entry >>= lookupField "signature"

exports :: Json -> Map Text Json
exports index = case lookupField "exports" index of
  Just (JsonArray entries) ->
    Map.fromList
      [ (owner <> "." <> name, entry)
      | entry <- entries
      , lookupField "kind" entry /= Just (JsonText "derive")
      , Just owner <- [text "module" entry]
      , Just name <- [text "name" entry]
      ]
  _ -> Map.empty

unstable :: Json -> Bool
unstable entry = stateOf entry == Just "unstable"

stateOf :: Json -> Maybe Text
stateOf entry = lookupField "stability" entry >>= text "state"

text :: Text -> Json -> Maybe Text
text key entry = lookupField key entry >>= textOf
