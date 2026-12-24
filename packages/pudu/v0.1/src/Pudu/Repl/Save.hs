{-| @Repl.Save.Module — writes a session as a module -}
module Pudu.Repl.Save
  ( renderSavedModule
  ) where

import Data.Char (isAlphaNum, toUpper)
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Lexer (LexResult (..), lexSource)
import Pudu.Frontend.Parser.Declaration.Block (parseBlock)
import Pudu.Frontend.Parser.State (runParser)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Pattern (patternBindings)
import Pudu.Frontend.Syntax.Tree (Block (..), Declaration (..), Statement (..))
import Pudu.Repl.Session (Session (..))
import Pudu.Source (SourceName (SourceName), newSource)
import System.FilePath (takeBaseName)

{-| A session as a module that runs: its declarations, and a `main` holding its
    statements. A name bound again opens a block, because a file declares a name
    once in a block. -}
renderSavedModule :: FilePath -> Session -> IO Text
renderSavedModule path session = do
  statements <- mapM (\text -> (,) text <$> boundNames text) (sessionStatements session)
  pure . Text.unlines $
    ["module " <> moduleTitle path]
      <> sessionImports session
      <> sessionDeclarations session
      <> ["export fn main() -> Int {"]
      <> nested 1 Set.empty statements
      <> ["  0", "}"]

nested :: Int -> Set Text -> [(Text, Set Text)] -> [Text]
nested depth bound statements = case statements of
  [] -> []
  (text, names) : rest
    | Set.disjoint names bound -> written depth text <> nested depth (names <> bound) rest
    | otherwise ->
        [indented depth "{"] <> written (depth + 1) text <> nested (depth + 1) names rest <> [indented depth "}"]
 where
  written level = map (indented level) . Text.lines

indented :: Int -> Text -> Text
indented depth line = Text.replicate depth "  " <> line

moduleTitle :: FilePath -> Text
moduleTitle path = case filter isAlphaNum (takeBaseName path) of
  [] -> "Session"
  first : rest -> Text.pack (toUpper first : rest)

{-| The names a statement leaves bound in its block. -}
boundNames :: Text -> IO (Set Text)
boundNames text = do
  source <- newSource (SourceName "<interactive>") ("{\n" <> text <> "\n}")
  let LexResult{lexTokens} = lexSource source
      (Located _ block, _) = runParser source parseBlock lexTokens
  pure (Set.fromList (concatMap (bindings . locatedValue) (blockStatements block)))
 where
  bindings statement = case statement of
    DeclarationStatement (Located _ (BindingDeclaration _ _ name _ _ _)) -> [locatedValue name]
    LetPatternStatement _ pattern' _ _ -> map locatedValue (patternBindings pattern')
    LetElseStatement pattern' _ _ -> map locatedValue (patternBindings pattern')
    _ -> []
