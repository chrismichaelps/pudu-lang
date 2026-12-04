{-| @Lifecycle.Ledger — removed names for unresolved-name diagnostics -}
module Pudu.Lifecycle.Ledger
  ( Removal (..)
  , parseLedger
  , explainRemoved
  ) where

import Control.Exception (IOException, try)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, mapMaybe)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import qualified Data.List.NonEmpty as NonEmpty
import Pudu.Compiler.Library (libraryRoots)
import Pudu.Compiler.Manifest (findManifestRoot)
import Pudu.Diagnostic
  ( Diagnostic
  , Severity (Error)
  , diagnostic
  , diagnosticCode
  , diagnosticCodeText
  , diagnosticSpan
  , mkDiagnosticCode
  , withHelp
  )
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText)
import Pudu.Frontend.Syntax.Tree (Import (..), Module (..))
import Pudu.Lifecycle.Constants (removedName, unresolvedCodes)
import Pudu.Lsp.Json (Json (..), lookupField, textOf)
import qualified Pudu.Lsp.Json as Json
import Pudu.Source (Source, SourceName (..), Span, sourceName, sourceText, spanEnd, spanSource, spanStart, unOffset)
import System.FilePath (takeDirectory, (</>))

{-| One removed declaration. -}
data Removal = Removal
  { removalModule :: !Text
  , removalName :: !Text
  , removalDeprecated :: !(Maybe Text)
  , removalRemoved :: !Text
  , removalNote :: !Text
  , removalUseInstead :: !(Maybe Text)
  }
  deriving stock (Eq, Show)

{-| Entries of a schema-2 `lifecycle.json`; empty for any other document. -}
parseLedger :: Text -> [Removal]
parseLedger contents = case Json.parse contents of
  Just document
    | Just (JsonNumber 2) <- lookupField "schema" document
    , Just (JsonArray entries) <- lookupField "removed" document ->
        mapMaybe removal entries
  _ -> []
 where
  removal entry = do
    owner <- textField "module"
    name <- textField "name"
    removed <- textField "removed"
    pure Removal
      { removalModule = owner
      , removalName = name
      , removalDeprecated = textField "deprecated"
      , removalRemoved = removed
      , removalNote = fromMaybe "" (textField "note")
      , removalUseInstead = textField "useInstead"
      }
   where
    textField key = lookupField key entry >>= textOf

{-| Unresolved-name diagnostics whose name a ledger lists, as E3114.
    Ledgers are read only when such a diagnostic exists. -}
explainRemoved :: Maybe Source -> Map ModuleName Module -> Map ModuleName Source -> [Diagnostic] -> IO [Diagnostic]
explainRemoved root modules sources diagnostics
  | not (any unresolved diagnostics) = pure diagnostics
  | otherwise = do
      ledger <- readLedgers root
      pure (if null ledger then diagnostics else map (explain ledger) diagnostics)
 where
  unresolved found = Set.member (diagnosticCodeText (diagnosticCode found)) unresolvedCodes
  byName = Map.fromList [(sourceName source, (name, source)) | (name, source) <- Map.toList sources]
  explain ledger found
    | not (unresolved found) = found
    | otherwise = fromMaybe found $ do
        let at = diagnosticSpan found
        (owner, source) <- Map.lookup (spanSource at) byName
        parsed <- Map.lookup owner modules
        let written = Text.strip (sliced source at)
            (qualifier, name) = Text.breakOnEnd "." written
            owners = ownersOf (moduleImports parsed) (Text.dropEnd 1 qualifier)
        entry <- lookupRemoval ledger owners name
        rebuilt entry at
  lookupRemoval ledger owners name =
    case [entry | entry <- ledger, removalName entry == name, removalModule entry `elem` owners] of
      entry : _ -> Just entry
      [] -> Nothing
  rebuilt entry at = do
    code <- mkDiagnosticCode removedName
    let path = removalModule entry <> "." <> removalName entry
    base <- diagnostic code Error at (path <> " was removed in " <> removalRemoved entry)
    pure (withHelp (help entry) base)
  help entry =
    Text.intercalate "; " (filter (not . Text.null)
      [ maybe "" (\version -> "deprecated since " <> version <> ": " <> removalNote entry) (removalDeprecated entry)
      , maybe "" ("use " <>) (removalUseInstead entry)
      ])

-- Modules a qualifier names; every import when the qualifier is empty.
ownersOf :: [Located Import] -> Text -> [Text]
ownersOf imports qualifier
  | Text.null qualifier = map (moduleNameText . target) imports
  | otherwise = [moduleNameText (target value) | value <- imports, written value == qualifier || moduleNameText (target value) == qualifier]
 where
  target (Located _ value) = locatedValue (importModule value)
  written located@(Located _ value) = maybe (lastSegment (target located)) locatedValue (importAlias value)
  lastSegment (ModuleName segments) = NonEmpty.last segments

sliced :: Source -> Span -> Text
sliced source at =
  let start = unOffset (spanStart at)
   in Text.take (unOffset (spanEnd at) - start) (Text.drop start (sourceText source))

-- Ledger entries from the library root and the package root.
readLedgers :: Maybe Source -> IO [Removal]
readLedgers root = do
  libraries <- libraryRoots
  package <- case root of
    Nothing -> pure Nothing
    Just source -> findManifestRoot (takeDirectory (Text.unpack (sourcePath source)))
  let candidates = map (</> "lifecycle.json") (take 1 libraries <> maybe [] pure package)
  concat <$> mapM readOne candidates
 where
  sourcePath source = unSourceName (sourceName source)
  readOne path = do
    contents <- try (TextIO.readFile path) :: IO (Either IOException Text)
    pure (either (const []) parseLedger contents)
