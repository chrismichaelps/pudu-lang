{-| @Cli.Api — schema-2 exported API index -}
module Pudu.Cli.Api
  ( apiIndex
  , apiCheck
  ) where

import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (CompileResult (..))
import Pudu.Compiler.Program (ProgramResult (..), programDocs, rootCompileResult)
import Pudu.Doc (DocEntry (..), indexEntries)
import Pudu.Doc.Kind (DeriveDoc (..), DocKind (..), HeaderDoc (..), KindFacts (..), headerOnly, kindFacts)
import Pudu.Doc.Json (encodeEntry, escapeJson)
import Pudu.Lifecycle.Json (jsonObject, jsonText, lifecycleFields)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (moduleNameText)
import Pudu.Frontend.Syntax.Tree (Module (..))
import Pudu.Lifecycle.Collect (lifecycleTable)
import Pudu.Lifecycle.Compat (Change (..), Finding (..), compareIndexes, verdict)
import qualified Pudu.Lsp.Json as Json
import Pudu.Lifecycle.Value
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
        shapes = Map.fromList [(docName entry, entry) | entry <- entries, not (factMember (kindFacts (docKind entry)))]
        table = maybe Map.empty
          (\parsed -> lifecycleTable (locatedValue (moduleName parsed)) (moduleAttributes parsed) (moduleDeclarations parsed))
          (compileModule compiled)
        symbols = maybe [] resolutionExports (compileResolution compiled)
        exported =
          [ export owner (symbolName symbol) (Map.lookup (symbolName symbol) shapes)
              (fromMaybe unannotated (Map.lookup (TopKey (symbolName symbol)) table)) (members (symbolName symbol) table)
          | symbol <- symbols
          ]
        strategies =
          [ encodeEntry entry
          | entry <- entries
          , DocDerive metadata <- [docKind entry]
          , docDeriveExported metadata
          ]
        {-| A template, an attribute or a declaration bounded by a shape binds no
            symbol, so its export is read from the documentation index. -}
        unbound =
          [ export owner (docName entry) (Just entry) (docLifecycle entry) []
          | entry <- entries
          , Just described <- [headerOnly (docKind entry)]
          , headerExported described
          ]
     in exported <> unbound <> strategies
  _ -> []

export :: Text -> Text -> Maybe DocEntry -> Lifecycle -> [Text] -> Text
export owner name shape lifecycle held =
  jsonObject
    ( [ ("module", jsonText owner)
      , ("name", jsonText name)
      ]
        <> maybe [] (\entry -> [("shape", encodeEntry entry)]) shape
        <> lifecycleFields lifecycle
        <> [("members", "[" <> Text.intercalate "," held <> "]")]
    )

members :: Text -> Map.Map LifecycleKey Lifecycle -> [Text]
members owner table =
  [ jsonObject (("name", jsonText member) : lifecycleFields lifecycle)
  | (MemberKey parent member, lifecycle) <- Map.toList table
  , parent == owner
  ]

{-| Findings of the current index against a baseline index, one per line, and
    whether the verdict fails: breaking, or a rewritten `since`. -}
apiCheck :: Text -> Text -> Either Text (Text, Bool)
apiCheck baseline current = case (Json.parse baseline, Json.parse current) of
  (Just old, Just new) ->
    let findings = compareIndexes old new
        line finding = changeName (findingChange finding) <> "\t" <> findingPath finding <> "\t" <> findingMessage finding
        result = verdict findings
     in Right
          ( Text.unlines (map line findings <> ["verdict\t" <> changeName result])
          , result >= Breaking
          )
  (Nothing, _) -> Left "the baseline is not a JSON document"
  (_, Nothing) -> Left "the current index is not a JSON document"

changeName :: Change -> Text
changeName change = Map.findWithDefault "patch" change changeNames

changeNames :: Map.Map Change Text
changeNames = Map.fromList
  [ (Patch, "patch")
  , (Minor, "minor")
  , (Breaking, "breaking")
  , (SinceRewritten, "since-rewritten")
  ]
