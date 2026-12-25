{-| @Repl.Stopped.Module — a stopped run, and entries read inside it -}
module Pudu.Repl.Stopped
  ( Event (..)
  , Going (..)
  , Pause (..)
  , Reason (..)
  , Run (..)
  , Stops (..)
  , enterStopped
  , localsShown
  , noStops
  , typeInStopped
  ) where

import Control.Concurrent (ThreadId)
import Control.Concurrent.MVar (MVar)
import Control.Exception (SomeException)
import Data.List.NonEmpty (NonEmpty)
import qualified Data.List.NonEmpty as NonEmpty
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (isJust, listToMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (CompileResult (..))
import Pudu.Diagnostic (Diagnostic, Severity (Error), diagnostic, diagnosticSpan, hasErrors, mkDiagnosticCode, withHelp)
import Pudu.Eval (evaluateBlockInFrame)
import Pudu.Eval.Env (Env, Eval (..), Evaluator (..), Fixed (..), Passage (..), changeFixed)
import Pudu.Eval.Program (endedEarly)
import Pudu.Eval.Render (renderValue)
import Pudu.Eval.Value (Value)
import Pudu.Eval.Watch (inStopped, localValues)
import Pudu.Frontend.Lexer (LexResult (..), lexSource)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Block (..), Module (..), Statement (ExpressionStatement))
import Pudu.Frontend.Syntax.Walk (declarationBlocks)
import Pudu.Frontend.Token (Keyword (..), Token (..), TokenKind (..))
import Pudu.Repl.Session
  ( EntryKind (..)
  , EntryResult (..)
  , Session (..)
  , classifyEntry
  , compileOver
  , invalidEntryStart
  )
import Pudu.Repl.Stop (Breakpoint, Place (..))
import Pudu.Source
  ( Source
  , SourceName (..)
  , Span
  , emptySpan
  , newSource
  , sameSpanSource
  , sourceName
  , sourceText
  , spanEnd
  , spanStart
  , unOffset
  )
import Pudu.Type (Type (TupleTypeValue), renderType, widestWithin)
import System.Console.Haskeline (InputT)

{-| @Repl.Stopped.Going — how far a run goes before it stops by itself -}
data Going
  = ToBreakpoint
  | ToNextStatement
  | {-| To the next statement with at most this many calls open. -}
    WithinCalls !Int
  deriving stock (Eq, Show)

data Reason
  = Arrived
  | AtBreakpoint !Int
  | Failing !Diagnostic

{-| @Repl.Stopped.Pause — where a run stopped, and what it holds there -}
data Pause = Pause
  { pauseReason :: !Reason
  , pausePlace :: !Place
  , pauseAt :: !Span
  {-| The calls the run is inside, innermost first, each with its place. -}
  , pausePassages :: ![(Passage, Maybe Place)]
  , pauseEnv :: !Env
  {-| The bindings the reader added here, oldest first. -}
  , pauseAdded :: ![Text]
  }

data Event
  = Paused !Pause
  | Ended !(Either SomeException EntryResult)

{-| @Repl.Stopped.Run — a run on a thread of its own, which waits for an answer
    each time it stops -}
data Run = Run
  { runThread :: !ThreadId
  , runEvents :: !(MVar Event)
  , runAnswers :: !(MVar (Going, Env))
  , runPause :: !(Maybe Pause)
  , runLocals :: ![Text]
  {-| What the prompt does with the outcome. -}
  , runFinish :: !(Either SomeException EntryResult -> InputT IO Session)
  }

{-| @Repl.Stopped.Stops — the breakpoints, and the run that is stopped -}
data Stops = Stops
  { stopPoints :: !(Map Int Breakpoint)
  , stopNext :: !Int
  , stopRun :: !(Maybe Run)
  }

noStops :: Stops
noStops = Stops Map.empty 1 Nothing

{-| An entry as it stands in the text of the function a run stopped in. -}
data Inside = Inside
  { insideSource :: !Source
  , insideLine :: !Int
  , insideDiagnostics :: ![Diagnostic]
  , insideType :: !(Maybe Type)
  , insideBlock :: !(Maybe (Located Block))
  , insideKinds :: !(Map Span Text)
  }

{-| Compile an entry just before the statement a run stopped at, after what the
    reader already bound there. It is checked against exactly the names, types
    and imports the statement itself is, whichever module that is in. -}
placeInside :: Session -> Pause -> Text -> IO (Maybe Inside)
placeInside session pause entry = do
  replacement <- newSource (sourceName original) whole
  compiled <- compileOver session (placeModule (pausePlace pause)) replacement
  pure (read' <$> compiled)
 where
  original = placeSource (pausePlace pause)
  whole = before <> entry <> "\n" <> middle <> closing <> after
  expression = any (passageExpression . fst) (take 1 (pausePassages pause))
  (opening, closing) = if expression then ("{", "\n}") else ("", "")
  start = unOffset (spanStart (pauseAt pause))
  finish = unOffset (spanEnd (pauseAt pause))
  text = sourceText original
  before = Text.take start text <> opening <> "\n" <> Text.concat (map (<> "\n") (pauseAdded pause))
  middle = Text.take (finish - start) (Text.drop start text)
  after = Text.drop finish text
  from = Text.length before
  to = from + Text.length entry
  within source spanValue =
    sameSpanSource spanValue (emptySpan source)
      && unOffset (spanStart spanValue) >= from && unOffset (spanEnd spanValue) <= to
  read' (source, result) =
    let reports = compileDiagnostics result
        own = filter (within source . diagnosticSpan) reports
        shown = if hasErrors reports && not (hasErrors own) then take 1 reports else own
        entered = listToMaybe
          [ asBlock found
          | declaration <- maybe [] moduleDeclarations (compileModule result)
          , block <- declarationBlocks declaration
          , let statements = filter (within source . locatedSpan) (blockStatements (locatedValue block))
          , Just found <- [NonEmpty.nonEmpty statements]
          ]
     in Inside
          { insideSource = source
          , insideLine = Text.count "\n" before + 1
          , insideDiagnostics = shown
          , insideType = compileTypes result >>= widestWithin from to
          , insideBlock = entered
          , insideKinds = Map.filterWithKey (\at _ -> within source at) (compileIntegerKinds result)
          }

{-| Statements to run in a frame that is already open. An expression at the end
    is what they answer. -}
asBlock :: NonEmpty (Located Statement) -> Located Block
asBlock statements = case NonEmpty.last statements of
  Located at (ExpressionStatement value) -> Located at (Block (NonEmpty.init statements) (Just value))
  Located at _ -> Located at (Block (NonEmpty.toList statements) Nothing)

{-| Evaluate an entry inside a stopped run. What it assigns, the run goes on
    with; what it binds, later entries there may read. -}
enterStopped :: Session -> Pause -> Text -> IO (EntryResult, Pause)
enterStopped session pause entry = do
  probe <- newSource (SourceName "<interactive>") entry
  let tokens = lexTokens (lexSource probe)
      kind = classifyEntry tokens
      refused source line reports = (outcome kind source line reports Nothing Nothing, pause)
  case (invalidEntryStart tokens, kind) of
    (Just report, _) -> pure (refused probe 1 [report])
    _ | kind `elem` [ImportEntry, DeclarationEntry] ->
          pure (refused probe 1 (stoppedReport (emptySpan probe) "a stopped run takes expressions and bindings"
            "use :continue or :abandon first, then declare or import"))
    _ -> do
      placed <- placeInside session pause entry
      case placed of
        Nothing -> pure (refused probe 1 (stoppedReport (emptySpan probe)
          "the function the run stopped in can no longer be compiled" "use :continue or :abandon"))
        Just inside
          | hasErrors (insideDiagnostics inside) ->
              pure (refused (insideSource inside) (insideLine inside) (insideDiagnostics inside))
          | Just block <- insideBlock inside -> evaluated inside kind (any binds (take 1 tokens)) block
          | otherwise -> pure (refused probe 1 (stoppedReport (emptySpan probe)
              "this is not a statement or an expression" "enter one statement at a time"))
 where
  binds token = tokenKind token `elem` [Keyword KwLet, Keyword KwVar]
  outcome kind source line reports value found = EntryResult
    { resultSession = session
    , resultKind = kind
    , resultSource = source
    , resultFirstLine = line
    , resultDiagnostics = reports
    , resultResolution = Nothing
    , resultValue = value
    , resultType = found
    , resultAccepted = not (hasErrors reports)
    }
  evaluated inside kind binding block = do
    let Evaluator run = evaluateBlockInFrame block
        ready = changeFixed (\fixed -> fixed{fixedIntegerKinds = Map.union (insideKinds inside) (fixedIntegerKinds fixed)})
        answered reports value = outcome kind (insideSource inside) (insideLine inside)
          (insideDiagnostics inside <> reports) value (insideType inside)
    ended <- inStopped (Evaluator run) (ready (pauseEnv pause))
    pure $ case ended of
      Done value env ->
        ( answered [] (if kind == ExpressionEntry then Just value else Nothing)
        , pause{pauseEnv = env, pauseAdded = pauseAdded pause <> [entry | binding]} )
      Unwound transfer _ ->
        let (message, help) = endedEarly transfer
         in (answered (stoppedReport (locatedSpan block) message (maybe "" id help)) Nothing, pause)
      Aborted stop -> (answered [stop] Nothing, pause)

stoppedReport :: Span -> Text -> Text -> [Diagnostic]
stoppedReport at message help = foldMap pure $ do
  code <- mkDiagnosticCode "E7001"
  withHelp help <$> diagnostic code Error at message

{-| The type of an expression where a run stopped, or what is wrong with it. -}
typeInStopped :: Session -> Pause -> Text -> IO (Source, Int, [Diagnostic], Maybe Type)
typeInStopped session pause entry = do
  placed <- placeInside session pause entry
  case placed of
    Nothing -> do
      probe <- newSource (SourceName "<interactive>") entry
      pure (probe, 1, [], Nothing)
    Just inside -> pure (insideSource inside, insideLine inside, insideDiagnostics inside, insideType inside)

{-| Each name the stopped call has bound, with its type and value. -}
localsShown :: Session -> Pause -> IO [(Text, Text)]
localsShown session pause = do
  held <- Map.filterWithKey (\name _ -> written name) <$> localValues (pauseEnv pause)
  types <- typesOf (Map.keys held)
  pure [(name, line name value types) | (name, value) <- Map.toAscList held]
 where
  written name = isJust (listToMaybe (Text.unpack name)) && Text.all wordCharacter name && not ("__" `Text.isPrefixOf` name)
  wordCharacter character = character == '_' || character `notElem` (".:$#<> " :: String)
  line :: Text -> Value -> Map Text Text -> Text
  line name value types = name <> maybe "" (": " <>) (Map.lookup name types) <> " = " <> renderValue value
  typesOf names = case names of
    [] -> pure Map.empty
    [name] -> maybe Map.empty (Map.singleton name . renderType) . typed <$> typeInStopped session pause name
    _ -> do
      found <- typed <$> typeInStopped session pause ("(" <> Text.intercalate ", " names <> ")")
      pure $ case found of
        Just (TupleTypeValue members) -> Map.fromList (zip names (map renderType members))
        _ -> Map.empty
  typed (_, _, reports, found) = if hasErrors reports then Nothing else found
