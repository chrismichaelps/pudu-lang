{-| @Pudu.Cli.Progress — terminal rendering of install progress

    At `Normal` verbosity with a terminal stderr, a ticker redraws one status
    line every 80 ms: spinner, phase, counts, items in flight, and elapsed
    time. `stopDisplay` clears it. `Verbose` writes each event to stderr as a
    timestamped line; `Quiet` writes nothing. `painter` enables ANSI colour
    when stdout is a terminal and `NO_COLOR` is unset or empty. -}
module Pudu.Cli.Progress
  ( Verbosity (..)
  , Display
  , startDisplay
  , displayProgress
  , displayStartedAt
  , stopDisplay
  , Tally (..)
  , elapsed
  , milliseconds
  , Paint (..)
  , painter
  , BuildPipeline
  , startBuildPipeline
  , startBuildPipelineJson
  , startPipelineStep
  , finishPipelineStep
  , failPipelineStep
  , runPipelineStep
  , finishBuildPipeline
  , finishBuildPipelineWith
  , finishBuildPipelineFailed
  , writeBuildRefusal
  , formatByteSize
  ) where

import Control.Concurrent (ThreadId, forkIO, killThread, threadDelay)
import Control.Concurrent.MVar (MVar, modifyMVar_, newMVar, readMVar, withMVar)
import Control.Monad (when)
import Data.Char (ord)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Data.Time.Clock (UTCTime, diffUTCTime, getCurrentTime)
import Numeric (showHex)
import Pudu.Package.Identity (renderPackageId)
import Pudu.Package.Progress (Event (..), Progress (..))
import System.Environment (lookupEnv)
import System.IO (Handle, hFlush, hIsTerminalDevice, stderr, stdout)

data Verbosity = Quiet | Normal | Verbose
  deriving stock (Eq, Show)

{-| Event counts accumulated by a `Display`. -}
data Tally = Tally
  { tallyFetched :: !Int
  , tallyCached :: !Int
  , tallyResolved :: !(Maybe Int)
  , tallyCopied :: !Int
  , tallyUpToDate :: !Int
  , tallyActive :: !(Set.Set Text)
  , tallyResolvedAt :: !(Maybe UTCTime)
  }

emptyTally :: Tally
emptyTally = Tally 0 0 Nothing 0 0 Set.empty Nothing

data Display = Display
  { displayProgress :: !Progress
  , displayState :: !(MVar Tally)
  , displayStartedAt :: !UTCTime
  , displayTicker :: !(Maybe ThreadId)
  , displayLive :: !Bool
  }

{-| Create a display. The status line is drawn only at `Normal` verbosity
    with a terminal stderr. -}
startDisplay :: Verbosity -> IO Display
startDisplay verbosity = do
  started <- getCurrentTime
  state <- newMVar emptyTally
  terminal <- hIsTerminalDevice stderr
  let live = terminal && verbosity == Normal
  let tick n = do
        now <- getCurrentTime
        withMVar state (\tally -> drawLive stderr (spinner n) tally now started)
        threadDelay 80000
        tick (n + 1)
  ticker <-
    if live
      then Just <$> forkIO (tick 0)
      else pure Nothing
  let record event = do
        now <- getCurrentTime
        modifyMVar_ state (pure . count now event)
        when (verbosity == Verbose) $
          withMVar state $ \_ ->
            TextIO.hPutStrLn stderr ("[" <> seconds now started <> "] " <> describe event)
  pure (Display (Progress record) state started ticker live)

{-| Stop the ticker, clear the status line, and return the counts. -}
stopDisplay :: Display -> IO Tally
stopDisplay display = do
  mapM_ killThread (displayTicker display)
  when (displayLive display) $ withMVar (displayState display) $ \_ -> do
    TextIO.hPutStr stderr "\r\ESC[K"
    hFlush stderr
  readMVar (displayState display)

count :: UTCTime -> Event -> Tally -> Tally
count now event tally = case event of
  FetchStarted url -> tally{tallyActive = Set.insert (shortUrl url) (tallyActive tally)}
  FetchFinished url -> tally{tallyFetched = tallyFetched tally + 1, tallyActive = Set.delete (shortUrl url) (tallyActive tally)}
  CacheHit _ -> tally{tallyCached = tallyCached tally + 1}
  CheckoutStarted _ _ -> tally
  Resolved n -> tally{tallyResolved = Just n, tallyResolvedAt = Just now, tallyActive = Set.empty}
  CopyStarted package _ -> tally{tallyActive = Set.insert (renderPackageId package) (tallyActive tally)}
  CopyFinished package -> tally{tallyCopied = tallyCopied tally + 1, tallyActive = Set.delete (renderPackageId package) (tallyActive tally)}
  UpToDate _ -> tally{tallyUpToDate = tallyUpToDate tally + 1}

describe :: Event -> Text
describe event = case event of
  FetchStarted url -> "fetching " <> url
  FetchFinished url -> "fetched " <> url
  CacheHit url -> "from cache " <> url
  CheckoutStarted url commit -> "checking out " <> url <> " at " <> Text.take 12 commit
  Resolved n -> "resolved " <> Text.pack (show n) <> " packages"
  CopyStarted package version -> "copying " <> renderPackageId package <> " " <> version
  CopyFinished package -> "installed " <> renderPackageId package
  UpToDate package -> "up to date " <> renderPackageId package

drawLive :: Handle -> Text -> Tally -> UTCTime -> UTCTime -> IO ()
drawLive handle glyph tally now started = do
  let phase = case tallyResolved tally of
        Nothing ->
          "Resolving" <> counts [(tallyFetched tally, "fetched"), (tallyCached tally, "from cache")]
        Just total ->
          "Installing " <> Text.pack (show (tallyCopied tally + tallyUpToDate tally)) <> "/" <> Text.pack (show total)
            <> counts [(tallyCopied tally, "copied"), (tallyUpToDate tally, "up to date")]
      working = case Set.toList (tallyActive tally) of
        [] -> ""
        [one] -> " · " <> one
        one : more -> " · " <> one <> " and " <> Text.pack (show (length more)) <> " more"
      line = glyph <> " " <> phase <> Text.take (72 - Text.length phase) working <> "  " <> seconds now started
  TextIO.hPutStr handle ("\r\ESC[K" <> line)
  hFlush handle
 where
  counts items = case [Text.pack (show n) <> " " <> label | (n, label) <- items, n > 0] of
    [] -> ""
    shown -> " · " <> Text.intercalate ", " shown

{-| A URL without its scheme and `.git` suffix, truncated to its last 40
    characters. -}
shortUrl :: Text -> Text
shortUrl url =
  let bare = snd (Text.breakOnEnd "://" url)
      trimmed = maybe bare id (Text.stripSuffix ".git" (Text.dropWhileEnd (== '/') bare))
   in if Text.length trimmed <= 40 then trimmed else "…" <> Text.takeEnd 39 trimmed

spinner :: Int -> Text
spinner n = Text.singleton ("⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏" !! (n `mod` 10))

elapsed :: UTCTime -> UTCTime -> Double
elapsed now started = realToFrac (diffUTCTime now started)

seconds :: UTCTime -> UTCTime -> Text
seconds now started = milliseconds (elapsed now started)

{-| A duration in seconds rendered as `412ms` below one second and `1.3s` above. -}
milliseconds :: Double -> Text
milliseconds value
  | value < 1 = Text.pack (show (round (value * 1000) :: Int)) <> "ms"
  | otherwise = Text.pack (show (fromIntegral (round (value * 10) :: Int) / 10 :: Double)) <> "s"

{-| Colour functions for the summary: added, removed, changed, dim, and bold. -}
data Paint = Paint
  { paintAdded :: Text -> Text
  , paintRemoved :: Text -> Text
  , paintChanged :: Text -> Text
  , paintDim :: Text -> Text
  , paintStrong :: Text -> Text
  }

painter :: IO Paint
painter = painterFor stdout

painterFor :: Handle -> IO Paint
painterFor handle = do
  terminal <- hIsTerminalDevice handle
  noColor <- lookupEnv "NO_COLOR"
  let on = terminal && maybe True null noColor
      wrap code text = if on then "\ESC[" <> code <> "m" <> text <> "\ESC[0m" else text
  pure (Paint (wrap "32") (wrap "31") (wrap "33") (wrap "2") (wrap "1"))

{-| Live build pipeline renderer on `stderr`. Each stage shows a spinner and
    elapsed timer on a TTY, or flushed streaming lines when redirected. -}
data ActiveStep = ActiveStep
  { activeIndex :: !Int
  , activeLabel :: !Text
  , activeStartedAt :: !UTCTime
  , activeTicker :: !(Maybe ThreadId)
  }

data StageRecord = StageRecord
  { stageName :: !Text
  , stageSeconds :: !Double
  , stageOk :: !Bool
  , stageDetail :: !(Maybe Text)
  }

data BuildPipeline = BuildPipeline
  { pipelineStartedAt :: !UTCTime
  , pipelineTotal :: !Int
  , pipelineNextIndex :: !(MVar Int)
  , pipelineActive :: !(MVar (Maybe ActiveStep))
  , pipelineStages :: !(MVar [StageRecord])
  , pipelineTerminal :: !Bool
  , pipelineJson :: !Bool
  , pipelinePaint :: !Paint
  }

startBuildPipeline :: Text -> Text -> Int -> IO BuildPipeline
startBuildPipeline name target total = startBuildPipelineMode False name target total

startBuildPipelineJson :: Text -> Text -> Int -> IO BuildPipeline
startBuildPipelineJson name target total = startBuildPipelineMode True name target total

startBuildPipelineMode :: Bool -> Text -> Text -> Int -> IO BuildPipeline
startBuildPipelineMode jsonMode name target total = do
  started <- getCurrentTime
  nextIdx <- newMVar 1
  active <- newMVar Nothing
  stages <- newMVar []
  terminal <- hIsTerminalDevice stderr
  paint <- painterFor stderr
  when (not jsonMode) $ do
    TextIO.hPutStrLn stderr
      (paintStrong paint ("▸ Building " <> name) <> " " <> paintDim paint ("(" <> target <> ")"))
    hFlush stderr
  pure (BuildPipeline started total nextIdx active stages (terminal && not jsonMode) jsonMode paint)

startPipelineStep :: BuildPipeline -> Text -> IO ()
startPipelineStep pipeline label = do
  now <- getCurrentTime
  idx <- withMVar (pipelineNextIndex pipeline) pure
  modifyMVar_ (pipelineNextIndex pipeline) (pure . (+ 1))
  let prefix = "[" <> Text.pack (show idx) <> "/" <> Text.pack (show (pipelineTotal pipeline)) <> "] "
  ticker <-
    if pipelineJson pipeline
      then pure Nothing
      else if pipelineTerminal pipeline
        then do
          let tick n = do
                t <- getCurrentTime
                let line = "  " <> paintChanged (pipelinePaint pipeline) (spinner n)
                      <> " " <> paintDim (pipelinePaint pipeline) prefix
                      <> label <> "  " <> paintDim (pipelinePaint pipeline) (seconds t now)
                TextIO.hPutStr stderr ("\r\ESC[K" <> line)
                hFlush stderr
                threadDelay 80000
                tick (n + 1)
          Just <$> forkIO (tick 0)
        else do
          TextIO.hPutStrLn stderr ("  " <> prefix <> label <> " ...")
          hFlush stderr
          pure Nothing
  modifyMVar_ (pipelineActive pipeline) (const (pure (Just (ActiveStep idx label now ticker))))

finishPipelineStep :: BuildPipeline -> Maybe Text -> IO ()
finishPipelineStep pipeline detail = settlePipelineStep pipeline True detail

failPipelineStep :: BuildPipeline -> Maybe Text -> IO ()
failPipelineStep pipeline detail = settlePipelineStep pipeline False detail

settlePipelineStep :: BuildPipeline -> Bool -> Maybe Text -> IO ()
settlePipelineStep pipeline ok detail = do
  now <- getCurrentTime
  prev <- withMVar (pipelineActive pipeline) pure
  modifyMVar_ (pipelineActive pipeline) (const (pure Nothing))
  case prev of
    Nothing -> pure ()
    Just step -> do
      mapM_ killThread (activeTicker step)
      let secs = elapsed now (activeStartedAt step)
      modifyMVar_ (pipelineStages pipeline) (pure . (StageRecord (activeLabel step) secs ok detail :))
      when (not (pipelineJson pipeline)) $ do
        when (pipelineTerminal pipeline) $ do
          TextIO.hPutStr stderr "\r\ESC[K"
        let paint = pipelinePaint pipeline
            glyph = if ok then paintAdded paint "✓" else paintRemoved paint "✗"
            prefix = paintDim paint ("[" <> Text.pack (show (activeIndex step)) <> "/" <> Text.pack (show (pipelineTotal pipeline)) <> "] ")
            extra = maybe "" (\d -> " " <> paintDim paint ("· " <> d)) detail
            dur = paintDim paint (milliseconds secs)
        TextIO.hPutStrLn stderr ("  " <> glyph <> " " <> prefix <> activeLabel step <> extra <> "  " <> dur)
        hFlush stderr

runPipelineStep :: BuildPipeline -> Text -> IO a -> IO a
runPipelineStep pipeline label action = do
  startPipelineStep pipeline label
  result <- action
  finishPipelineStep pipeline Nothing
  pure result

finishBuildPipeline :: BuildPipeline -> Text -> IO ()
finishBuildPipeline pipeline summary = finishBuildPipelineWith pipeline summary []

finishBuildPipelineWith :: BuildPipeline -> Text -> [(Text, Text)] -> IO ()
finishBuildPipelineWith pipeline summary details =
  finishBuildPipelineDocument "ok" pipeline summary details

{-| Close a pipeline that stopped at a failed stage. The document keeps the
    stages that did complete so a CI reader can see where the build stopped;
    the diagnostics themselves stay on standard error. -}
finishBuildPipelineFailed :: BuildPipeline -> Text -> IO ()
finishBuildPipelineFailed pipeline summary =
  finishBuildPipelineDocument "error" pipeline summary []

finishBuildPipelineDocument :: Text -> BuildPipeline -> Text -> [(Text, Text)] -> IO ()
finishBuildPipelineDocument status pipeline summary details = do
  now <- getCurrentTime
  let totalSec = elapsed now (pipelineStartedAt pipeline)
  if pipelineJson pipeline
    then do
      stages <- reverse <$> readMVar (pipelineStages pipeline)
      TextIO.hPutStrLn stdout (buildOutcomeDocument status summary totalSec stages details)
      hFlush stdout
    else do
      let paint = pipelinePaint pipeline
      TextIO.hPutStrLn stderr
        (paintAdded paint "✓" <> " " <> paintStrong paint summary <> " " <> paintDim paint ("(" <> milliseconds totalSec <> ")"))
      mapM_ (\(label, value) ->
        let pad = Text.replicate (max 1 (12 - Text.length label)) " "
         in TextIO.hPutStrLn stderr ("  " <> paintDim paint label <> pad <> value)) details
      hFlush stderr

{-| A build refused before it began still owes the caller one document. The
    `--json` flag was accepted, so the caller is reading standard output for a
    JSON parse, and an empty stream is not an answer: it is a parse error
    standing where an outcome should be. The refusal says what was refused,
    and the stages are empty because no stage began. -}
writeBuildRefusal :: Text -> IO ()
writeBuildRefusal summary = do
  TextIO.hPutStrLn stdout (buildOutcomeDocument "error" summary 0 [] [])
  hFlush stdout

{-| The JSON encoding of a build's outcome. One place, so the pipeline's
    document and a refusal before the pipeline began cannot disagree about the
    shape, the escaping, or the order of the fields. -}
buildOutcomeDocument :: Text -> Text -> Double -> [StageRecord] -> [(Text, Text)] -> Text
buildOutcomeDocument status summary totalSec stages details =
  let esc t = "\"" <> Text.concatMap escapeJson t <> "\""
      escapeJson c = case c of
        '"' -> "\\\""
        '\\' -> "\\\\"
        '\n' -> "\\n"
        '\r' -> "\\r"
        '\t' -> "\\t"
        '\b' -> "\\b"
        '\f' -> "\\f"
        _ | c < ' ' -> "\\u" <> Text.pack (padHex (showHex (ord c) ""))
          | otherwise -> Text.singleton c
      padHex hex = replicate (4 - length hex) '0' <> hex
      round1 v = Text.pack (show (fromIntegral (round (v * 1000) :: Int) / 1000 :: Double))
      stageJson s = "{\"name\":" <> esc (stageName s) <> ",\"ok\":" <> (if stageOk s then "true" else "false")
        <> ",\"seconds\":" <> round1 (stageSeconds s)
        <> maybe "" (\d -> ",\"detail\":" <> esc d) (stageDetail s) <> "}"
      detailJson (k, v) = esc (Text.toLower k) <> ":" <> esc v
      fields = ["\"status\":" <> esc status, "\"summary\":" <> esc summary, "\"elapsedSeconds\":" <> round1 totalSec]
        <> map detailJson details
        <> ["\"stages\":[" <> Text.intercalate "," (map stageJson stages) <> "]"]
   in "{" <> Text.intercalate "," fields <> "}"

formatByteSize :: Integer -> Text
formatByteSize bytes
  | bytes >= 1048576 =
      Text.pack (show (fromIntegral (round (fromIntegral bytes / 104857.6 :: Double) :: Int) / 10 :: Double)) <> " MB"
  | bytes >= 1024 =
      Text.pack (show (fromIntegral (round (fromIntegral bytes / 102.4 :: Double) :: Int) / 10 :: Double)) <> " KB"
  | otherwise =
      Text.pack (show bytes) <> " B"
