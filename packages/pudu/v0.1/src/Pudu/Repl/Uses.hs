{-| @Repl.Uses.Module — the lines of a session that use a name -}
module Pudu.Repl.Uses
  ( usesOf
  ) where

import Data.List (nub, sort)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Repl.Evaluation (sessionFunction)
import Pudu.Repl.Session (LoadedModule (..), Session (..), inspectBuffer)
import Pudu.Semantic (Resolution (..))
import Pudu.Semantic.Symbol (Reference (..), Symbol (..), SymbolOrigin (..))
import Pudu.Source (spanStart, unOffset)

{-| Where a line stands: a line of the loaded file, or the prompt. -}
data Place = InFile !LoadedModule !Int | AtPrompt !Int

{-| Answer `:uses`: every line that reads the name, in the loaded file and in
    what was entered. A name that is local to one function is not looked for,
    since the prompt cannot write it. `Nothing` when the session has no such
    name, and no lines when nothing uses it. -}
usesOf :: Session -> Text -> IO (Maybe [Text])
usesOf session name = do
  (buffer, resolved) <- inspectBuffer session
  pure $ do
    resolution <- resolved
    let entered = Text.length (fst (Text.breakOn ("fn " <> sessionFunction <> "() {") buffer))
        wanted = Set.fromList
          [symbolId symbol | symbol <- resolutionSymbols resolution, symbolName symbol == name, reachable entered symbol]
        used =
          [ lineOf (Text.take (unOffset (spanStart (referenceSpan reference))) buffer)
          | reference <- resolutionReferences resolution
          , referenceSymbol reference `Set.member` wanted
          ]
    if Set.null wanted
      then Nothing
      else Just (map (shown buffer . placeOf session) (nub (sort used)))

{-| Names of the module, and those the entered statements bound. -}
reachable :: Int -> Symbol -> Bool
reachable entered symbol = case symbolOrigin symbol of
  ParameterOrigin -> False
  TypeParamOrigin -> False
  LocalOrigin -> boundAtPrompt
  PatternOrigin -> boundAtPrompt
  _ -> True
 where
  boundAtPrompt = maybe False ((> entered) . unOffset . spanStart) (symbolSpan symbol)

{-| The buffer holds the file's imports, the session's, and then the rest of
    the file, so a line after the imports stands lower than in the file. -}
placeOf :: Session -> Int -> Place
placeOf session line = case sessionLoaded session of
  Just loaded
    | line <= headerLines loaded -> InFile loaded line
    | line >= added + headerLines loaded, line - added <= fileLines loaded -> InFile loaded (line - added)
  _ -> AtPrompt line
 where
  added = sum (map (length . Text.splitOn "\n") (sessionImports session)) + 1
  headerLines loaded = lineOf (loadedPrefix loaded)
  fileLines loaded = length (Text.lines (Text.stripEnd (loadedText loaded)))

lineOf :: Text -> Int
lineOf before = Text.count "\n" before + 1

shown :: Text -> Place -> Text
shown buffer place = case place of
  InFile loaded line ->
    Text.pack (loadedPath loaded) <> ":" <> Text.pack (show line) <> "  " <> textAt line (loadedText loaded)
  AtPrompt line -> "entered  " <> textAt line buffer
 where
  textAt line = foldMap Text.strip . take 1 . drop (line - 1) . Text.lines
