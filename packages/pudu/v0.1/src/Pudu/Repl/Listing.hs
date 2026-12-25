{-| @Repl.Listing.Module — the source a session was compiled from -}
module Pudu.Repl.Listing
  ( listSource
  ) where

import Data.List (find)
import Data.Maybe (fromMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Read as TextRead
import Pudu.Compiler (recoveredSyntax)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Declaration (..)
  , Function (..)
  , Macro (..)
  , Module (..)
  , Template (..)
  , Trait (..)
  , TypeDeclarationValue (..)
  )
import Pudu.Repl.ModuleText (ModuleText (..))
import Pudu.Repl.Session (LoadedModule (..), Session (..))
import Pudu.Source (SourceName (SourceName), newSource, sourceText, spanEnd, spanStart, unOffset)

{-| Answer `:list`: the loaded file, the lines around a line of it, or the
    declaration a name has in the session, the file or an imported module. -}
listSource :: Session -> Text -> IO [Text]
listSource session wanted = case (sessionLoaded session, TextRead.decimal wanted) of
  (Just loaded, _) | Text.null wanted -> pure (numbered 1 (Text.lines (loadedText loaded)))
  (Nothing, _) | Text.null wanted -> pure ["no file is loaded; name a declaration to list it"]
  (Just loaded, Right (line, rest)) | Text.null rest -> pure (around line (Text.lines (loadedText loaded)))
  (Nothing, Right (_ :: Int, rest)) | Text.null rest -> pure ["no file is loaded"]
  _ -> do
    found <- firstFound (map declaredIn places)
    pure (fromMaybe ["no source for '" <> wanted <> "'"] found)
 where
  (qualifier, member) = Text.breakOnEnd "." wanted
  places
    | Text.null qualifier =
        [(Entered, wanted, text) | text <- reverse (sessionDeclarations session)]
          <> [(Written, wanted, loadedText loaded) | loaded <- foldMap pure (sessionLoaded session)]
    | otherwise =
        [ (Written, member, text)
        | ModuleText name source <- sessionDependencyTexts session
        , let text = sourceText source
        , let named = Text.dropEnd 1 qualifier
        , name == named || Text.takeWhileEnd (/= '.') name == named
        ]
  declaredIn (origin, name, text) = declarationLines origin name text

firstFound :: [IO (Maybe a)] -> IO (Maybe a)
firstFound attempts = case attempts of
  [] -> pure Nothing
  first : rest -> first >>= maybe (firstFound rest) (pure . Just)

{-| How many lines are shown on each side of the one asked for. -}
surrounding :: Int
surrounding = 5

around :: Int -> [Text] -> [Text]
around line texts
  | line < 1 || line > length texts = ["the file has " <> Text.pack (show (length texts)) <> " lines"]
  | otherwise =
      let first = max 1 (line - surrounding)
       in numbered first (take (line + surrounding - first + 1) (drop (first - 1) texts))

numbered :: Int -> [Text] -> [Text]
numbered first texts = zipWith shown [first ..] texts
 where
  width = length (show (first + length texts - 1))
  shown number text = Text.justifyRight width ' ' (Text.pack (show number)) <> "  " <> text

{-| Where a listed text comes from: a prompt entry, which has no module line,
    or a module's own file. -}
data Origin = Entered | Written

{-| The line that makes a prompt entry readable as a module. -}
entryHeader :: Text
entryHeader = "module Entry\n"

{-| The lines of a declaration, with the documentation and attributes above it.
    Lines are numbered as the reader wrote them. -}
declarationLines :: Origin -> Text -> Text -> IO (Maybe [Text])
declarationLines origin name written = do
  source <- newSource (SourceName "<listing>") text
  let declared = maybe [] moduleDeclarations (snd (recoveredSyntax source))
      matching = find ((== Just name) . nameOf . locatedValue) declared
      texts = Text.lines text
      lineAt offset = Text.count "\n" (Text.take offset text) + 1
      region (Located at _) =
        let start = lineAt (unOffset (spanStart at))
            final = lineAt (max 0 (unOffset (spanEnd at) - 1))
            above = length (takeWhile introduces (reverse (take (start - 1) texts)))
            first = start - above
         in numbered (first - added) (take (final - first + 1) (drop (first - 1) texts))
  pure (region <$> matching)
 where
  (added, text) = case origin of
    Entered -> (1, entryHeader <> written)
    Written -> (0, written)
  introduces line = any (`Text.isPrefixOf` Text.stripStart line) ["///", "@"]

nameOf :: Declaration -> Maybe Text
nameOf declaration = case declaration of
  FunctionDeclaration value -> Just (locatedValue (functionName value))
  BindingDeclaration _ _ name _ _ _ -> Just (locatedValue name)
  TypeDeclaration value -> Just (locatedValue (typeName value))
  TraitDeclaration value -> Just (locatedValue (traitName value))
  TemplateDeclaration value -> Just (locatedValue (templateName value))
  MacroDeclaration value -> Just (locatedValue (macroName value))
  _ -> Nothing
