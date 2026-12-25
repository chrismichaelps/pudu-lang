{-| @Repl.Dispatch.Module — carries out one command or one entry -}
module Pudu.Repl.Dispatch
  ( continuationLine
  , runCommand
  , runMacro
  , runSource
  ) where

import Control.Exception (IOException, SomeException, fromException, throwIO, try)
import Control.Monad (unless)
import Control.Monad.IO.Class (liftIO)
import Data.IORef (modifyIORef', readIORef, writeIORef)
import Data.Int (Int64)
import Data.List (find)
import qualified Data.Map.Strict as Map
import Data.Maybe (catMaybes, fromMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import qualified GHC.Conc as Conc
import GHC.Clock (getMonotonicTime)
import Pudu.Doc (renderEntryLinesWith)
import Pudu.Doc.Search (Match (..), searchText)
import Pudu.Eval.Value (Value (StrValue))
import Pudu.Repl.Answer
  ( answerNamed
  , browseModule
  , emptyAs
  , performLoad
  , readSourceFile
  , reportEntry
  , showAst
  , showHelp
  , showState
  , showTokens
  , showType
  )
import Pudu.Repl.Command (Command (..), commandNamed)
import Pudu.Repl.Context (ReplContext (..), say)
import Pudu.Repl.Debug
  ( abandonRun
  , addBreakpoint
  , deleteBreakpoint
  , enterInStopped
  , goOn
  , listBreakpoints
  , showLocals
  , showWhere
  , startWatched
  , stopsWanted
  , typeWhereStopped
  , whenFree
  )
import Pudu.Repl.Describe (describeKindLines)
import Pudu.Repl.Held (heldFrom, heldName, heldSession, mentionsHeld, nameHeld)
import Pudu.Repl.Input (isTriviaOnly)
import Pudu.Repl.Listing (listSource)
import Pudu.Repl.Lookup (documented, informed, instancesOf)
import Pudu.Repl.Options (ReplOptions, ReplSettings (..))
import Pudu.Repl.Save (Saved (..), renderSavedModule, savedModuleName)
import Pudu.Repl.Script (deepestScript, enqueue, nextContinuation)
import Pudu.Repl.Session
  ( EntryResult (..)
  , LoadedModule (..)
  , Session (..)
  , contextSummary
  , emptySession
  , inspectContext
  , inspectDocs
  , submitEntryInContext
  , typeOfEntry
  )
import Pudu.Repl.Stopped (Going (..))
import Pudu.Repl.Setting (changeSetting)
import Pudu.Repl.Shell (argumentWords, changeDirectory, quotedText, runShell)
import Pudu.Repl.Startup (directoryScript, trustDirectory, untrustDirectory)
import Pudu.Type (renderType)
import System.Console.Haskeline (InputT)
import System.Directory (makeAbsolute)
import System.Environment (lookupEnv, withArgs)
import System.Exit (ExitCode (..))
import System.IO (hFlush, stdout)
import System.Process (callProcess)
import Text.Printf (printf)

runCommand :: ReplContext -> Session -> Command -> InputT IO (Maybe Session)
runCommand context session command = case command of
  Quit -> pure Nothing
  Help -> liftIO showHelp >> pure (Just session)
  Reset -> do
    liftIO (writeIORef (contextUndo context) [])
    say "session cleared"
    pure (Just emptySession)
  ClearScreen -> do
    liftIO (TextIO.putStr "\ESC[2J\ESC[H")
    pure (Just session)
  Undo -> do
    stack <- liftIO (readIORef (contextUndo context))
    case stack of
      [] -> say "nothing to undo" >> pure (Just session)
      previous : rest -> do
        liftIO (writeIORef (contextUndo context) rest)
        say "undid last entry"
        pure (Just previous)
  Save path
    | Text.null (Text.strip path) -> do
        say "usage: :save <file>"
        pure (Just session)
    | otherwise -> do
        let target = Text.unpack (Text.strip path)
        case savedModuleName target of
          Left nearest -> say ("a module's file carries its name, so '" <> Text.strip path
            <> "' cannot hold one; try " <> nearest <> ".pudu")
          Right name -> do
            rendered <- liftIO (renderSavedModule name session)
            written <- liftIO (try (TextIO.writeFile target (savedText rendered)) :: IO (Either IOException ()))
            say $ case written of
              Left err -> "could not save '" <> Text.strip path <> "': " <> Text.pack (show err)
              Right () -> "saved session to " <> Text.strip path <> leftOut (savedOmitted rendered)
        pure (Just session)
  TimeExpr expr
    | Text.null (Text.strip expr) -> do
        say "usage: :time <expr>"
        pure (Just session)
    | otherwise -> do
        Just <$> runEntry id True context session (Text.strip expr)
  History -> do
    let entries = contextSummary session
    if null entries
      then say "no entries yet"
      else mapM_ (\(idx, line) -> say (Text.pack (show (idx :: Int)) <> ". " <> line)) (zip [1 ..] entries)
    pure (Just session)
  Load path
    | Text.null (Text.strip path) -> do
        say "usage: :load <file>"
        pure (Just session)
    | otherwise ->
        Just <$> liftIO (performLoad options session (Text.unpack (Text.strip path)))
  Reload -> case sessionLoaded session of
    Nothing -> say "no file is loaded" >> pure (Just session)
    Just loaded -> Just <$> liftIO (performLoad options session (loadedPath loaded))
  Browse maybeMod -> liftIO (browseModule options session maybeMod) >> pure (Just session)
  Edit maybePath -> do
    settings <- liftIO (readIORef (contextSettings context))
    newSession <- liftIO (performEdit options settings session (resolveEditPath session maybePath))
    pure (Just newSession)
  ShowContext -> do
    let entries = contextSummary session
    if null entries
      then say "the session is empty"
      else mapM_ say entries
    pure (Just session)
  Break wanted -> addBreakpoint context session wanted >> pure (Just session)
  ListBreaks -> listBreakpoints context >> pure (Just session)
  Delete wanted -> deleteBreakpoint context wanted >> pure (Just session)
  Step entry
    | Text.null entry -> Just <$> goOn context session (const ToNextStatement)
    | otherwise -> Just <$> whenFree context session
        (startWatched context session ToNextStatement id entry (reportEnded context session entry Nothing))
  StepOver -> Just <$> goOn context session WithinCalls
  StepOut -> Just <$> goOn context session (WithinCalls . subtract 1)
  ContinueRun -> Just <$> goOn context session (const ToBreakpoint)
  Abandon -> abandonRun context >> pure (Just session)
  Where -> showWhere context >> pure (Just session)
  Locals -> showLocals context session >> pure (Just session)
  ShowType expression -> do
    typed <- liftIO (typeWhereStopped context session expression)
    unless typed $ liftIO $ do
      asked <- askedOf context session expression
      showType options asked expression
    pure (Just session)
  ShowTokens text -> liftIO (showTokens text) >> pure (Just session)
  ShowAst text -> liftIO (showAst options text) >> pure (Just session)
  BeginBlock -> Just <$> readBlock context session
  EndBlock -> do
    say "no multi-line block is open"
    pure (Just session)
  ShowInfo name -> asking "info" informed (notInScope name) name
  ShowKind name -> describe "kind" describeKindLines name
  ShowInstances name ->
    asking "instances" instancesOf ("no instances for '" <> Text.strip name <> "'") name
  ShowSetting flag -> adjust flag True
  ClearSetting flag -> adjust flag False
  ShowState topic -> do
    lines' <- liftIO (showState (contextSettings context) session (Text.strip topic))
    mapM_ say lines'
    pure (Just session)
  ShowDoc name -> asking "doc" documented (notInScope name) name
  Search query
    | Text.null (Text.strip query) -> do
        say "usage: :search <name or type>"
        say "a type query looks like 'Array[a] -> a'"
        pure (Just session)
    | otherwise -> do
        index <- liftIO (inspectDocs session)
        let found = foldMap (searchText (Text.strip query)) index
        mapM_ say $
          if null found
            then ["no results for " <> Text.strip query]
            else concatMap (renderEntryLinesWith False . matchEntry) (take searchLimit found)
        pure (Just session)
  RunShell typed -> do
    liftIO (hFlush stdout)
    liftIO (runShell typed) >>= mapM_ say
    pure (Just session)
  ChangeDirectory wanted -> do
    settled <- liftIO (fixedPath session)
    liftIO (changeDirectory wanted) >>= say
    pure (Just settled)
  RunScript path
    | Text.null path -> usage ":script <file>"
    | otherwise -> do
        contents <- liftIO (readSourceFile (Text.unpack path))
        case contents of
          Nothing -> say ("cannot read " <> path)
          Just text -> readNext context (Text.lines text)
        pure (Just session)
  Define argument -> do
    liftIO (defineMacro context session argument) >>= mapM_ say
    pure (Just session)
  Undefine name -> do
    known <- liftIO (readIORef (contextMacros context))
    if Map.member name known
      then liftIO (modifyIORef' (contextMacros context) (Map.delete name))
      else say ("no command ':" <> name <> "' is defined")
    pure (Just session)
  RunProduced expression
    | Text.null expression -> usage ":cmd <expression>"
    | otherwise -> Just <$> runProduced context session expression
  RunMain argument -> Just <$> runMain context session argument
  ListSource wanted -> do
    liftIO (listSource session wanted) >>= mapM_ say
    pure (Just session)
  TrustDirectory -> do
    liftIO trustDirectory >>= say
    liftIO directoryScript >>= mapM_ (readNext context)
    pure (Just session)
  UntrustDirectory -> liftIO untrustDirectory >>= say >> pure (Just session)
  RepeatLast -> do
    earlier <- liftIO (readIORef (contextRepeat context))
    case earlier of
      Nothing -> say "no command to repeat"
      Just line -> readNext context [line]
    pure (Just session)
  Unknown name -> do
    say ("unknown command ':" <> name <> "'")
    say "use :? for help."
    pure (Just session)
 where
  options = contextOptions context

  notInScope name = "not in scope: '" <> Text.strip name <> "'"

  asking cmdName answer missing name
    | Text.null (Text.strip name) = usage (":" <> cmdName <> " <name>")
    | otherwise = do
        liftIO (answerNamed answer missing session (Text.strip name)) >>= mapM_ say
        pure (Just session)

  describe cmdName render name
    | Text.null (Text.strip name) = do
        say ("usage: :" <> cmdName <> " <name>")
        pure (Just session)
    | otherwise = do
        (_, parsed, _) <- liftIO (inspectContext session)
        case parsed of
          Nothing -> say "the session is empty"
          Just moduleValue ->
            mapM_ say $
              emptyAs
                (notInScope name)
                (render moduleValue (Text.strip name))
        pure (Just session)

  adjust argument wanted = do
    changed <- liftIO (changeSetting (contextSettings context) argument wanted)
    mapM_ say changed
    pure (Just session)

  usage text = say ("usage: " <> text) >> pure (Just session)

{-| How many search results one prompt shows.

    A prompt is not a results page: past a screenful the reader has stopped
    reading and should refine the query instead. -}
searchLimit :: Int
searchLimit = 20

runSource :: ReplContext -> Session -> Text -> InputT IO Session
runSource context session text = do
  stopped <- liftIO (enterInStopped context session text)
  if stopped then pure session else runEntry id False context session text

{-| Submit one entry and report it. `around` is what the submission runs in. -}
runEntry
  :: (IO EntryResult -> IO EntryResult) -> Bool -> ReplContext -> Session -> Text -> InputT IO Session
runEntry around forceTiming context before text = whenFree context before $ do
  named <- withLastResult context before text
  maybe (pure before) (\session -> submitReported around forceTiming context session text) named

submitReported
  :: (IO EntryResult -> IO EntryResult) -> Bool -> ReplContext -> Session -> Text -> InputT IO Session
submitReported around forceTiming context session text = do
  settings <- liftIO (readIORef (contextSettings context))
  started <- if forceTiming || settingShowTiming settings
    then liftIO (Conc.setAllocationCounter maxBound >> Just <$> getMonotonicTime)
    else pure Nothing
  watched <- liftIO (stopsWanted context)
  if watched
    then startWatched context session ToBreakpoint around text (reportEnded context session text started)
    else liftIO (try (around (submitEntryInContext (contextRuntime context)
      (writeIORef (contextCurrent context)) session text))) >>= reportEnded context session text started

{-| Report how a run ended. Only the end of the process is an ending; anything
    else that escaped the evaluator goes on to whoever runs the prompt. -}
reportEnded
  :: ReplContext -> Session -> Text -> Maybe Double -> Either SomeException EntryResult -> InputT IO Session
reportEnded context session text started ended = case ended of
  Right result -> reportAccepted context session text started result
  Left problem -> case fromException problem of
    Just code -> session <$ say (endedWith code)
    Nothing -> liftIO (throwIO problem)

{-| An entry that ends the process ends only itself. -}
endedWith :: ExitCode -> Text
endedWith code = "the entry ended with status " <> case code of
  ExitSuccess -> "0"
  ExitFailure status -> Text.pack (show status)

reportAccepted :: ReplContext -> Session -> Text -> Maybe Double -> EntryResult -> InputT IO Session
reportAccepted context session text started result = do
  settings <- liftIO (readIORef (contextSettings context))
  liftIO (reportEntry (contextOptions context) settings result)
  case started of
    Nothing -> pure ()
    Just beginning -> do
      finished <- liftIO getMonotonicTime
      allocEnd <- liftIO Conc.getAllocationCounter
      say (formatMetrics (finished - beginning) (maxBound - allocEnd))
  liftIO (mapM_ (writeIORef (contextHeld context) . Just) (heldFrom text result))
  whenSessionChanged context session (resultSession result)
  pure (resultSession result)

whenSessionChanged :: ReplContext -> Session -> Session -> InputT IO ()
whenSessionChanged context previous next
  | next /= previous = liftIO (modifyIORef' (contextUndo context) (previous :))
  | otherwise = pure ()

{-| The session an entry is submitted to: with the last result named when the
    entry reads it. When it can no longer be named, an entry that means something
    without it goes on, and any other is refused with the reason. -}
withLastResult :: ReplContext -> Session -> Text -> InputT IO (Maybe Session)
withLastResult context session entry = do
  held <- liftIO (readIORef (contextHeld context))
  wanted <- liftIO (mentionsHeld entry)
  case held of
    Just found | wanted -> do
      named <- liftIO (nameHeld (contextRuntime context) (writeIORef (contextCurrent context)) session found)
      if resultAccepted named
        then do
          liftIO (writeIORef (contextHeld context) Nothing)
          pure (Just (resultSession named))
        else do
          alone <- liftIO (typeOfEntry session entry)
          case alone of
            Just _ -> pure (Just session)
            Nothing -> do
              say ("the last result cannot be named '" <> heldName <> "': its expression no longer means what it did")
              pure Nothing
    _ -> pure (Just session)

{-| The session a question about an expression is asked in. Asking changes
    nothing, so the last result is named only for the answer. -}
askedOf :: ReplContext -> Session -> Text -> IO Session
askedOf context session expression = do
  held <- readIORef (contextHeld context)
  wanted <- mentionsHeld expression
  pure (if wanted then maybe session (`heldSession` session) held else session)

continuationLine :: ReplContext -> InputT IO (Maybe Text)
continuationLine context = do
  settings <- liftIO (readIORef (contextSettings context))
  nextContinuation (contextPending context) (settingContinuation settings)

{-| Read lines before the reader is asked for more. -}
readNext :: ReplContext -> [Text] -> InputT IO ()
readNext context texts = do
  taken <- liftIO (enqueue (contextPending context) texts)
  unless taken $
    say ("stopped: more than " <> Text.pack (show deepestScript) <> " scripts were reading one another")

{-| Evaluate a text and read its lines as entries. -}
runProduced :: ReplContext -> Session -> Text -> InputT IO Session
runProduced context before expression = whenFree context before $ do
  named <- withLastResult context before expression
  case named of
    Nothing -> pure before
    Just session -> do
      result <- liftIO (submitEntryInContext (contextRuntime context)
        (writeIORef (contextCurrent context)) session expression)
      case resultValue result of
        Just (StrValue text) | resultAccepted result ->
          readNext context (Text.lines text)
        _ | resultAccepted result ->
              say ("this must be a Str, and it is " <> maybe "a statement" renderType (resultType result))
          | otherwise -> do
              settings <- liftIO (readIORef (contextSettings context))
              liftIO (reportEntry (contextOptions context) settings result)
      pure session

{-| Apply a command the reader defined to the rest of its line. -}
runMacro :: ReplContext -> Session -> Text -> Text -> InputT IO Session
runMacro context session function argument =
  runProduced context session ("(" <> function <> ")(" <> quotedText argument <> ")")

{-| Keep a command under a name that runs no command, whole or abbreviated, once its function is known to
    take a text and answer one. -}
defineMacro :: ReplContext -> Session -> Text -> IO [Text]
defineMacro context session argument
  | Text.null name || Text.null function = do
      known <- readIORef (contextMacros context)
      pure (emptyAs "usage: :def <name> <function from Str to Str>"
        [":" <> defined <> "  " <> body | (defined, body) <- Map.toAscList known])
  | Just taken <- commandNamed name = pure ["':" <> name <> "' already runs ':" <> taken <> "'"]
  | otherwise = do
      answered <- typeOfEntry session ("(" <> function <> ")(\"\")")
      case renderType <$> answered of
        Just "Str" -> [] <$ modifyIORef' (contextMacros context) (Map.insert name function)
        _ -> pure ["the function of ':" <> name <> "' must take a Str and answer a Str"]
 where
  (name, rest) = Text.break (`elem` [' ', '\t']) argument
  function = Text.strip rest

{-| Run the program's `main` with arguments of its own. -}
runMain :: ReplContext -> Session -> Text -> InputT IO Session
runMain context session argument = case argumentWords argument of
  Left problem -> session <$ say problem
  Right given -> do
    settings <- liftIO (readIORef (contextSettings context))
    answered <- liftIO (typeOfEntry session "main()")
    let arguments = if null given then settingArguments settings else given
        entry = if maybe False (Text.isPrefixOf "Task[" . renderType) answered then "await main()" else "main()"
        carried = withArgs (map Text.unpack arguments)
    runEntry carried False context session entry

{-| The session with its loaded file's path made absolute, so the file is found
    after the working directory changes. -}
fixedPath :: Session -> IO Session
fixedPath session = case sessionLoaded session of
  Nothing -> pure session
  Just loaded -> do
    path <- makeAbsolute (loadedPath loaded)
    pure session{sessionLoaded = Just loaded{loadedPath = path}}

formatMetrics :: Double -> Int64 -> Text
formatMetrics dt bytes =
  "[time: " <> formatTime dt <> " | heap: " <> formatBytes bytes <> "]"
 where
  formatTime t
    | t < 0.001 = Text.pack (printf "%.1f µs" (t * 1e6))
    | t < 1.0 = Text.pack (printf "%.2f ms" (t * 1e3))
    | otherwise = Text.pack (printf "%.3f s" t)

  formatBytes b
    | b < 1024 = Text.pack (show b) <> " B"
    | b < 1024 * 1024 = Text.pack (show (b `div` 1024)) <> " KB"
    | otherwise = Text.pack (printf "%.2f MB" (fromIntegral b / (1024 * 1024 :: Double)))

resolveEditPath :: Session -> Maybe Text -> FilePath
resolveEditPath session maybePath = case maybePath of
  Just p | not (Text.null (Text.strip p)) -> Text.unpack (Text.strip p)
  _ -> case sessionLoaded session of
    Just loaded -> loadedPath loaded
    Nothing -> "scratch.pudu"

performEdit :: ReplOptions -> ReplSettings -> Session -> FilePath -> IO Session
performEdit options settings session path = do
  visual <- lookupEnv "VISUAL"
  editor <- lookupEnv "EDITOR"
  let named = map Text.unpack (maybe [] pure (settingEditor settings)) <> catMaybes [visual, editor]
      prog = fromMaybe "nano" (find (not . null) named)
  result <- try (callProcess prog [path]) :: IO (Either IOException ())
  case result of
    Left err -> do
      TextIO.putStrLn ("editor error (" <> Text.pack prog <> "): " <> Text.pack (show err))
      pure session
    Right () -> performLoad options session path

readBlock :: ReplContext -> Session -> InputT IO Session
readBlock context session = collect []
 where
  collect gathered = do
    line <- continuationLine context
    case line of
      Nothing -> finish gathered
      Just raw
        | Text.strip raw == ":}" -> finish gathered
        | otherwise -> collect (raw : gathered)
  finish gathered
    | null gathered = pure session
    | otherwise = do
        let combined = Text.intercalate "\n" (reverse gathered)
        trivia <- liftIO (isTriviaOnly combined)
        if trivia
          then pure session
          else runSource context session combined

{-| What `:save` adds when the session's own `main` left no place for its
    statements. -}
leftOut :: Int -> Text
leftOut count
  | count == 0 = ""
  | otherwise = "; it has its own main, so " <> counted <> " left out"
 where
  counted
    | count == 1 = "1 statement was"
    | otherwise = Text.pack (show count) <> " statements were"
