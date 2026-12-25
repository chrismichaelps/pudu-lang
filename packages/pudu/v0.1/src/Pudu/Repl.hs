{-| @Repl.Module — runs the puduci interactive session -}
module Pudu.Repl
  ( ReplOptions (..)
  , banner
  , defaultReplOptions
  , runRepl
  ) where

import Control.Exception (finally)
import Control.Monad (forM_)
import Control.Monad.IO.Class (liftIO)
import Data.IORef (IORef, newIORef, readIORef, writeIORef)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Cli.Banner (printReplBanner)
import Pudu.Diagnostic (diagnosticMessage)
import Pudu.Eval.Context (withEvaluationContext)
import Pudu.Repl.Answer (performLoad)
import Pudu.Repl.Command (Command (..), Entry (..), commandNames, parseEntry)
import Pudu.Repl.Complete (CompletionSource (..), wantsFilename)
import Pudu.Repl.Context (ReplContext (..), adoptSession, refreshNames, say)
import Pudu.Repl.Debug (endStopped, stoppedPrompt)
import Pudu.Repl.Dispatch (continuationLine, runCommand, runMacro, runSource)
import Pudu.Repl.Held (Held, heldSession, mentionsHeld)
import Pudu.Repl.Input (isTriviaOnly, readContinuation)
import Pudu.Repl.Options (ReplOptions (..), ReplSettings (..), defaultReplOptions, defaultReplSettings)
import Pudu.Repl.Script (abandon, enqueue, nextLine)
import Pudu.Repl.Session (EntryResult (..), Session (..), emptySession, submitEntryInContext)
import Pudu.Repl.Stopped (noStops)
import Pudu.Repl.Startup (startupScripts)
import Pudu.Repl.Suggest (Suggestions (..), suggestionsFor)
import Pudu.Version (versionText)
import System.Console.Haskeline
  ( Completion (..)
  , CompletionFunc
  , InputT
  , Settings (..)
  , completeFilename
  , defaultSettings
  , handleInterrupt
  , runInputT
  , withInterrupt
  )
import System.Directory (getHomeDirectory)
import System.Environment (lookupEnv)
import System.FilePath ((</>))
import System.IO (BufferMode (LineBuffering), hIsTerminalDevice, hSetBuffering, hSetEncoding, stdout, utf8)

banner :: Text
banner = "puduci, version " <> versionText <> ": the Pudu interactive session  :? for help"


runRepl :: ReplOptions -> IO ()
runRepl options = do
  hSetEncoding stdout utf8
  hSetBuffering stdout LineBuffering
  terminal <- hIsTerminalDevice stdout
  noColor <- lookupEnv "NO_COLOR"
  ciEnv <- lookupEnv "CI"
  noAnim <- lookupEnv "PUDU_NO_ANIM"
  forceColor <- lookupEnv "PUDU_COLOR"
  forceAnim <- lookupEnv "PUDU_ANIMATE"
  let useColor =
        case noColor of
          Just _ -> False
          Nothing -> terminal || forceColor == Just "1"
      animate =
        case (noColor, noAnim, forceAnim) of
          (Just _, _, _) -> False
          (_, Just _, _) -> False
          (_, _, Just "1") -> True
          _ -> terminal && ciEnv == Nothing
  if useColor
    then printReplBanner True animate versionText
    else TextIO.putStrLn banner
  session <- case replInitialLoad options of
    Nothing -> pure emptySession
    Just path -> performLoad options emptySession path
  visible <- newIORef (CompletionSource [])
  refreshNames visible session
  chosen <- newIORef defaultReplSettings
  current <- newIORef session
  undoStack <- newIORef []
  held <- newIORef Nothing
  waiting <- newIORef []
  macros <- newIORef Map.empty
  stops <- newIORef noStops
  repeated <- newIORef Nothing
  settings <- sessionSettings visible held current
  (scripts, notes) <- startupScripts
  mapM_ TextIO.putStrLn notes
  forM_ (reverse scripts) (enqueue waiting)
  let replayStatements _ base [] = pure base
      replayStatements rt base (stmt : rest) = do
        res <- submitEntryInContext rt (writeIORef current) base stmt
        replayStatements rt (resultSession res) rest
      runSession active = do
        writeIORef current active
        refreshNames visible active
        (next, problems) <- withEvaluationContext $ \runtime -> do
          restored <-
            if null (sessionStatements active)
              then pure active
              else
                replayStatements
                  runtime
                  active{sessionStatements = [], sessionRetainedTypes = Nothing}
                  (sessionStatements active)
          writeIORef current restored
          writeIORef held Nothing
          refreshNames visible restored
          let context = ReplContext
                { contextOptions = options
                , contextVisible = visible
                , contextSettings = chosen
                , contextCurrent = current
                , contextUndo = undoStack
                , contextHeld = held
                , contextPending = waiting
                , contextMacros = macros
                , contextRepeat = repeated
                , contextStops = stops
                , contextRuntime = runtime
                }
          runInputT settings (withInterrupt (loop context restored)) `finally` endStopped context
        mapM_ (TextIO.putStrLn . ("cleanup: " <>) . diagnosticMessage) problems
        case next of
          Nothing -> pure ()
          Just replacement -> runSession replacement
  runSession session

{-| History lives beside the reader's other tool history, and completion is
    session-aware. -}
sessionSettings :: IORef CompletionSource -> IORef (Maybe Held) -> IORef Session -> IO (Settings IO)
sessionSettings visible held current = do
  home <- getHomeDirectory
  pure
    (defaultSettings :: Settings IO)
      { historyFile = Just (home </> ".puduci_history")
      , autoAddHistory = True
      , complete = sessionCompletion visible held current
      }

{-| Complete a filename after a command that takes one, and otherwise what
    the session answers for the line before the cursor. -}
sessionCompletion :: IORef CompletionSource -> IORef (Maybe Held) -> IORef Session -> CompletionFunc IO
sessionCompletion visible held current (leftReversed, right)
  | wantsFilename (Text.dropWhileEnd (/= ' ') line) = completeFilename (leftReversed, right)
  | otherwise = do
      source <- readIORef visible
      latest <- readIORef held
      named <- mentionsHeld line
      session <- (if named then maybe id heldSession latest else id) <$> readIORef current
      Suggestions{suggestedWord, suggestedNames} <- suggestionsFor source session line
      pure
        ( drop (Text.length suggestedWord) leftReversed
        , map (toCompletion (Text.isPrefixOf ":" suggestedWord)) suggestedNames
        )
 where
  line = Text.pack (reverse leftReversed)

{-| A completed command is finished, so a space follows it and its argument can
    be typed straight away. A completed name is not: `measure` is usually
    followed by `(`, and an inserted space would have to be deleted. -}
toCompletion :: Bool -> Text -> Completion
toCompletion finished value =
  Completion
    { replacement = Text.unpack value
    , display = Text.unpack value
    , isFinished = finished
    }

loop :: ReplContext -> Session -> InputT IO (Maybe Session)
loop context session =
  handleInterrupt (interrupted context) $ do
    settings <- liftIO (readIORef (contextSettings context))
    place <- liftIO (stoppedPrompt context)
    line <- nextLine (contextPending context) (place <> settingPrompt settings)
    case line of
      Nothing -> leave
      Just raw -> do
        defined <- liftIO (readIORef (contextMacros context))
        case macroFor defined (Text.strip raw) of
          Just (function, argument) -> do
            remember raw
            runMacro context session function argument >>= continueWith context
          Nothing -> readParsed raw (parseEntry raw)
 where
  leave = Nothing <$ say "Leaving puduci."
  remember raw = liftIO (writeIORef (contextRepeat context) (Just raw))

  readParsed raw entry = case entry of
    BlankEntry -> loop context session
    CommandEntry command -> do
      if command == RepeatLast then pure () else remember raw
      outcome <- runCommand context session command
      case outcome of
        Nothing -> leave
        Just next
          | command == Reset -> pure (Just emptySession)
          | replacesContext command && next /= session -> pure (Just next)
          | otherwise -> continueWith context next
    SourceEntry text
      | Text.strip text `elem` ["exit", "quit"] -> leave
      | otherwise -> do
          whole <- readContinuation (continuationLine context) text
          trivia <- liftIO (isTriviaOnly whole)
          if trivia then loop context session else runSource context session whole >>= continueWith context

{-| The function and argument of a line that names a command the reader
    defined. A built-in name is never taken over. -}
macroFor :: Map.Map Text Text -> Text -> Maybe (Text, Text)
macroFor defined line = do
  body <- Text.stripPrefix ":" line
  let (name, argument) = Text.break (`elem` [' ', '\t']) body
  function <- if name `elem` commandNames then Nothing else Map.lookup name defined
  pure (function, Text.strip argument)

{-| Ctrl-C abandons the line being typed, and the rest of a file being read,
    and returns to the prompt with the session untouched. -}
interrupted :: ReplContext -> InputT IO (Maybe Session)
interrupted context = do
  say "interrupted"
  liftIO (abandon (contextPending context))
  current <- liftIO (readIORef (contextCurrent context))
  continueWith context current

replacesContext :: Command -> Bool
replacesContext command = case command of
  Load _ -> True
  Reload -> True
  Edit _ -> True
  Undo -> True
  _ -> False

continueWith :: ReplContext -> Session -> InputT IO (Maybe Session)
continueWith context session = adoptSession context session >> loop context session
