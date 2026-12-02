{-| @Lifecycle.Json — lifecycle fields as JSON text -}
module Pudu.Lifecycle.Json
  ( lifecycleFields
  , lifecycleSummary
  , jsonObject
  , jsonText
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Json.Escape (escapeJson)
import Pudu.Lifecycle.Value
import Pudu.Package.Version (renderVersion)

{-| `since`, `stability` and `deprecated` fields; `deprecated` carries `useInstead` when set. -}
lifecycleFields :: Lifecycle -> [(Text, Text)]
lifecycleFields lifecycle =
  maybe [] (\since -> [("since", jsonText (renderVersion since))]) (lifecycleSince lifecycle)
    <> [("stability", stability (lifecycleStability lifecycle))]
    <> maybe [] (\deprecation -> [("deprecated", deprecated deprecation)]) (lifecycleDeprecation lifecycle)
 where
  stability state = case state of
    Stable -> jsonObject [("state", jsonText "stable")]
    Unstable feature -> jsonObject [("state", jsonText "unstable"), ("feature", jsonText feature)]
    Stabilized since -> jsonObject [("state", jsonText "stabilized"), ("since", jsonText (renderVersion since))]
  deprecated deprecation =
    jsonObject
      ( [ ("since", jsonText (renderVersion (deprecatedIn deprecation)))
        , ("note", jsonText (deprecationNote deprecation))
        ]
          <> maybe [] (\path -> [("useInstead", jsonText path)]) (lifecycleUseInstead lifecycle)
      )

{-| One-line summary: `since V · unstable: F · stabilized V · deprecated in V: note · use X`; empty when unannotated. -}
lifecycleSummary :: Lifecycle -> Text
lifecycleSummary lifecycle =
  Text.intercalate " · " (filter (not . Text.null)
    [ maybe "" (("since " <>) . renderVersion) (lifecycleSince lifecycle)
    , case lifecycleStability lifecycle of
        Stable -> ""
        Unstable feature -> "unstable: " <> feature
        Stabilized since -> "stabilized " <> renderVersion since
    , maybe "" (\deprecation -> "deprecated in " <> renderVersion (deprecatedIn deprecation) <> ": " <> deprecationNote deprecation)
        (lifecycleDeprecation lifecycle)
    , maybe "" ("use " <>) (lifecycleUseInstead lifecycle)
    ])

jsonObject :: [(Text, Text)] -> Text
jsonObject fields = "{" <> Text.intercalate "," [jsonText key <> ":" <> value | (key, value) <- fields] <> "}"

jsonText :: Text -> Text
jsonText value = "\"" <> escapeJson value <> "\""
