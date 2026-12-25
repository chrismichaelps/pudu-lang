{-| @Repl.Suggest.Module — what may be written at the prompt's cursor -}
module Pudu.Repl.Suggest
  ( Suggestions (..)
  , suggestionsFor
  ) where

import Data.List (nub, sort)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Lsp.Analysis (analyseEntries, documentSourceRoot)
import Pudu.Lsp.Completion (completionRepaired)
import Pudu.Lsp.Documents (emptyDocuments, rememberAnalysis)
import Pudu.Lsp.Feature (positionAt)
import Pudu.Lsp.Json (Json (..), lookupField, textOf)
import Pudu.Lsp.ModuleCatalog (moduleCatalog)
import Pudu.Lsp.Protocol (positionJson)
import Pudu.Lsp.Quotation (Quotation (..), quotationAt)
import Pudu.Repl.Command (Command (..), Entry (..), parseEntry)
import Pudu.Repl.Complete (CompletionSource, completionsFor, isNameCharacter)
import Pudu.Repl.Session (LoadedModule (..), Session (..), entryBuffer, sessionFunction)
import System.Directory (getCurrentDirectory, makeAbsolute)

{-| The end of the line a choice replaces, and the choices, sorted and without
    duplicates. -}
data Suggestions = Suggestions
  { suggestedWord :: !Text
  , suggestedNames :: ![Text]
  }
  deriving stock (Eq, Show)

{-| What the text before the cursor is asking for. -}
data Wanted
  = WantsText
  | WantsModule
  | WantsExpression !Text

{-| Complete the line before the cursor. The entry is checked and never run. -}
suggestionsFor :: CompletionSource -> Session -> Text -> IO Suggestions
suggestionsFor source session line = case wantedBy line of
  WantsText -> pure (offered lineWord (textual lineWord))
  WantsModule -> do
    root <- sessionRoot session
    offered lineWord <$> moduleCatalog root
  WantsExpression entry | Just QuotedText <- quotationAt entry (Text.length entry) -> pure (offered "" [])
  WantsExpression entry -> do
    let member = Text.takeWhileEnd isMemberCharacter entry
        beforeMember = Text.stripEnd (Text.dropEnd (Text.length member) entry)
        followsDot = Text.isSuffixOf "." beforeMember && not (Text.isSuffixOf ".." beforeMember)
    names <- engineNames session entry
    pure $
      if followsDot
        then offered member names
        else offered member (names <> textual member)
 where
  lineWord = Text.takeWhileEnd completes line
  completes character = isNameCharacter character || character == ':' || character == '+'
  textual word = completionsFor source (Text.dropEnd (Text.length word) line) word

offered :: Text -> [Text] -> Suggestions
offered word = Suggestions word . sort . nub . filter (Text.isPrefixOf word)

isMemberCharacter :: Char -> Bool
isMemberCharacter character = isNameCharacter character && character /= '.'

{-| A command's argument is completed as what the command reads. -}
wantedBy :: Text -> Wanted
wantedBy line = case Text.stripPrefix ":" (Text.stripStart line) of
  Just body
    | Text.null argument -> WantsText
    | otherwise -> case parseEntry (":" <> name <> " _") of
        CommandEntry (ShowType _) -> WantsExpression (Text.stripStart argument)
        CommandEntry (TimeExpr _) -> WantsExpression (Text.stripStart argument)
        CommandEntry (Browse _) -> WantsModule
        _ -> WantsText
   where
    (name, argument) = Text.break (`elem` [' ', '\t']) body
  Nothing
    | "import" : rest <- Text.words line, length rest <= 1, not (Text.isInfixOf "{" line)
    , Text.isInfixOf "import " line -> WantsModule
    | otherwise -> WantsExpression line

{-| The names the completion engine answers for an unfinished entry, read in
    the buffer an ordinary submission of it would compile. -}
engineNames :: Session -> Text -> IO [Text]
engineNames session entry = do
  placed <- entryBuffer session entry
  case placed of
    Nothing -> pure []
    Just (buffer, start) -> do
      root <- sessionRoot session
      let analyse = analyseEntries sessionFunction root interactiveUri
      analysis <- analyse buffer
      let cursor = positionAt buffer (start + Text.length entry)
          request = JsonObject
            [ ("textDocument", JsonObject [("uri", JsonText interactiveUri)])
            , ("position", positionJson cursor)
            ]
      reply <- completionRepaired analyse (moduleCatalog root)
        (rememberAnalysis interactiveUri analysis emptyDocuments) request
      pure $ case reply of
        JsonArray items ->
          [ label
          | item <- items
          , Just label <- [lookupField "label" item >>= textOf]
          , Text.all isNameCharacter label
          ]
        _ -> []

{-| Imports resolve from the loaded file's source root, or from the working
    directory when no file is loaded. -}
sessionRoot :: Session -> IO FilePath
sessionRoot session = case sessionLoaded session of
  Nothing -> getCurrentDirectory
  Just loaded -> do
    path <- makeAbsolute (loadedPath loaded)
    documentSourceRoot [] ("file://" <> Text.pack path) (loadedText loaded)

interactiveUri :: Text
interactiveUri = "<interactive>"
