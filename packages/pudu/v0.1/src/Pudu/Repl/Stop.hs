{-| @Repl.Stop.Module — the places a run stops at, and how a place is named -}
module Pudu.Repl.Stop
  ( Breakpoint (..)
  , Place (..)
  , breakpointText
  , breakpointsFor
  , placeIn
  , stopsAt
  ) where

import Data.List (find)
import Data.Maybe (isNothing, listToMaybe)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Read as TextRead
import Pudu.Compiler (recoveredSyntax)
import Pudu.Eval.Env (Passage (..))
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Block (..), Function (..), FunctionBody (..), Module (..))
import Pudu.Frontend.Syntax.Walk (WalkNode (..), declarationNodes)
import Pudu.Repl.Lookup (functionsNamed)
import Pudu.Repl.ModuleText (ModuleText (..))
import Pudu.Repl.Session (LoadedModule (..), Session (..), inspectWorld)
import Pudu.Source
  ( Position (..)
  , Source
  , SourceName (..)
  , Span
  , emptySpan
  , newSource
  , offsetPosition
  , sameSpanSource
  , sourceName
  , sourceText
  , spanOrigin
  , spanStart
  )

{-| @Repl.Stop.Breakpoint — where the reader asked a run to stop -}
data Breakpoint
  = {-| The first statement of a function, of the session or of a module. -}
    AtFunction !(Maybe Text) !Text
  | {-| A line of the loaded file. -}
    AtLine !Int
  deriving stock (Eq, Show)

breakpointText :: Breakpoint -> Text
breakpointText point = case point of
  AtFunction Nothing name -> name
  AtFunction (Just owner) name -> owner <> "." <> name
  AtLine line -> "line " <> Text.pack (show line)

{-| @Repl.Stop.Place — a statement, as the reader knows it -}
data Place = Place
  { placeSource :: !Source
  {-| The imported module it is in; none for the session's own text. -}
  , placeModule :: !(Maybe Text)
  , placeName :: !Text
  , placeLine :: !Int
  {-| The line of the loaded file, when it is one. -}
  , placeLoaded :: !(Maybe Int)
  , placeText :: !Text
  }

{-| Where a span is, when it is in the text compiled for this run or in a
    module that text imports. Code the compiler wrote is nowhere. -}
placeIn :: Session -> Source -> [ModuleText] -> Span -> Maybe Place
placeIn session own imported at
  | not (isNothing (spanOrigin at)) = Nothing
  | sameSpanSource at (emptySpan own) = ownPlace session own <$> lineOf own
  | otherwise = do
      ModuleText name source <- find (sameSpanSource at . emptySpan . textSource) imported
      line <- lineOf source
      pure (Place source (Just name) (unSourceName (sourceName source)) line Nothing (textAt source line))
 where
  lineOf source = positionLine <$> offsetPosition source (spanStart at)

textAt :: Source -> Int -> Text
textAt source line = Text.concat (take 1 (drop (line - 1) (Text.lines (sourceText source))))

{-| A line of the session's text as the reader wrote it: of the loaded file,
    with the prompt's imports taken out, or of what was entered. -}
ownPlace :: Session -> Source -> Int -> Place
ownPlace session source line = case sessionLoaded session of
  Just loaded | Just written <- inFile loaded ->
    Place source Nothing (Text.pack (loadedPath loaded)) written (Just written) (textAt source line)
  _ -> Place source Nothing "<interactive>" (max 1 (line - entered)) Nothing (textAt source line)
 where
  count = length . Text.lines
  imports = sum (map count (sessionImports session))
  bodyOf = Text.dropWhileEnd (== '\n') . loadedRest
  prefixLines loaded = count (loadedPrefix loaded)
  loadedLines loaded = prefixLines loaded + Text.count "\n" (bodyOf loaded)
  inFile loaded
    | line <= prefixLines loaded = Just line
    | written > prefixLines loaded && written <= loadedLines loaded = Just written
    | otherwise = Nothing
   where
    written = line - imports - 1
  before = maybe (1 + imports) (\loaded -> loadedLines loaded + imports + 1) (sessionLoaded session)
  {-| The lines above the declaration the line is in. -}
  entered = last (before : takeWhile (< line) (scanl (+) before (map count (sessionDeclarations session))))

{-| The breakpoint a statement is at, if any. -}
stopsAt :: [(Int, Breakpoint)] -> Place -> Passage -> Maybe Int
stopsAt points place passage = fst <$> find (reached . snd) points
 where
  reached point = case point of
    AtFunction owner name ->
      isNothing (passageBefore passage) && passageFunction passage == name && placeModule place == owner
    AtLine line -> placeLoaded place == Just line

{-| The breakpoints a request means, or why it means none. -}
breakpointsFor :: Session -> Text -> IO (Either Text [Breakpoint])
breakpointsFor session wanted = case TextRead.decimal wanted of
  Right (line, rest) | Text.null rest -> case sessionLoaded session of
    Nothing -> pure (Left "no file is loaded; name a function to stop in")
    Just loaded -> do
      lines' <- statementLines (loadedText loaded)
      pure $ case listToMaybe (filter (>= line) lines') of
        Nothing -> Left ("no statement starts at or after line " <> wanted)
        Just found -> Right [AtLine found]
  _ -> do
    world <- inspectWorld session
    pure $ case functionsNamed world wanted of
      [] -> Left ("no function named '" <> wanted <> "'")
      found -> Right (map (uncurry AtFunction) found)

{-| The lines a statement of a function starts on, first to last. -}
statementLines :: Text -> IO [Int]
statementLines text = do
  source <- newSource (SourceName "<loaded>") text
  let declared = maybe [] moduleDeclarations (snd (recoveredSyntax source))
      places = concatMap reachedBy (concatMap declarationNodes declared)
  pure (Set.toAscList (Set.fromList (map positionLine (concatMap (foldMap pure . offsetPosition source . spanStart) places))))
 where
  reachedBy node = case node of
    BlockNode (Located _ block) ->
      map locatedSpan (blockStatements block) <> foldMap (pure . locatedSpan) (blockResult block)
    FunctionNode function | Just (Located _ (ExpressionBody expression)) <- functionBody function ->
      [locatedSpan expression]
    _ -> []
