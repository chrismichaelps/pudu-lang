{-| @Cli.Api — schema-2 exported API index -}
module Pudu.Cli.Api
  ( apiIndex
  ) where

import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (CompileResult (..))
import Pudu.Compiler.Program (ProgramResult (..), programDocs, rootCompileResult)
import Pudu.Doc (DeriveDoc (..), DocEntry (..), DocKind (..), indexEntries)
import Pudu.Doc.Json (encodeEntry, escapeJson)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (moduleNameText)
import Pudu.Frontend.Syntax.Tree (Module (..))
import Pudu.Lifecycle.Collect (lifecycleTable)
import Pudu.Lifecycle.Value
import Pudu.Package.Version (renderVersion)
import Pudu.Semantic (Resolution (..), Symbol (..))

{-| Index of the exports of each program root, with documentation shape and
    effective lifecycle. Keeps `version`, `module` and `name` from schema 1. -}
apiIndex :: Text -> [ProgramResult] -> Text
apiIndex version programs =
  "{\"schema\":2,\"version\":\"" <> escapeJson version <> "\",\"exports\":["
    <> Text.intercalate "," (concatMap exportsOf programs) <> "]}"

exportsOf :: ProgramResult -> [Text]
exportsOf program = case (programRoot program, rootCompileResult program) of
  (Just name, Just compiled) ->
    let owner = moduleNameText name
        entries = [entry | entry <- indexEntries (programDocs program), docModule entry == owner]
        shapes = Map.fromList [(docName entry, entry) | entry <- entries]
        table = maybe Map.empty
          (\parsed -> lifecycleTable (locatedValue (moduleName parsed)) (moduleAttributes parsed) (moduleDeclarations parsed))
          (compileModule compiled)
        symbols = maybe [] resolutionExports (compileResolution compiled)
        exported =
          [ export owner (symbolName symbol) (Map.lookup (symbolName symbol) shapes) table
          | symbol <- symbols
          ]
        strategies =
          [ encodeEntry entry
          | entry <- entries
          , DocDerive metadata <- [docKind entry]
          , docDeriveExported metadata
          ]
     in exported <> strategies
  _ -> []

export :: Text -> Text -> Maybe DocEntry -> Map.Map LifecycleKey Lifecycle -> Text
export owner name shape table =
  object
    ( [ ("module", quoted owner)
      , ("name", quoted name)
      ]
        <> maybe [] (\entry -> [("shape", encodeEntry entry)]) shape
        <> lifecycleFields (fromMaybe unannotated (Map.lookup (TopKey name) table))
        <> [("members", "[" <> Text.intercalate "," (members name table) <> "]")]
    )

members :: Text -> Map.Map LifecycleKey Lifecycle -> [Text]
members owner table =
  [ object (("name", quoted member) : lifecycleFields lifecycle)
  | (MemberKey parent member, lifecycle) <- Map.toList table
  , parent == owner
  ]

lifecycleFields :: Lifecycle -> [(Text, Text)]
lifecycleFields lifecycle =
  maybe [] (\since -> [("since", quoted (renderVersion since))]) (lifecycleSince lifecycle)
    <> [("stability", stability (lifecycleStability lifecycle))]
    <> maybe [] (\deprecation -> [("deprecated", deprecated deprecation)]) (lifecycleDeprecation lifecycle)
 where
  stability state = case state of
    Stable -> object [("state", quoted "stable")]
    Unstable feature -> object [("state", quoted "unstable"), ("feature", quoted feature)]
    Stabilized since -> object [("state", quoted "stabilized"), ("since", quoted (renderVersion since))]
  deprecated deprecation =
    object
      ( [ ("since", quoted (renderVersion (deprecatedIn deprecation)))
        , ("note", quoted (deprecationNote deprecation))
        ]
          <> maybe [] (\path -> [("useInstead", quoted path)]) (lifecycleUseInstead lifecycle)
      )

object :: [(Text, Text)] -> Text
object fields = "{" <> Text.intercalate "," [quoted key <> ":" <> value | (key, value) <- fields] <> "}"

quoted :: Text -> Text
quoted value = "\"" <> escapeJson value <> "\""
