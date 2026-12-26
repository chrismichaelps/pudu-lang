{-| @Repl.Save.Module — writes a session as a module -}
module Pudu.Repl.Save
  ( Saved (..)
  , renderSavedModule
  , savedModuleName
  ) where

import Data.Char (isAlphaNum, isAscii, isAsciiUpper, toUpper)
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (FrontendResult (..), runFrontend)
import Pudu.Frontend.Lexer (LexResult (..), lexSource)
import Pudu.Frontend.Parser.Declaration.Block (parseBlock)
import Pudu.Frontend.Parser.State (runParser)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Pattern (patternBindings)
import Pudu.Frontend.Syntax.Tree (Block (..), Declaration (..), Function (..), Module (..), Statement (..))
import Pudu.Repl.Session (Session (..))
import Pudu.Source (SourceName (SourceName), newSource)
import System.FilePath (takeBaseName)

{-| A module's text, and how many of the session's statements it leaves out. -}
data Saved = Saved
  { savedText :: !Text
  , savedOmitted :: !Int
  }

{-| A session as a module that runs: its declarations, and a `main` holding its
    statements. A name bound again opens a block, because a file declares a name
    once in a block. A session that declares its own `main` keeps it, and its
    statements, which have no place left, are counted instead of written. -}
renderSavedModule :: Text -> Session -> IO Saved
renderSavedModule name session = do
  statements <- mapM (\text -> (,) text <$> boundNames text) (sessionStatements session)
  ownMain <- declaresMain (sessionDeclarations session)
  let heading = ["module " <> name] <> sessionImports session <> sessionDeclarations session
      entry = ["export fn main() -> Int {"] <> nested 1 Set.empty statements <> ["  0", "}"]
  pure $ if ownMain
    then Saved (Text.unlines heading) (length statements)
    else Saved (Text.unlines (heading <> entry)) 0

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

{-| The module a file holds, which is the file's own name. A file whose name
    cannot name a module answers the nearest one that can. -}
savedModuleName :: FilePath -> Either Text Text
savedModuleName path
  | base == Text.unpack nearest = Right nearest
  | otherwise = Left nearest
 where
  base = takeBaseName path
  nearest = Text.pack $ case dropWhile (not . startsName) (filter inName base) of
    [] -> "Session"
    first : rest -> toUpper first : rest
  startsName character = isAsciiUpper (toUpper character)
  inName character = isAscii character && (isAlphaNum character || character == '_')

{-| Whether one of the declarations is a function named `main`. -}
declaresMain :: [Text] -> IO Bool
declaresMain declarations = do
  source <- newSource (SourceName "<interactive>") (Text.unlines ("module Session" : declarations))
  pure (maybe False (any named . moduleDeclarations) (frontendModule (runFrontend source)))
 where
  named (Located _ declaration) = case declaration of
    FunctionDeclaration held -> locatedValue (functionName held) == "main"
    _ -> False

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
