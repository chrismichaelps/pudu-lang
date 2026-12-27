{-| @Program.Cli.Module — the pudu command line entry point -}
module Main (main) where

import Control.Monad (forM, filterM, forM_, unless, when)
import Data.Bits (xor)
import Data.Char (isAlpha, isAlphaNum, isAscii, toLower, toUpper)
import Data.Word (Word64)
import Numeric (showHex)
import Control.Exception (IOException, evaluate, try)
import System.IO.Temp (withSystemTempDirectory)
import Data.Either (isRight)
import Data.List (intercalate, isInfixOf, isPrefixOf, isSuffixOf, nub, sort, sortOn)
import Data.Maybe (fromMaybe)
import GHC.Conc (getNumCapabilities, getNumProcessors, setNumCapabilities)
import Pudu.Eval.Collection (allocateSparinglyFromNow)
import Pudu.Eval.Confinement (confine)
import qualified Pudu.Cli.RuntimePack as Pack
import Pudu.Version (identityText, versionText)
import Pudu.Cli.Banner (printHelp)
import Pudu.Cli.Init (createProjectWith, renderInitError)
import Pudu.Cli.Package (packageCommands, runPackageCommand)
import Pudu.Cli.Publish (publishCommands, runPublishCommand)
import Pudu.Cli.Live (followLive, liveAndroidCommands, liveApplicationPath, liveSimulatorBinding, openLiveAddress)
import Pudu.Cli.WorkspaceTests (testDirectories)
import Pudu.Cli.Usage (commandHelp, refusedCommand, unknownOption)
import Pudu.Cli.Watch (Looked (..), ordinaryWatch, watchOptions, watchProgram)
import Pudu.Cli.Lint (LintCommandResult (..), lintCommand)
import Data.Text (Text)
import qualified Data.Map.Strict as Map
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import System.Directory
  ( canonicalizePath
  , copyFile
  , getCurrentDirectory
  , withCurrentDirectory
  , createDirectoryIfMissing
  , getPermissions
  , setOwnerExecutable
  , setPermissions
  , getFileSize
  , getHomeDirectory
  , doesDirectoryExist
  , doesFileExist
  , doesPathExist
  , listDirectory
  , renameFile
  )
import System.FilePath
  ( (</>)
  , makeRelative
  , takeBaseName
  , takeDirectory
  , takeExtension
  , takeFileName
  )
import System.IO.Error (isDoesNotExistError, isFullError, isPermissionError)
import Pudu.Bundle
  ( Bundle (..)
  , attachedBundle
  , bundleOf
  , materialise
  , writeBundled
  , writeBundledOnto
  , sharesSources
  , showsWindow
  )
import Pudu.Compiler (CompileResult (..))
import Pudu.Compiler.Frame (lowerFrames)
import Pudu.Compiler.Entry (entryName, entryRefusals)
import Pudu.Compiler.Library (libraryRoots)
import Pudu.Core.Frame (FrameFault (..))
import Pudu.Cli.Memory (withMemoryFailure)
import Pudu.Compiler.Image (recordBundled, startBundled, startProgram)
import Pudu.Compiler.Cache (ProductCache, collectedEntries, openCollectingCache, openProductCache)
import Pudu.Backend.Emit (EmittedUnit (..), EntryForm (..), emitUnit)
import Pudu.Backend.Target.Desktop (DesktopPlatform (..), DesktopTarget (..), desktopTargetNamed, desktopTargetNames)
import Pudu.Backend.Target (NativeTarget (..), TargetRefusal (..), nativeTargetNamed, nativeTargetNames, targetRefusals)
import Pudu.Cli.Api (apiCheck, apiIndex)
import Pudu.Cli.Doctor (runDoctor)
import Pudu.Cli.Prepare (prepareLibrary)
import Pudu.Cli.Progress
  ( BuildPipeline
  , failPipelineStep
  , finishBuildPipeline
  , finishBuildPipelineWith
  , finishBuildPipelineFailed
  , finishPipelineStep
  , formatByteSize
  , startBuildPipeline
  , startBuildPipelineJson
  , startPipelineStep
  , writeBuildRefusal
  )
import Pudu.Backend.Toolchain.HostSources (liveScreenSource)
import Pudu.Backend.Toolchain.Android (applicationPackage)
import Pudu.Backend.Toolchain.App (AppRequest (..), BuildPhase (..), bundleIdentifier, compileAppWith)
import Pudu.Backend.Toolchain.Assets (assetDirectory)
import Pudu.Backend.Permissions (PermissionProblem (..), requestedKinds, settlePermissions)
import Pudu.Backend.Identity (Identity (..), IdentityProblem (..), defaultIdentity, settleIdentity)
import Pudu.Backend.Toolchain.Library (LibraryProducts (..), LibraryRequest (..), compileLibrary)
import Pudu.Backend.Toolchain.Release (ReleaseConfig (..), defaultReleaseConfig)
import Pudu.Backend.Toolchain
  ( ToolchainFailure (..)
  , ToolchainRequest (..)
  , compileNative
  )
import Pudu.Compiler.Lower (LowerResult (..), lowerLibrary, lowerProgram, programNativeModules)
import Pudu.Compiler.Manifest (Manifest (..), NativePluginConfig (..), collectNativePluginsFor, emptyManifest, emptyNativePluginConfig, findManifestRoot, manifestAppEntries, readManifest)
import qualified Pudu.Diagnostic.Native as Native
import Pudu.Frontend.Syntax (Module, moduleSpan)
import Pudu.Cli.Options (OptionForm (..), readOptions)
import Pudu.Cli.Replace (replaceFile)
import Pudu.Cli.Judge (judgeFiles)
import Pudu.Compiler.Verdict (Verdicts, openVerdicts, recordClean)
import Pudu.Compiler.Program
  ( ProgramResult (..)
  , compileProgram
  , compileProgramCached
  , programDependencies
  , programFolded
  , programIntegerKinds
  , programDocs
  , rootCompileResult
  )
import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Program (evaluateProgramEntryPlaced, evaluateProgramTalliedFolded)
import Pudu.Eval.Render (renderValue)
import Pudu.Eval.Value (Value (..))
import Pudu.Doc (DocIndex, indexEntries, renderEntryLines)
import Pudu.Derive.Expand (expansionText)
import Pudu.Format (FormatResult (..), formatSource)
import Pudu.Lsp.Server (runServer)
import Pudu.Doc.Json (encodeIndex)
import Pudu.Doc.Search (Match (..), searchText)
import Pudu.Doc.Site (renderSite)
import Pudu.Diagnostic (Diagnostic, diagnosticCode, diagnosticCodeText, diagnosticMessage, diagnosticSpan, hasErrors)
import Pudu.Diagnostic.Calls (renderCalls, renderPlace)
import Pudu.Diagnostic.Render
  ( RenderStyle (..)
  , defaultRenderConfig
  , renderDiagnosticsWithSources
  , renderSummary
  )
import Pudu.Repl (ReplOptions (..), runRepl)
import Pudu.Source (Source, SourceName (..), Span, newSource, sourceDigest, sourceName, spanSource)
import GHC.IO.Encoding (setLocaleEncoding)
import System.Environment (getArgs, getEnvironment, lookupEnv, withArgs)
import System.Process
  ( CreateProcess (env)
  , createProcess
  , proc
  , waitForProcess
  )
import System.Exit (ExitCode (ExitFailure, ExitSuccess), exitFailure, exitSuccess, exitWith)
import System.Info (os)
import System.IO
  ( hIsTerminalDevice
  , hPutStrLn
  , hSetEncoding
  , stderr
  , stdout
  , utf8
  )

main :: IO ()
main = withMemoryFailure $ do
  readAndWriteUtf8
  useEveryCore
  carried <- attachedBundle
  case carried of
    Just bundle -> runBundled bundle
    Nothing -> runCommand

{-| Read and write text as UTF-8, whatever the machine says its language is.

    A source file is UTF-8 by definition, so what a program means cannot depend
    on the environment of the machine compiling it. Without this it does: text
    is decoded with the locale's encoding, and a machine with no locale set
    decodes as ASCII — so a file carrying an em dash cannot be read at all, and
    the failure arrives as "cannot read module", naming a file that is present
    and readable.

    That is not a hypothetical environment. A container built from a minimal
    image has no locale, and neither does a program started with its
    environment cleared, which is how a service is often run.

    The handles are set as well as the default, because the two standard ones
    are open before this runs and keep the encoding they were opened with —
    leaving a diagnostic that contains an em dash unable to be printed on the
    same machine that could not read it. -}
readAndWriteUtf8 :: IO ()
readAndWriteUtf8 = do
  setLocaleEncoding utf8
  hSetEncoding stdout utf8
  hSetEncoding stderr utf8

{-| Give the runtime the cores the machine has.

    A threaded build still runs Haskell on one capability unless it is told
    otherwise, and nothing about a server says so: `Std.Http.Server` starts
    sixteen workers, and all sixteen shared one core. Measured over
    `bench/request.mjs`, saying this raised a fixed reply from 473 to 1417
    requests a second and a rendered page from 325 to 970.

    Set here rather than linked in, both because a reader can see it and
    because it can be conditional: a capability count other than one was asked
    for on the command line, and an explicit choice is not overridden.
    Runtime workers and collection workers have separate budgets. Executable
    metadata bounds collection workers to avoid synchronizing every core for
    allocation-heavy serial work. -}
useEveryCore :: IO ()
useEveryCore = do
  chosen <- getNumCapabilities
  when (chosen <= 1) (setNumCapabilities =<< getNumProcessors)

{-| Run the program attached to this executable.

    Nothing about the command line is consulted: a bundled executable is the
    program, so its arguments belong to the program rather than to the
    compiler, and a bundle that read `run` or `--help` out of them would take
    them away from it. -}
runBundled :: Bundle -> IO ()
runBundled bundle = withSystemTempDirectory "pudu-bundle" $ \root -> do
  when (showsWindow bundle) allocateSparinglyFromNow
  style <- detectStyle
  entry <- materialise root bundle
  cache <- bundledCache bundle
  program <- startBundled cache entry
  runCompiledProgram style program

{-| The products a bundle carries, when the compiler that made them is this
    one; otherwise a cache in memory with none, so the program compiles from
    its modules. Either way the host's cache directory is neither read nor
    pruned: a bundle is its own identity, and its products travel with it. -}
bundledCache :: Bundle -> IO ProductCache
bundledCache bundle =
  openCollectingCache $
    if bundleCompiler bundle == identityText
      then Map.fromList [(Text.unpack name, bytes) | (name, bytes) <- bundleProducts bundle]
      else Map.empty

{-| `pudu desktop` is a Pudu program in the standard library; the compiler
    only finds it and hands it the arguments that follow. -}
runDesktop :: RenderStyle -> [String] -> IO ()
runDesktop style rest = do
  roots <- libraryRoots
  found <- filterM doesFileExist [root </> "Std" </> "Desktop" </> "Cli.pudu" | root <- roots]
  case found of
    tool : _ -> withArgs rest (runProgram style tool)
    [] -> do
      hPutStrLn stderr "pudu desktop: the standard library's desktop tool was not found"
      exitFailure

runCommand :: IO ()
runCommand = do
  arguments <- getArgs
  style <- detectStyle
  case arguments of
    [] -> startRepl style Nothing
    (command : asked : _)
      | asked `elem` helpOptions, Just help <- commandHelp (Text.pack command) -> TextIO.putStrLn help
    [path] | takeExtension path == ".pudu" -> openInRepl style path
    ["repl"] -> startRepl style Nothing
    ("repl" : path : _) -> openInRepl style path
    ("check" : rest) -> withOptions (readOptions "pudu check" noOptions rest) (needsPaths "check" (checkPaths style) . snd)
    ("doctor" : rest) -> runDoctor rest
    ("prepare" : programs) -> refuseOptions "prepare" programs >> prepareLibrary programs
    ["expand", path] -> takesPaths "expand" [path] (mapM_ (expandProgram style))
    ("lint" : rest) -> runLint style rest
    ("run" : "--watch" : rest) -> case watchOptions [] rest of
      Right (also, path, carried) -> watchProgram (ordinaryWatch (checkWatched style) also path carried)
      Left problem -> hPutStrLn stderr ("pudu run: " <> problem) >> exitFailure
    ("run" : path : "--watch" : carried) -> watchProgram (ordinaryWatch (checkWatched style) [] path carried)
    {-| What follows the program's path belongs to the program.

        A bundle is the program, so its arguments are its own and nothing
        removes any. Running the same source through the compiler put the
        compiler's own words in front of them — `run`, and the path — so
        `Env.at(0)` meant the subcommand here and the first real argument
        there. A program written and tried this way stopped working when it
        was built, and the reason was nowhere near the change. -}
    ("run" : "--confined" : path : carried) -> confine >> withArgs carried (runProgram style path)
    ("run" : flag : path : carried) | flag `elem` ["--native", "--fast"] ->
      runProgramNative style path carried
    ("run" : path : carried) -> withArgs carried (runProgram style path)
    ("explain" : path : carried) -> withArgs carried (explainProgram style path)
    [command] | command `elem` ["run", "explain", "expand", "api"] -> missingArgument command
    ("build" : asked) -> case buildArguments asked of
      Left problem -> do
        hPutStrLn stderr ("pudu build: " <> problem)
        exitFailure
      Right request -> runBuild style request
    ("ios" : rest) -> runIosCommand style rest
    ("android" : rest) -> runAndroidCommand style rest
    ("plugin" : rest) -> runPluginCommand rest
    ("test" : "--since" : revision : paths) | null paths -> testPaths style (Just (Text.pack revision)) []
    ("test" : paths) -> refuseOptions "test" paths >> testPaths style Nothing paths
    ("desktop" : rest) -> runDesktop style rest
    {-| `search` names two commands. Source paths after the query select the
        declaration search; words alone search published packages. The empty
        form is a usage error here, before any command branch can reach the
        network, and [[Pudu CLI Publish]] refuses it again for callers that do
        not come through this dispatcher. -}
    ("search" : []) -> do
      hPutStrLn stderr "pudu search: no query given"
      exitFailure
    ("search" : query : paths@(_ : _)) -> do
      local <- and <$> traverse doesPathExist paths
      if local
        then searchPaths (Text.pack query) paths
        else runPublishCommand "search" (query : paths)
    ("search" : query : []) -> runPublishCommand "search" [query]
    (command : rest) | command `elem` packageCommands -> runPackageCommand command rest
    (command : rest) | command `elem` publishCommands -> runPublishCommand command rest
    ("init" : initArgs) -> case initArguments initArgs of
      Left message -> hPutStrLn stderr message >> exitFailure
      Right (target, identity, mode) -> case mode of
        InitApp -> initProject target identity False
        InitLib -> initProject target identity True
        InitMobile -> runMobileInit "mobile" (maybe [] (\t -> [t]) target <> maybe [] (\n -> ["--name", Text.unpack n]) identity)
        InitPlugin -> case target of
          Just name -> runPluginCommand ["init", name]
          Nothing -> hPutStrLn stderr "pudu init --plugin: provide a plugin name (e.g. pudu init --plugin my-plugin)" >> exitFailure
    ("lsp" : _) -> runServer
    ("fmt" : rest) -> withOptions (formatOptions rest) (\(mode, paths) -> needsPaths "fmt" (formatPaths mode) paths)
    ("api" : "--json" : paths) -> apiPaths paths
    ("api" : "check" : "--baseline" : baseline : paths) -> apiCheckPaths baseline paths
    ("doc" : "--json" : paths) -> takesPaths "doc" paths (documentPaths JsonOutput)
    ("doc" : "--html" : paths) -> takesPaths "doc" paths (documentPaths HtmlOutput)
    ("doc" : paths) -> takesPaths "doc" paths (documentPaths TextOutput)
    (flag : _) | flag `elem` ["-v", "-V", "-version", "--version", "version"] ->
      TextIO.putStrLn versionLine
    (flag : _) | flag `elem` ("help" : "-help" : helpOptions) ->
      usage
    (unknown : _) -> TextIO.hPutStrLn stderr (refusedCommand (Text.pack unknown)) >> exitFailure

helpOptions :: [String]
helpOptions = ["-h", "--help"]

{-| Run a command that takes one path or more and no further options. -}
takesPaths :: String -> [FilePath] -> ([FilePath] -> IO ()) -> IO ()
takesPaths command paths act
  | null paths = missingArgument command
  | otherwise = refuseOptions command paths >> act paths

{-| Run a command whose options have been read on the paths left over. -}
needsPaths :: String -> ([FilePath] -> IO ()) -> [FilePath] -> IO ()
needsPaths command act paths
  | null paths = missingArgument command
  | otherwise = act paths

refuseOptions :: String -> [FilePath] -> IO ()
refuseOptions command paths =
  forM_ (unknownOption (Text.pack command) (map Text.pack paths)) $ \report ->
    TextIO.hPutStrLn stderr report >> exitFailure

{-| Say that a command was given nothing to work on, and show its forms. -}
missingArgument :: String -> IO ()
missingArgument command = do
  hPutStrLn stderr ("pudu " <> command <> ": no file given")
  forM_ (commandHelp (Text.pack command)) (TextIO.hPutStrLn stderr)
  exitFailure

{-| Streamlined iOS developer workflow:
      pudu ios build [entry.pudu] [-o Out.app] [--release] [--emit-c out.c]
      pudu ios run   [entry.pudu] [-o Out.app] [--udid <sim>] [--emit-c out.c] -}
runIosCommand :: RenderStyle -> [String] -> IO ()
runIosCommand style args = case args of
  ("init" : rest) -> runMobileInit "ios" rest
  ("doctor" : _) -> runDoctor ["--native"]
  ("build" : rest) -> runIosAction style False rest
  ("run" : rest) -> runIosAction style True rest
  ("--help" : _) -> iosUsage
  ("help" : _) -> iosUsage
  [] -> iosUsage
  (other : _) -> do
    hPutStrLn stderr ("pudu ios: unknown subcommand '" <> other <> "' (use 'init', 'build', 'run', or 'doctor')")
    iosUsage
    exitFailure

iosUsage :: IO ()
iosUsage =
  mapM_ TextIO.putStrLn
    [ "usage:"
    , "  pudu ios init [dir] [--name AppName] [--id com.example.app]"
    , "      Scaffold a ready-to-build iOS project (pudu.toml + starter App.pudu)"
    , "  pudu ios build [file.pudu] [-o Out.app] [--release] [--emit-c out.c]"
    , "      Build a native iOS application (simulator by default; --release for ios-arm64 device)"
    , "  pudu ios run [file.pudu] [-o Out.app] [--udid <device>] [--emit-c out.c] [--live]"
    , "      Build, install, and launch the iOS application on a booted iOS Simulator"
    , "  pudu ios doctor"
    , "      Check Xcode, iOS Simulator SDK, and native toolchain readiness"
    ]

runMobileInit :: String -> [String] -> IO ()
runMobileInit platformHint args = case parseInit Nothing Nothing Nothing args of
  Left problem -> hPutStrLn stderr ("pudu " <> platformHint <> " init: " <> problem) >> exitFailure
  Right (mDir, mName, mId) -> do
    let dir = fromMaybe "." mDir
        rawName = fromMaybe (if dir == "." then "MyApp" else takeFileName dir) mName
        appName = concatMap capitalizeWord (words (map (\c -> if c == '-' || c == '_' then ' ' else c) rawName))
        displayName = if null appName then "MyApp" else appName
        idSeg = map toLower (filter (\c -> isAscii c && isAlphaNum c) rawName)
        safeIdSeg = if null idSeg then "myapp" else idSeg
        appId = fromMaybe ("org.pudu." <> safeIdSeg) mId
        tomlPath = dir </> "pudu.toml"
        srcDir = dir </> "src"
        entryPath = srcDir </> "Main.pudu"
        gitignorePath = dir </> ".gitignore"
        readmePath = dir </> "README.md"
    createDirectoryIfMissing True srcDir
    tomlExists <- doesFileExist tomlPath
    entryExists <- doesFileExist entryPath
    gitignoreExists <- doesFileExist gitignorePath
    readmeExists <- doesFileExist readmePath
    unless tomlExists $
      TextIO.writeFile tomlPath $ Text.unlines
        [ "[package]"
        , "name = \"" <> Text.pack (map (\c -> if c == ' ' || c == '_' then '-' else toLower c) rawName) <> "\""
        , "version = \"1.0.0\""
        , "source = \"src\""
        , ""
        , "[unstable]"
        , "features = [\"mobile\"]"
        , ""
        , "[app]"
        , "name = \"" <> Text.pack displayName <> "\""
        , "identifier = \"" <> Text.pack appId <> "\""
        , "version = \"1.0.0\""
        , "build = 1"
        , "# icon = \"assets/icon.png\""
        , ""
        , "[app.permissions]"
        , "# camera = \"Used to capture photos\""
        , "# location = \"Used to show nearby places\""
        ]
    unless entryExists $
      TextIO.writeFile entryPath $ Text.unlines
        [ "module Main"
        , ""
        , "import Std.Mobile.Host as Host"
        , "import Std.Mobile.Style as Style"
        , "import Std.Mobile.Theme as Theme"
        , "import Std.Mobile.View as View"
        , ""
        , "fn main() -> Int {"
        , "  let theme = Style.brandedTheme(Theme.rgb(88u8, 86u8, 214u8), Theme.rgb(125u8, 122u8, 255u8), Theme.System)"
        , "  Host.apply(Theme.stream(&theme))"
        , "  let root = View.Scroll(View.Column(["
        , "    Style.largeTitle(\"" <> Text.pack displayName <> "\"),"
        , "    Style.card(View.Column(["
        , "      Style.iconLabel(\"sparkles\", \"Built with Pudu Native\", Theme.Accent),"
        , "      Style.body(\"Edit src/Main.pudu and run: pudu ios run or pudu android run\")"
        , "    ]))"
        , "  ]))"
        , "  let (mounted, stream) = View.mount(&root)"
        , "  Host.apply(stream)"
        , "  var running = true"
        , "  while running {"
        , "    match Host.wait() {"
        , "      case View.Stopped => { running = false }"
        , "      case _ => {}"
        , "    }"
        , "  }"
        , "  let _ = mounted"
        , "  0"
        , "}"
        ]
    unless gitignoreExists $
      TextIO.writeFile gitignorePath $ Text.unlines
        [ ".pudu/"
        , "deps/"
        , "*.o"
        , "*.app/"
        , "*.apk"
        , "*.ipa"
        , "*.aab"
        , ""
        , ".DS_Store"
        ]
    unless readmeExists $
      TextIO.writeFile readmePath $ Text.unlines
        [ "# " <> Text.pack displayName
        , ""
        , "Cross-platform native iOS & Android app built with Pudu."
        , ""
        , "```bash"
        , "pudu check src/Main.pudu"
        , "pudu ios run src/Main.pudu"
        , "pudu android run src/Main.pudu"
        , "```"
        ]
    let nextCmd = case platformHint of
          "android" -> "pudu android run " <> Text.pack entryPath
          _ -> "pudu ios run " <> Text.pack entryPath
    TextIO.putStrLn ("Initialized mobile project in " <> Text.pack dir)
    TextIO.putStrLn ("  Manifest    " <> Text.pack tomlPath)
    TextIO.putStrLn ("  Entry       " <> Text.pack entryPath)
    TextIO.putStrLn ("  Bundle ID   " <> Text.pack appId)
    TextIO.putStrLn ("  Next        " <> nextCmd)
 where
  capitalizeWord [] = []
  capitalizeWord (c : cs) = toUpper c : cs
  parseInit dir name bid rest = case rest of
    [] -> Right (dir, name, bid)
    ("--name" : v : more) -> parseInit dir (Just v) bid more
    ("--id" : v : more) -> parseInit dir name (Just v) more
    (v : more)
      | "-" `isPrefixOf` v -> Left ("unknown option '" <> v <> "'")
      | dir == Nothing -> parseInit (Just v) name bid more
      | otherwise -> Left ("unexpected argument '" <> v <> "'")

runIosAction :: RenderStyle -> Bool -> [String] -> IO ()
runIosAction style launch rest = case liveOption launch rest >>= \(live, given) -> (live,) <$> parseIosArgs Nothing Nothing Nothing Nothing False False given of
  Left problem -> do
    hPutStrLn stderr ("pudu ios: " <> problem)
    -- The flags are read before the build begins, so a refused command line
    -- still owes the caller a document when it asked for one.
    when ("--json" `elem` rest) $ writeBuildRefusal (Text.pack problem)
    exitFailure
  Right (True, (_, _, _, _, True, _)) -> do
    hPutStrLn stderr "pudu ios: --live runs on a simulator; a device application needs a signing identity"
    exitFailure
  Right (live, (mFile, mOut, mEmitC, mUdid, isRelease, jsonOut)) -> do
    entryPath <- case mFile of
      Just p -> pure p
      Nothing -> discoverIosEntry
    let chosenTarget = if isRelease && not launch then "ios-arm64" else "ios-simulator-arm64"
        appNameText = Text.pack (defaultTargetName entryPath)
    outPath <- packagePath live (defaultTargetName entryPath <> ".app") mOut
    address <- if live then Just <$> openLiveAddress else pure Nothing
    let req = BuildRequest
          { buildPath = entryPath
          , buildOutput = Just outPath
          , buildRuntime = Nothing
          , buildTarget = Just chosenTarget
          , buildNative = True
          , buildApp = True
          , buildEmitC = mEmitC
          , buildJson = jsonOut
          , buildLive = live
          }
    runBuild style req
    when launch $ do
      mRoot <- findManifestRoot (takeDirectory entryPath)
      manifest <- maybe (pure emptyManifest) readManifest mRoot
      let fallback = defaultIdentity appNameText (bundleIdentifier appNameText)
          identified = settleIdentity fallback (manifestAppLines manifest)
          bundleId = Text.unpack (identityIdentifier (either (const fallback) id identified))
          simTarget = fromMaybe "booted" mUdid
      TextIO.hPutStrLn stderr ("▸ Installing " <> Text.pack outPath <> " on iOS Simulator (" <> Text.pack simTarget <> ")...")
      installCode <- runToolSync "xcrun" ["simctl", "install", simTarget, outPath]
      when (installCode /= ExitSuccess) $ do
        hPutStrLn stderr "pudu ios run: failed to install app (is an iOS Simulator booted? Try: open -a Simulator)"
        exitFailure
      TextIO.hPutStrLn stderr ("▸ Launching " <> Text.pack bundleId <> "...")
      inherited <- getEnvironment
      (_, _, _, launching) <- createProcess (proc "xcrun" (["simctl", "launch"] <> ["--terminate-running-process" | live] <> [simTarget, bundleId]))
        {env = (\chosen -> liveSimulatorBinding chosen : inherited) <$> address}
      launchCode <- waitForProcess launching
      when (launchCode /= ExitSuccess) $ do
        hPutStrLn stderr ("pudu ios run: failed to launch " <> bundleId)
        exitFailure
      mapM_ (\screen -> followLive (checkWatched style) screen entryPath) address
 where
  parseIosArgs file out emitC udid rel js arguments = case arguments of
    [] -> Right (file, out, emitC, udid, rel, js)
    ("-o" : value : more) -> parseIosArgs file (Just value) emitC udid rel js more
    ("--emit-c" : value : more) -> parseIosArgs file out (Just value) udid rel js more
    ("--udid" : value : more) -> parseIosArgs file out emitC (Just value) rel js more
    ("--release" : more) -> parseIosArgs file out emitC udid True js more
    ("--device" : more) -> parseIosArgs file out emitC udid True js more
    ("--simulator" : more) -> parseIosArgs file out emitC udid False js more
    ("--json" : more) -> parseIosArgs file out emitC udid rel True more
    (value : more)
      | "-" `isPrefixOf` value -> Left ("unknown option '" <> value <> "'")
      | file == Nothing -> parseIosArgs (Just value) out emitC udid rel js more
      | otherwise -> Left ("more than one file given: '" <> value <> "'")
  runToolSync cmd cmdArgs = do
    (_, _, _, ph) <- createProcess (proc cmd cmdArgs)
    waitForProcess ph
  discoverIosEntry = do
    hasSrcMain <- doesFileExist ("src" </> "Main.pudu")
    if hasSrcMain
      then pure ("src" </> "Main.pudu")
      else do
        entries <- listDirectory "."
        let puduFiles = sort (filter (".pudu" `isSuffixOf`) entries)
        case puduFiles of
          [single] -> pure single
          _ | "Main.pudu" `elem` puduFiles -> pure "Main.pudu"
          _ | "App.pudu" `elem` puduFiles -> pure "App.pudu"
          _ -> do
            hPutStrLn stderr "pudu ios: pass the entry .pudu file (e.g. pudu ios build src/Main.pudu)"
            exitFailure

{-| Streamlined Android developer workflow:
      pudu android init   [dir] [--name AppName] [--id com.example.app]
      pudu android build  [entry.pudu] [-o Out.apk] [--x86_64] [--emit-c out.c] [--json]
      pudu android run    [entry.pudu] [-o Out.apk] [--x86_64] [--serial <id>]
      pudu android doctor -}
runAndroidCommand :: RenderStyle -> [String] -> IO ()
runAndroidCommand style args = case args of
  ("init" : rest) -> runMobileInit "android" rest
  ("doctor" : _) -> runAndroidDoctor
  ("build" : rest) -> runAndroidAction style False rest
  ("run" : rest) -> runAndroidAction style True rest
  ("--help" : _) -> androidUsage
  ("help" : _) -> androidUsage
  [] -> androidUsage
  (other : _) -> do
    hPutStrLn stderr ("pudu android: unknown subcommand '" <> other <> "' (use 'init', 'build', 'run', or 'doctor')")
    androidUsage
    exitFailure

androidUsage :: IO ()
androidUsage =
  mapM_ TextIO.putStrLn
    [ "usage:"
    , "  pudu android init [dir] [--name AppName] [--id com.example.app]"
    , "      Scaffold a ready-to-build mobile project (pudu.toml + starter .pudu)"
    , "  pudu android build [file.pudu] [-o Out.apk] [--x86_64] [--emit-c out.c] [--json]"
    , "      Build a signed native Android APK (arm64-v8a by default; --x86_64 for x86_64)"
    , "  pudu android run [file.pudu] [-o Out.apk] [--x86_64] [--serial <id>] [--live]"
    , "      Build, install, and launch the Android APK on a connected device or emulator"
    , "  pudu android doctor"
    , "      Check ANDROID_HOME, NDK, adb, and connected Android devices/emulators"
    ]

runAndroidDoctor :: IO ()
runAndroidDoctor = do
  sdk <- lookupEnv "ANDROID_HOME"
  ndk <- lookupEnv "ANDROID_NDK_HOME"
  TextIO.putStrLn "pudu android doctor:"
  TextIO.putStrLn ("  ANDROID_HOME      " <> maybe "(not set)" Text.pack sdk)
  TextIO.putStrLn ("  ANDROID_NDK_HOME  " <> maybe "(auto-detected under SDK)" Text.pack ndk)
  (_, _, _, ph) <- createProcess (proc "adb" ["devices", "-l"])
  _ <- waitForProcess ph
  pure ()

runAndroidAction :: RenderStyle -> Bool -> [String] -> IO ()
runAndroidAction style launch rest = case liveOption launch rest >>= \(live, given) -> (live,) <$> parseAndroidArgs Nothing Nothing Nothing Nothing False False given of
  Left problem -> do
    hPutStrLn stderr ("pudu android: " <> problem)
    -- The flags are read before the build begins, so a refused command line
    -- still owes the caller a document when it asked for one.
    when ("--json" `elem` rest) $ writeBuildRefusal (Text.pack problem)
    exitFailure
  Right (live, (mFile, mOut, mEmitC, mSerial, isX86, jsonOut)) -> do
    entryPath <- case mFile of
      Just p -> pure p
      Nothing -> discoverMobileEntry
    let chosenTarget = if isX86 then "android-x86_64" else "android-arm64"
        appNameText = Text.pack (defaultTargetName entryPath)
    outPath <- packagePath live (defaultTargetName entryPath <> ".apk") mOut
    address <- if live then Just <$> openLiveAddress else pure Nothing
    let req = BuildRequest
          { buildPath = entryPath
          , buildOutput = Just outPath
          , buildRuntime = Nothing
          , buildTarget = Just chosenTarget
          , buildNative = True
          , buildApp = True
          , buildEmitC = mEmitC
          , buildJson = jsonOut
          , buildLive = live
          }
    runBuild style req
    when launch $ do
      mRoot <- findManifestRoot (takeDirectory entryPath)
      manifest <- maybe (pure emptyManifest) readManifest mRoot
      let fallback = defaultIdentity appNameText (bundleIdentifier appNameText)
          identified = settleIdentity fallback (manifestAppLines manifest)
          bundleId = Text.unpack (applicationPackage appNameText (either (const fallback) id identified))
          adbPrefix = maybe [] (\s -> ["-s", s]) mSerial
      TextIO.hPutStrLn stderr ("▸ Installing " <> Text.pack outPath <> " on Android device...")
      installCode <- runToolSync "adb" (adbPrefix <> ["install", "-r", outPath])
      finalInstall <- if installCode == ExitSuccess
        then pure ExitSuccess
        else do
          _ <- runToolSync "adb" (adbPrefix <> ["uninstall", bundleId])
          runToolSync "adb" (adbPrefix <> ["install", outPath])
      when (finalInstall /= ExitSuccess) $ do
        hPutStrLn stderr "pudu android run: failed to install APK (is an emulator/device connected? Run: adb devices)"
        exitFailure
      TextIO.hPutStrLn stderr ("▸ Launching " <> Text.pack bundleId <> "/org.pudu.PuduActivity...")
      forM_ (maybe [] liveAndroidCommands address) $ \led -> do
        done <- runToolSync "adb" (adbPrefix <> led)
        when (done /= ExitSuccess) $ do
          hPutStrLn stderr "pudu android run: the device could not be led to this machine's port"
          exitFailure
      launchCode <- runToolSync "adb" (adbPrefix <> ["shell", "am", "start"] <> ["-S" | live] <> ["-n", bundleId <> "/org.pudu.PuduActivity"])
      when (launchCode /= ExitSuccess) $ do
        hPutStrLn stderr ("pudu android run: failed to launch " <> bundleId)
        exitFailure
      mapM_ (\screen -> followLive (checkWatched style) screen entryPath) address
 where
  parseAndroidArgs file out emitC serial x86 js arguments = case arguments of
    [] -> Right (file, out, emitC, serial, x86, js)
    ("-o" : value : more) -> parseAndroidArgs file (Just value) emitC serial x86 js more
    ("--emit-c" : value : more) -> parseAndroidArgs file out (Just value) serial x86 js more
    ("--serial" : value : more) -> parseAndroidArgs file out emitC (Just value) x86 js more
    ("--x86_64" : more) -> parseAndroidArgs file out emitC serial True js more
    ("--json" : more) -> parseAndroidArgs file out emitC serial x86 True more
    (value : more)
      | "-" `isPrefixOf` value -> Left ("unknown option '" <> value <> "'")
      | file == Nothing -> parseAndroidArgs (Just value) out emitC serial x86 js more
      | otherwise -> Left ("more than one file given: '" <> value <> "'")
  runToolSync cmd cmdArgs = do
    (_, _, _, ph) <- createProcess (proc cmd cmdArgs)
    waitForProcess ph
  discoverMobileEntry = do
    hasSrcMain <- doesFileExist ("src" </> "Main.pudu")
    if hasSrcMain
      then pure ("src" </> "Main.pudu")
      else do
        entries <- listDirectory "."
        let puduFiles = sort (filter (".pudu" `isSuffixOf`) entries)
        case puduFiles of
          [single] -> pure single
          _ | "Main.pudu" `elem` puduFiles -> pure "Main.pudu"
          _ | "App.pudu" `elem` puduFiles -> pure "App.pudu"
          _ -> do
            hPutStrLn stderr "pudu android: pass the entry .pudu file (e.g. pudu android run src/Main.pudu)"
            exitFailure

{-| `--live` read apart from a platform's own options. -}
liveOption :: Bool -> [String] -> Either String (Bool, [String])
liveOption launch given
  | "--live" `notElem` given = Right (False, given)
  | not launch = Left "--live runs the program; give it to `run`"
  | os == "mingw32" = Left "--live is not available on Windows"
  | otherwise = Right (True, filter (/= "--live") given)

{-| Where a package is written: the chosen path, or beside the sources; a live
    run's drawing application stays in the cache. -}
packagePath :: Bool -> FilePath -> Maybe FilePath -> IO FilePath
packagePath live file chosen = case chosen of
  Just path -> pure path
  Nothing -> if live then liveApplicationPath file else pure file

runLint :: RenderStyle -> [String] -> IO ()
runLint style arguments = do
  result <- lintCommand style arguments
  unless (Text.null (lintCommandStdout result)) (TextIO.putStr (lintCommandStdout result))
  unless (Text.null (lintCommandStderr result))
    (TextIO.hPutStr stderr (lintCommandStderr result))
  if lintCommandSuccess result then exitSuccess else exitFailure

{-| A file named alone, or after `repl`, opens in the session. One that is not there is refused,
    so a mistyped name fails instead of opening an empty session. -}
openInRepl :: RenderStyle -> FilePath -> IO ()
openInRepl style path = do
  exists <- doesFileExist path
  if exists
    then startRepl style (Just path)
    else hPutStrLn stderr ("pudu: cannot find " <> path) >> exitFailure

startRepl :: RenderStyle -> Maybe FilePath -> IO ()
startRepl style initial =
  runRepl ReplOptions{replStyle = style, replInitialLoad = initial}

{-| Check every named file, report all diagnostics, and fail only after the last
    one so a broken first file cannot hide the rest. -}
{-| Compile a program, reusing what earlier runs stored for the modules that
    have not changed. Every command that only reports and runs goes through
    this; tooling that reads tokens and types compiles from scratch. -}
compileReusing :: FilePath -> IO ProgramResult
compileReusing path = do
  cache <- openProductCache
  compileProgramCached cache path

{-| What a watcher asks before it starts a program again: what the program is
    made of, and the errors that keep it from running. -}
checkWatched :: RenderStyle -> FilePath -> IO Looked
checkWatched style path = do
  program <- compileReusing path
  let diagnostics = programDiagnostics program
      shown chosen = renderProgramDiagnostics chosen program diagnostics
  pure Looked
    { lookedReads = Map.fromList [(unSourceName (sourceName source), sourceDigest source) | source <- programSources program]
    , lookedProblem = if hasErrors diagnostics then Just (shown style, shown PlainStyle) else Nothing
    }

checkPaths :: RenderStyle -> [FilePath] -> IO ()
checkPaths style paths = do
  verdicts <- openVerdicts
  results <- judgeFiles verdicts checkPurpose paths (checkOne style verdicts) reportChecked
  if or results then exitFailure else exitSuccess

{-| Print the implementations the file's derive requests generate, or its
    diagnostics when it does not compile. -}
expandProgram :: RenderStyle -> FilePath -> IO ()
expandProgram style path = do
  program <- compileReusing path
  let diagnostics = programDiagnostics program
  if hasErrors diagnostics
    then do
      TextIO.putStrLn (renderProgramDiagnostics style program diagnostics)
      exitFailure
    else expansionText program >>= TextIO.putStr

{-| What one file's check printed and whether it failed. -}
data Checked = Checked !Text.Text !Bool

checkOne :: RenderStyle -> Verdicts -> FilePath -> IO Checked
checkOne style verdicts path = do
  program <- compileReusing path
  recordClean verdicts checkPurpose path program
  let diagnostics = programDiagnostics program
      shown = if null diagnostics then "" else renderProgramDiagnostics style program diagnostics <> "\n"
  pure (Checked (shown <> summaryLine path (renderSummary diagnostics)) (hasErrors diagnostics))

reportChecked :: FilePath -> Maybe Checked -> IO Bool
reportChecked path checked = case checked of
  Nothing -> False <$ TextIO.putStr (summaryLine path (renderSummary []))
  Just (Checked shown failed) -> failed <$ TextIO.putStr shown

summaryLine :: FilePath -> Text.Text -> Text.Text
summaryLine path summary = Text.pack path <> ": " <> summary <> "\n"

checkPurpose :: Text.Text
checkPurpose = "check"

{-| Compile a program and run its entry point.

    The entry point is `main` in the root module. Its dependencies are linked
    first, in dependency order, so a call into an imported module — including
    the standard library — finds the function it named.

    A program with errors is not run. Evaluating a module whose meaning was
    never established produces a second, less useful account of the same
    defect. -}
{-| Run a program and say what running it cost.

    A Pudu program has no machine code to read, so the honest account of what it
    does is what the evaluator did: the names it looked up, the closures it
    called, the expressions of each kind it walked. Those are the costs this
    implementation actually has, and the ones a reader optimising it can act on.

    A count is a fact about the program, not a time, so it does not move when
    the machine is busy and two runs of the same program agree. -}
explainProgram :: RenderStyle -> FilePath -> IO ()
explainProgram style path = do
  program <- compileReusing path
  let diagnostics = programDiagnostics program
  unless (null diagnostics) $
    TextIO.putStrLn (renderProgramDiagnostics style program diagnostics)
  if hasErrors diagnostics
    then exitFailure
    else case rootCompileResult program >>= compileModule of
      Nothing -> do
        hPutStrLn stderr "pudu explain: the program produced no module"
        exitFailure
      Just parsed -> do
        requireEntry style program parsed
        (outcome, counted) <-
          evaluateProgramTalliedFolded
            (programFolded program)
            (programIntegerKinds program)
            (programDependencies program)
            entryName
            parsed
        mapM_ (TextIO.putStrLn . renderRuntime style program) (outcomeDiagnostics outcome)
        TextIO.putStrLn (renderTally counted)
        when (hasErrors (outcomeDiagnostics outcome)) exitFailure

{-| The tally, widest first, because the largest number is where the work is. -}
renderTally :: Map.Map Text.Text Int -> Text.Text
renderTally counted =
  Text.unlines $
    ["", "what running this cost", ""]
      <> map row ordered
      <> ["", "  " <> pad "total steps" <> right (show total)]
 where
  ordered = sortOn (negate . snd) (Map.toList counted)
  total = sum (map snd ordered)
  row (name, count) = "  " <> pad name <> right (show count)
  pad name = name <> Text.replicate (max 1 (22 - Text.length name)) " "
  right shown =
    Text.replicate (max 1 (12 - length shown)) " " <> Text.pack shown

{-| Compile a program and run its entry point.

    Everything the compiler and the evaluator report goes to standard error,
    so standard output is only what the program itself wrote: a program whose
    output is piped elsewhere is not interleaved with warnings, and a reader of
    both streams can tell the program's words from the tool's. -}
runProgram :: RenderStyle -> FilePath -> IO ()
runProgram style path = do
  cache <- openProductCache
  runProgramWith cache style path

{-| Run a program compiled through a given product cache. -}
runProgramWith :: ProductCache -> RenderStyle -> FilePath -> IO ()
runProgramWith cache style path = do
  program <- startProgram cache path
  runCompiledProgram style program

runCompiledProgram :: RenderStyle -> ProgramResult -> IO ()
runCompiledProgram style program = do
  let diagnostics = programDiagnostics program
  unless (null diagnostics) $
    TextIO.hPutStrLn stderr (renderProgramDiagnostics style program diagnostics)
  if hasErrors diagnostics
    then exitFailure
    else case rootCompileResult program >>= compileModule of
      Nothing -> do
        hPutStrLn stderr "pudu run: the program produced no module"
        exitFailure
      Just parsed -> do
        requireEntry style program parsed
        outcome <-
          evaluateProgramEntryPlaced
            (renderPlace (sourcesByName program))
            (programFolded program)
            (programIntegerKinds program)
            (programDependencies program)
            entryName
            parsed
        mapM_ (TextIO.hPutStrLn stderr . renderRuntime style program) (outcomeDiagnostics outcome)
        case outcomeValue outcome of
          Just value | not (null (outcomeDiagnostics outcome)) -> value `seq` exitFailure
          Just value -> reportResult value
          Nothing -> exitFailure

{-| Write one file that runs this program anywhere the compiler runs.

    The program is checked first and refused if it does not compile, because a
    build that produced a file which fails at startup would have moved the
    error to the worst possible place to meet it. -}
{-| What a build was asked for: the program, where to write it, which runtime
    to attach it to, or whether to compile it natively.

    Read as flags in any order rather than by position, because `--runtime` is
    the argument most likely to be set once in a script and then never looked at
    again, and a script is where an argument in the wrong place is hardest to
    see.

    Anything unrecognised is refused rather than ignored. A build writes a file
    named after the program whatever it is handed, so a misspelled flag that was
    skipped silently would produce a plausible artefact built to different
    settings than the ones asked for — and the place that is discovered is the
    platform it was deployed to. -}
data BuildRequest = BuildRequest
  { buildPath :: !FilePath
  , buildOutput :: !(Maybe FilePath)
  , buildRuntime :: !(Maybe FilePath)
  , buildTarget :: !(Maybe String)
  , buildNative :: !Bool
  , buildApp :: !Bool
  , buildEmitC :: !(Maybe FilePath)
  , buildJson :: !Bool
  , buildLive :: !Bool
  -- ^ Package the live screen in place of the compiled program.
  }

{-| `--app` asks for an application bundle rather than a library; it is read
    apart because it only changes what a native mobile build writes. -}
buildArguments :: [String] -> Either String BuildRequest
buildArguments given = case length (filter (== "--app") given) of
  0 -> parsed False
  1 -> parsed True
  _ -> Left "--app given more than once"
 where
  parsed app = (\request -> request{buildApp = app}) <$> go Nothing Nothing Nothing Nothing Nothing False False (filter (/= "--app") given)
  go path target runtime host emitC native js arguments = case arguments of
    [] -> case path of
      Nothing -> Left "no file given"
      Just found ->
        Right
          BuildRequest
            { buildPath = found
            , buildOutput = target
            , buildRuntime = runtime
            , buildTarget = host
            , buildNative = native
            , buildLive = False
            , buildApp = False
            , buildEmitC = emitC
            , buildJson = js
            }
    ("-o" : rest) -> case rest of
      (value : remaining)
        | not (isFlag value) ->
            if target == Nothing
              then go path (Just value) runtime host emitC native js remaining
              else Left "-o given more than once"
      _ -> Left "-o needs a name to write to"
    ("--emit-c" : rest) -> case rest of
      (value : remaining)
        | not (isFlag value) ->
            if emitC == Nothing
              then go path target runtime host (Just value) native js remaining
              else Left "--emit-c given more than once"
      _ -> Left "--emit-c needs a path to write the emitted C11 unit to"
    ("--runtime" : rest) -> case rest of
      (value : remaining)
        | not (isFlag value) ->
            if runtime == Nothing
              then go path target (Just value) host emitC native js remaining
              else Left "--runtime given more than once"
      _ -> Left "--runtime needs the path of a runtime to attach the program to"
    ("--target" : rest) -> case rest of
      (value : remaining)
        | not (isFlag value) ->
            if host == Nothing
              then go path target runtime (Just value) emitC native js remaining
              else Left "--target given more than once"
      _ -> Left "--target needs the name of the platform to build for"
    ("--native" : remaining) ->
      if native
        then Left "--native given more than once"
        else go path target runtime host emitC True js remaining
    ("--json" : remaining) ->
      if js
        then Left "--json given more than once"
        else go path target runtime host emitC native True remaining
    (value : remaining)
      | isFlag value -> Left ("unknown option '" <> value <> "'")
      | path == Nothing -> go (Just value) target runtime host emitC native js remaining
      | otherwise -> Left ("more than one file given: '" <> value <> "'")

  isFlag value = case value of
    ('-' : _ : _) -> True
    _ -> False

{-| Run the build a request names. Native compilation writes the program itself
    as one C11 translation unit and has no runtime to attach, so asking for
    both is refused rather than silently preferring one. With `--native`,
    `--target` names a desktop triple, built as an executable, or a mobile
    platform; without it, a runtime pack. -}
runBuild :: RenderStyle -> BuildRequest -> IO ()
runBuild style request
  | maybe False (const True) (buildEmitC request) && not (buildNative request) =
      refusal "--emit-c writes the native C11 unit; give --native"
  | buildApp request && not (buildNative request) =
      refusal "--app builds a native application; give --native --target ios-simulator-arm64 --app"
  | buildApp request && not (maybe False appTarget (buildTarget request)) =
      refusal ("--app builds simulator and Android applications (an iOS device application needs a signing identity); give --target "
        <> intercalate " or " (simulatorTarget : androidTargets))
  | buildNative request && namesRuntime =
      refusal "--native compiles the program itself, so --runtime has nothing to attach; give --native alone"
  | buildNative request = case buildTarget request of
      Nothing -> buildNativeProgram style (buildPath request) target (buildEmitC request) (buildJson request) (Executable Nothing)
      Just value | Just desktop <- desktopTargetNamed (Text.pack value) ->
        buildNativeProgram style (buildPath request)
          (maybe (defaultTargetName (buildPath request) <> platformSuffix (desktopPlatform desktop)) id (buildOutput request))
          (buildEmitC request) (buildJson request) (Executable (Just desktop))
      Just value -> case nativeTargetNamed (Text.pack value) of
        Just platform
          | buildApp request ->
              buildNativeProgram style (buildPath request)
                (maybe (defaultTargetName (buildPath request) <> appExtension value) id (buildOutput request))
                (buildEmitC request) (buildJson request) (Embedded platform (if buildLive request then LiveScreen else Application))
          | otherwise ->
              buildNativeProgram style (buildPath request)
                (maybe ("lib" <> defaultTargetName (buildPath request) <> ".a") id (buildOutput request))
                (buildEmitC request) (buildJson request) (Embedded platform Library)
        Nothing -> refusal ("--target with --native needs one of: " <> nativeNames)
  | otherwise = case (buildRuntime request, buildTarget request) of
      (Nothing, Nothing) -> buildBundle style request target Nothing
      (Just runtime, Nothing) -> buildBundle style request target (Just runtime)
      (Nothing, Just value) -> case Pack.targetNamed value of
        Just host -> buildForHost style (buildPath request) (buildOutput request) host (buildJson request)
        Nothing -> refusal ("--target needs one of: " <> intercalate ", " Pack.targetNames <> " (or, with --native, " <> nativeNames <> ")")
      (Just _, Just _) -> refusal "--runtime and --target both name a runtime; give one"
 where
  target = maybe (defaultTargetName (buildPath request)) id (buildOutput request)
  namesRuntime = maybe False (const True) (buildRuntime request)
  nativeNames = intercalate ", " (map Text.unpack (desktopTargetNames <> nativeTargetNames))
  simulatorTarget = "ios-simulator-arm64"
  androidTargets = ["android-arm64", "android-x86_64"]
  appTarget value = value == simulatorTarget || value `elem` androidTargets
  -- An Android application is a package; an iOS one is a bundle.
  appExtension value = if value `elem` androidTargets then ".apk" else ".app"
  -- A refused build still owes the caller one document when the caller asked
  -- for one: the `--json` flag was accepted, so standard output is being read
  -- for a JSON parse, and an empty stream is a parse error standing where an
  -- outcome should be. The refusal says what was refused.
  refusal message = do
    hPutStrLn stderr ("pudu build: " <> message)
    when (buildJson request) $ writeBuildRefusal (Text.pack message)
    exitFailure

{-| Build the program as a native executable: the checked root module is
    lowered to the core subset, emitted as one deterministic C11 translation
    unit, and compiled by the native toolchain: into an executable for the
    host, or into a static library a mobile target's application enters.
    Refusals and toolchain failures are rendered like every other diagnostic,
    so the output shape is the one a Pudu reader already knows. -}
{-| Content-addressed native execution (`pudu run --native` / `pudu run --fast`):
    hashes the compiler identity, canonical path, and source bytes into
    `~/.pudu/cache/native/<hash>`. On a cache hit the compiled C11 binary
    executes directly; on a miss it compiles via C11 into a temporary path and
    atomically renames it into the cache before running. -}
runProgramNative :: RenderStyle -> FilePath -> [String] -> IO ()
runProgramNative style path carried = do
  absPath <- canonicalizePath path
  sourceContent <- TextIO.readFile absPath
  home <- getHomeDirectory
  let cacheDir = home </> ".pudu" </> "cache" </> "native"
      keyPayload = identityText <> "\0" <> Text.pack absPath <> "\0" <> sourceContent
      digest = fnv1a64Text keyPayload
      cachedExe = cacheDir </> ("pudu-" <> showHex digest "")
  hit <- doesFileExist cachedExe
  unless hit $ do
    createDirectoryIfMissing True cacheDir
    let tmpExe = cachedExe <> ".tmp"
    buildNativeProgram style path tmpExe Nothing True (Executable Nothing)
    renameFile tmpExe cachedExe
  (_, _, _, handle) <- createProcess (proc cachedExe carried)
  code <- waitForProcess handle
  exitWith code
 where
  fnv1a64Text :: Text -> Word64
  fnv1a64Text = Text.foldl' (\h ch -> (h `xor` fromIntegral (fromEnum ch)) * 1099511628211) 14695981039346656037

{-| What a mobile build writes: the program's static library, its application,
    or the application that draws for a live run of it. -}
data Packaging = Library | Application | LiveScreen
  deriving stock (Eq)

{-| What a native build writes: an executable, for this machine when it names
    no target, or a mobile target's package. -}
data NativeProduct = Executable !(Maybe DesktopTarget) | Embedded !NativeTarget !Packaging

buildNativeProgram :: RenderStyle -> FilePath -> FilePath -> Maybe FilePath -> Bool -> NativeProduct -> IO ()
buildNativeProgram style path target emitCPath jsonOut requested = do
  let programName = Text.pack (defaultTargetName path)
      targetLabel = case requested of
        Executable chosen -> maybe "native" desktopTriple chosen
        Embedded chosen _ -> nativeTargetName chosen
      totalSteps = case requested of
        Embedded chosen package
          | package == Library -> 4
          | "ios" `Text.isPrefixOf` nativeTargetName chosen -> 7
          | otherwise -> 4
        _ -> 4
  pipeline <- (if jsonOut then startBuildPipelineJson else startBuildPipeline) programName targetLabel totalSteps
  startPipelineStep pipeline "Parse & typecheck"
  program <- compileProgram path
  let diagnostics = programDiagnostics program
      failBuild reported = do
        failPipelineStep pipeline Nothing
        emitBuildDiagnostics jsonOut style program reported
        when jsonOut $ finishBuildPipelineFailed pipeline "Build failed"
        exitFailure
      failBuildMessage message = do
        failPipelineStep pipeline Nothing
        hPutStrLn stderr message
        when jsonOut $ finishBuildPipelineFailed pipeline "Build failed"
        exitFailure
  if hasErrors diagnostics
    then failBuild diagnostics
    else do
      finishPipelineStep pipeline (Just (Text.pack (show (length (maybe [] id (programNativeModules program)))) <> " modules"))
      unless (null diagnostics) $
        emitBuildDiagnostics jsonOut style program diagnostics
      case rootCompileResult program >>= compileModule of
        Nothing -> failBuildMessage "pudu build: the program produced no module"
        Just parsed -> do
          let failParsed reported = failBuild reported
              failToolchain failure =
                failParsed [toolchainDiagnostic (moduleSpan parsed) failure]
          let entryNeeded = case requested of
                Embedded _ Library -> False
                _ -> True
          when entryNeeded $ case entryRefusals parsed of
            [] -> pure ()
            refusals -> failParsed refusals
          startPipelineStep pipeline "Lower core & monomorphize"
          lowered <- evaluate (lowering entryName (maybe [] id (programNativeModules program)))
          case lowered of
            LowerRefused refusals -> failParsed refusals
            Lowered core -> do
              finishPipelineStep pipeline Nothing
              startPipelineStep pipeline "Lower frames & emit C11"
              emitted <- evaluate (lowerFrames core >>= emitUnit form versionText (programSources program))
              case emitted of
                Left failure -> do
                  let at = maybe (moduleSpan parsed) id (frameFaultSpan failure)
                  failParsed [Native.nativeRefusal at (frameFaultMessage failure)]
                Right unit -> do
                  let src = emittedSource unit
                      cBytes = toInteger (Text.length src)
                      cLines = length (Text.lines src)
                  _ <- evaluate cBytes
                  case emitCPath of
                    Nothing -> pure ()
                    Just cPath -> TextIO.writeFile cPath src
                  let emitNote = Text.pack (show cLines) <> " lines (" <> formatByteSize cBytes <> ")"
                        <> maybe "" (\p -> " -> " <> Text.pack p) emitCPath
                  finishPipelineStep pipeline (Just emitNote)
                  case requested of
                    Executable chosen -> do
                      startPipelineStep pipeline "Compile native executable"
                      compiled <- compileNative ToolchainRequest{toolchainSource = src, toolchainOutput = target, toolchainTarget = chosen}
                      case compiled of
                        Left failure -> failToolchain failure
                        Right warnings -> do
                          finishPipelineStep pipeline Nothing
                          finishBuildPipeline pipeline ("Built " <> Text.pack target)
                          unless (Text.null (Text.strip warnings)) $
                            emitBuildWarning jsonOut warnings
                          unless jsonOut $
                            TextIO.putStrLn (Text.pack target <> ": a native executable" <> maybe "" ((" for " <>) . desktopTriple) chosen)
                    Embedded chosen package -> case targetRefusals chosen (emittedParts unit) (emittedLibraries unit) of
                      refusals@(_ : _) ->
                        let name = nativeTargetName chosen
                         in failParsed
                              [Native.targetRefusal (moduleSpan parsed) name (refusedConstruct refused) (refusedReason refused) | refused <- refusals]
                      [] | package /= Library -> do
                        let name = programName
                        assets <- assetDirectory path
                        mRoot <- findManifestRoot (takeDirectory path)
                        manifest <- maybe (pure emptyManifest) readManifest mRoot
                        let reachableFiles = [Text.unpack (unSourceName (sourceName s)) | s <- programSources program]
                        nativePlugins <- maybe (pure emptyNativePluginConfig) (`collectNativePluginsFor` reachableFiles) mRoot
                        let (problems, permissions, unused) = settlePermissions (manifestPermissions manifest) (requestedKinds core)
                            at = moduleSpan parsed
                            fallback = defaultIdentity name (bundleIdentifier name)
                            declaredVersion = [("version", version, 0) | Just version <- [manifestVersion manifest], not (any (\(key, _, _) -> key == "version") (manifestAppLines manifest))]
                            identified = settleIdentity fallback (declaredVersion <> manifestAppLines manifest)
                            identityProblems = either id (const []) identified
                            identity = either (const fallback) id identified
                            releaseCfg = maybe defaultReleaseConfig (\root -> releaseConfigOf root (manifestAppEntries manifest)) mRoot
                        unless (null problems && null identityProblems) $
                          failParsed
                            (map (permissionDiagnostic at) problems <> [Native.identityRefused at key line reason | IdentityProblem key line reason <- identityProblems])
                        mapM_ (emitBuildWarning jsonOut . Native.permissionUnused) unused
                        let onPhase phase = case phase of
                              PhaseStart label -> startPipelineStep pipeline label
                              PhaseDone detail -> finishPipelineStep pipeline detail
                              PhaseFail detail -> failPipelineStep pipeline detail
                        compiled <- compileAppWith onPhase AppRequest
                          { appSource = if package == LiveScreen then liveScreenSource else src
                          , appOutput = target, appTarget = chosen
                          , appExports = if package == LiveScreen then [] else emittedExports unit, appName = name, appAssets = assets
                          , appConfig = manifestApp manifest, appRelease = releaseCfg
                          , appIdentity = identity, appPermissions = permissions
                          , appNative = nativePlugins }
                        case compiled of
                          Left failure -> failToolchain failure
                          Right (warnings, findings) -> do
                            binSz <- try (getFileSize (target </> Text.unpack name)) :: IO (Either IOException Integer)
                            let binaryNote = either (const "built") (\b -> formatByteSize b <> " (-Os, dead-stripped, stripped)") binSz
                                permsNote = if null permissions then "none" else Text.pack (show (length permissions)) <> " declared"
                                pluginsNote = if null (nativePluginNames nativePlugins) then "none" else Text.intercalate ", " (nativePluginNames nativePlugins)
                            let isAndroid = "android" `Text.isPrefixOf` nativeTargetName chosen
                                runHint = (if isAndroid then "pudu android run " else "pudu ios run ") <> Text.pack path
                                summaryRows =
                                  [ ("App", name <> " (" <> identityIdentifier identity <> ")")
                                  , ("Target", nativeTargetName chosen)
                                  , ("Binary", binaryNote)
                                  , ("Permissions", permsNote)
                                  , ("Plugins", pluginsNote)
                                  , ("Run", runHint)
                                  ]
                            finishBuildPipelineWith pipeline ("Built " <> Text.pack target) summaryRows
                            unless (Text.null warnings) $
                              emitBuildWarning jsonOut warnings
                            mapM_ (emitBuildWarning jsonOut . Native.ledgerWarning) findings
                            unless jsonOut $
                              TextIO.putStrLn (Text.pack target <> ": an application for " <> nativeTargetName chosen <> ", identified as " <> identityIdentifier identity)
                      [] -> do
                        startPipelineStep pipeline "Compile static library"
                        compiled <- compileLibrary LibraryRequest{librarySource = src, libraryOutput = target, libraryTarget = chosen, libraryExports = emittedExports unit}
                        case compiled of
                          Left failure -> failToolchain failure
                          Right products -> do
                            finishPipelineStep pipeline Nothing
                            finishBuildPipeline pipeline ("Built " <> Text.pack target)
                            unless (Text.null (libraryWarnings products)) $
                              emitBuildWarning jsonOut (libraryWarnings products)
                            mapM_ (emitBuildWarning jsonOut . Native.ledgerWarning) (libraryFindings products)
                            unless jsonOut $ do
                              TextIO.putStrLn (Text.pack target <> ": a static library for " <> nativeTargetName chosen
                                <> ", entered through pudu_program_run in " <> Text.pack (libraryHeader products))
                              unless (null (libraryLinks products)) $
                                TextIO.putStrLn ("link the host with: " <> Text.unwords (libraryLinks products))
 where
  (form, lowering) = case requested of
    Executable _ -> (ExecutableEntry, lowerProgram)
    Embedded _ _ -> (EmbeddedEntry, lowerLibrary)

{-| The native toolchain's failure as a diagnostic, spanned at the root module
    so the ordinary renderer shows the file being built. -}
toolchainDiagnostic :: Span -> ToolchainFailure -> Diagnostic
toolchainDiagnostic spanValue failure = case failure of
  ToolchainNotFound searched -> Native.toolchainNotFound spanValue searched
  ToolchainWrongTarget compiler target output -> Native.toolchainWrongTarget spanValue compiler target output
  ToolchainInvocation reason -> Native.toolchainInvocationFailed spanValue reason
  ToolchainTimedOut seconds -> Native.toolchainTimedOut spanValue seconds
  ToolchainRejected output -> Native.toolchainRejected spanValue output
  ToolchainPublishFailed reason -> Native.toolchainPublishFailed spanValue reason
  ToolchainSdkMissing target detail -> Native.platformSdkMissing spanValue target detail
  ToolchainTargetUnbuilt target ->
    Native.targetRefusal spanValue target "a native build" "its shared-library output is designed but not built yet"
  ToolchainOutsideLedger target finding -> Native.ledgerRefusal spanValue target finding
  ToolchainAssetRefused reason -> Native.assetRefused spanValue reason

{-| A manifest permission problem as a diagnostic at the root module. -}
permissionDiagnostic :: Span -> PermissionProblem -> Diagnostic
permissionDiagnostic spanValue problem = case problem of
  Undeclared key -> Native.permissionUndeclared spanValue key
  Unknown key line -> Native.permissionUnknown spanValue key line
  ReasonMissing key line -> Native.permissionReasonMissing spanValue key line

{-| Build a bundle for this compiler, optionally onto a runtime. -}
buildBundle :: RenderStyle -> BuildRequest -> FilePath -> Maybe FilePath -> IO ()
buildBundle style request target runtime = do
  pipeline <-
    if buildJson request
      then Just <$> startBuildPipelineJson (Text.pack (defaultTargetName (buildPath request))) "bundle" 2
      else pure Nothing
  modules <- buildProgram style (buildPath request) target runtime pipeline
  finishBundleBuild pipeline target modules

finishBundleBuild :: Maybe BuildPipeline -> FilePath -> Int -> IO ()
finishBundleBuild pipeline target modules = case pipeline of
  Nothing ->
    TextIO.putStrLn
      (Text.pack target <> " (" <> Text.pack (show modules) <> " modules)")
  Just finished ->
    finishBuildPipelineWith finished ("Built " <> Text.pack target)
      [("Target", Text.pack target), ("Modules", Text.pack (show modules))]

{-| Compile and write one bundle. The pipeline is present only for `--json`;
    its stages are the two operations a bundle build actually performs, so a
    structured build says where it stopped just as a native build does. -}
buildProgram :: RenderStyle -> FilePath -> FilePath -> Maybe FilePath -> Maybe BuildPipeline -> IO Int
buildProgram style path target runtime pipeline = do
  let jsonOut = maybe False (const True) pipeline
      startStep label = forM_ pipeline (`startPipelineStep` label)
      finishStep detail = forM_ pipeline (`finishPipelineStep` detail)
      failBuild message = do
        forM_ pipeline (`failPipelineStep` Nothing)
        forM_ pipeline (`finishBuildPipelineFailed` message)
        exitFailure
  startStep "Parse & typecheck"
  collecting <- openCollectingCache Map.empty
  program <- compileProgramCached collecting path
  recordBundled collecting program
  products <- collectedEntries collecting
  let diagnostics = programDiagnostics program
  unless (null diagnostics) $
    emitBuildDiagnostics jsonOut style program diagnostics
  if hasErrors diagnostics
    then failBuild "Build failed"
    else case programRoot program of
      Nothing -> do
        hPutStrLn stderr "pudu build: the program produced no module"
        failBuild "Build failed"
      Just entry -> do
        forM_ (rootCompileResult program >>= compileModule) $ \parsed ->
          case entryRefusals parsed of
            [] -> pure ()
            refusals -> do
              emitBuildDiagnostics jsonOut style program refusals
              () <$ failBuild "Build failed"
        finishStep (Just (Text.pack (show (length (programNamedSources program))) <> " modules"))
        -- Products go wherever they will be read as they were written: onto
        -- this compiler, or onto a named runtime built from the same sources.
        -- A runtime from other sources would have to discard them, so it is
        -- sent none and told why rather than left to discover it at start.
        sameSources <- maybe (pure True) sharesSources runtime
        unless sameSources $
          hPutStrLn stderr
            ( "pudu build: " <> maybe "" id runtime
                <> " was built from other sources than this compiler, so the program"
                <> " will be checked each time it starts; build the runtime from the same"
                <> " checkout or release to start from what was checked here"
            )
        let carried =
              if sameSources
                then [(Text.pack name, bytes) | (name, bytes) <- Map.toList products]
                else []
            bundle = bundleOf entry (programNamedSources program) identityText carried
        -- A build writes a file the size of the compiler, so the write is the
        -- step most likely to fail for a reason that has nothing to do with
        -- the program: a full disk, a directory that is not there, a path
        -- that may not be written to. Said plainly, because a reader who has
        -- just been told their program compiled needs to know it was the
        -- writing that stopped and where.
        -- A runtime that is not there, or is a directory, or may not be read, is
        -- said before the program is written rather than as a failure to write
        -- it: the target is untouched either way, and a reader told the write
        -- failed would look at the target and the disk rather than at the path
        -- they named.
        usable <- maybe (pure Nothing) runtimeProblem runtime
        forM_ usable $ \problem -> do
          hPutStrLn stderr ("pudu build: cannot attach the program to " <> maybe "" id runtime)
          hPutStrLn stderr ("  " <> problem)
          failBuild "Build failed"
        startStep "Write bundle"
        written <-
          try (maybe (writeBundled target bundle) (\base -> writeBundledOnto base target bundle) runtime)
            :: IO (Either IOException ())
        case written of
          Left problem -> do
            hPutStrLn stderr ("pudu build: could not write " <> target)
            hPutStrLn stderr ("  " <> describeWriteFailure problem)
            failBuild "Build failed"
          Right () -> do
            let modules = length (bundleModules bundle)
            finishStep (Just (Text.pack (show modules) <> " modules"))
            pure modules

{-| Diagnostics belong on standard error when standard output is the JSON
    document; in the human build they keep their historical stream. -}
emitBuildDiagnostics :: Bool -> RenderStyle -> ProgramResult -> [Diagnostic] -> IO ()
emitBuildDiagnostics jsonOut style program diagnostics =
  (if jsonOut then TextIO.hPutStrLn stderr else TextIO.putStrLn)
    (renderProgramDiagnostics style program diagnostics)

{-| Warnings stay readable without making the JSON document unparsable. -}
emitBuildWarning :: Bool -> Text -> IO ()
emitBuildWarning jsonOut =
  if jsonOut then TextIO.hPutStrLn stderr else TextIO.putStrLn

{-| Build for a host other than this machine, from the runtime pack the
    release of this compiler published.

    `linux-musl-x86_64` writes one executable. `lambda-x86_64` writes a
    directory a platform starting `bootstrap` over the Lambda runtime interface
    runs as it is: the program as `bootstrap`, and beside it the musl loader and
    the libraries the runtime names at `/var/task`. -}
buildForHost :: RenderStyle -> FilePath -> Maybe FilePath -> Pack.Target -> Bool -> IO ()
buildForHost style path output host jsonOut = do
  let label = case host of
        Pack.LinuxMusl -> "linux-musl-x86_64"
        Pack.Lambda -> "lambda-x86_64"
      steps = case host of
        Pack.LinuxMusl -> 2
        Pack.Lambda -> 3
  pipeline <-
    if jsonOut
      then Just <$> startBuildPipelineJson (Text.pack (defaultTargetName path)) label steps
      else pure Nothing
  resolved <- Pack.resolvePack
  pack <- case resolved of
    Left problem -> do
      TextIO.hPutStrLn stderr ("pudu build: " <> Pack.renderPackProblem problem)
      forM_ pipeline (`finishBuildPipelineFailed` "Build failed")
      exitFailure
    Right directory -> pure directory
  let runtime = pack </> Pack.runtimeFileFor host
  case host of
    Pack.LinuxMusl -> do
      let built = maybe (defaultTargetName path) id output
      modules <- buildProgram style path built (Just runtime) pipeline
      finishBundleBuild pipeline built modules
    Pack.Lambda -> do
      let directory = maybe (defaultTargetName path <> "-lambda") id output
      createDirectoryIfMissing True directory
      modules <- buildProgram style path (directory </> "bootstrap") (Just runtime) pipeline
      forM_ pipeline $ \p -> startPipelineStep p "Copy runtime files"
      forM_ Pack.sharedFiles $ \name -> do
        copyFile (pack </> name) (directory </> name)
        setPermissions (directory </> name) . setOwnerExecutable True =<< getPermissions (directory </> name)
      forM_ pipeline $ \p -> finishPipelineStep p (Just (Text.pack (show (length Pack.sharedFiles)) <> " files"))
      case pipeline of
        Nothing -> do
          TextIO.putStrLn
            (Text.pack (directory </> "bootstrap") <> " (" <> Text.pack (show modules) <> " modules)")
          TextIO.putStrLn (Text.pack directory <> ": a function directory with bootstrap, the musl loader, and its libraries")
        Just finished ->
          finishBuildPipelineWith finished ("Built " <> Text.pack directory)
            [ ("Target", label)
            , ("Bootstrap", Text.pack (directory </> "bootstrap"))
            , ("Modules", Text.pack (show modules))
            ]

{-| Why a runtime cannot be attached to, or nothing when it can.

    Asked of the path rather than of the file's contents. Whether the bytes are a
    Pudu runtime for the platform it will run on cannot be told from here — a
    runtime for another kernel is exactly what this is for, so there is nothing
    about it this machine could execute to ask. What can be told is whether the
    path names a readable file at all, which is what a mistyped path or a
    forgotten download looks like, and those are the mistakes that happen often.

    A runtime must also be the same version of Pudu as the compiler building
    against it. A bundle carries source, and a runtime of another version would
    check it by different rules than the ones it was just admitted under. Nothing
    here can see the version of a binary it cannot run, so that agreement is the
    caller's to keep. -}
runtimeProblem :: FilePath -> IO (Maybe String)
runtimeProblem path = do
  directory <- doesDirectoryExist path
  if directory
    then pure (Just "it is a directory, not a runtime")
    else do
      present <- doesFileExist path
      if not present
        then pure (Just "there is no file at that path")
        else do
          readable <- try (getFileSize path) :: IO (Either IOException Integer)
          pure $ case readable of
            Left problem
              | isPermissionError problem -> Just "permission to read it was refused"
              | otherwise -> Just (show problem)
            Right 0 -> Just "it is empty"
            Right _ -> Nothing

{-| Why a build could not be written, in the terms of the thing that stopped
    it rather than the terms of the call that failed. -}
describeWriteFailure :: IOException -> String
describeWriteFailure problem
  | isFullError problem = "there is no space left on the device"
  | isPermissionError problem = "permission was refused"
  | isDoesNotExistError problem = "the directory it would go in does not exist"
  | otherwise = show problem

{-| What to call the built file when nobody said. -}
defaultTargetName :: FilePath -> FilePath
defaultTargetName path =
  let stem = takeBaseName path
   in if null stem then "program" else stem

{-| Stops a command that executes a module which is not a program, before
    any of it runs. -}
requireEntry :: RenderStyle -> ProgramResult -> Module -> IO ()
requireEntry style program parsed = case entryRefusals parsed of
  [] -> pure ()
  refusals -> do
    TextIO.hPutStrLn stderr (renderProgramDiagnostics style program refusals)
    exitFailure

{-| What a run does with `main`'s answer.

    A whole number becomes the exit status, because that is what a shell reads
    and a program returning one meant it as a status rather than as output.
    Unit prints nothing, and neither does a completed `Ok(())`. Anything else
    is printed, so a program that answers with a value can be run and read
    without writing its own output call. -}
reportResult :: Value -> IO ()
reportResult value = case value of
  UnitValue -> exitSuccess
  SumValue "Result" "Ok" [UnitValue] -> exitSuccess
  SumValue "Result" "Err" _ -> TextIO.hPutStrLn stderr (renderValue value) >> exitWith (ExitFailure 1)
  IntValue _ status
    | status == 0 -> exitSuccess
    | otherwise -> exitWith (ExitFailure (fromInteger (max 1 (min 255 status))))
  _ -> TextIO.putStrLn (renderValue value) >> exitSuccess

renderRuntime :: RenderStyle -> ProgramResult -> Diagnostic -> Text
renderRuntime style program value =
  renderProgramDiagnostics style program [value] <> maybe "" ("\n" <>) (renderCalls (sourcesByName program) value)

{-| What formatting one file came to. A file that could not be read as Pudu, or
    could not be replaced, fails the command in every mode. -}
data FormatOutcome = Unchanged | Changed | Unreadable
  deriving stock (Eq, Show)

{-| @Program.Cli.FormatMode — what `pudu fmt` does with what it produced. -}
data FormatMode = InPlace | CheckOnly | ToStdout
  deriving stock (Eq, Show)

formatOptions :: [String] -> Either Text.Text (FormatMode, [FilePath])
formatOptions arguments = do
  (modes, paths) <- readOptions "pudu fmt" formatModes arguments
  case nub modes of
    [] -> Right (InPlace, paths)
    [mode] -> Right (mode, paths)
    _ -> Left "pudu fmt: --check and --stdout cannot be used together"

formatModes :: Map.Map Text.Text (OptionForm FormatMode)
formatModes = Map.fromList [("--check", Switch CheckOnly), ("--stdout", Switch ToStdout)]

noOptions :: Map.Map Text.Text (OptionForm ())
noOptions = Map.empty

withOptions :: Either Text.Text a -> (a -> IO ()) -> IO ()
withOptions parsed run = case parsed of
  Left problem -> TextIO.hPutStrLn stderr problem >> exitFailure
  Right found -> run found

{-| Format every named file.

    A directory names every `.pudu` file beneath it, so a whole tree is
    formatted by naming the tree rather than by expanding it in the shell,
    where the expansion differs between shells and silently produces nothing
    when it matches nothing.

    A file that does not lex is left exactly as it was and reported, because a
    formatter that rewrites text it could not read is a formatter that loses
    work. `--check` changes nothing and exits non-zero when any file would
    change, which is the shape a continuous-integration step needs. -}
formatPaths :: FormatMode -> [FilePath] -> IO ()
formatPaths mode paths = do
  expanded <- mapM expand paths
  let files = concat [names | Right names <- expanded]
      missing = [path | Left path <- expanded]
  mapM_ (\path -> hPutStrLn stderr ("pudu fmt: " <> path <> ": no such file or directory")) missing
  when (null files && null missing) $
    hPutStrLn stderr "pudu fmt: no Pudu files under the given directories"
  outcomes <- mapM formatOne (sort files)
  case mode of
    _ | not (null missing) -> exitFailure
    _ | Unreadable `elem` outcomes -> exitFailure
    CheckOnly | Changed `elem` outcomes -> exitFailure
    _ -> pure ()
 where
  expand path = do
    isDirectory <- doesDirectoryExist path
    if isDirectory
      then Right <$> collectPuduFiles path
      else do
        isFile <- doesFileExist path
        pure (if isFile then Right [path] else Left path)
  formatOne path = do
    loaded <- try (TextIO.readFile path) :: IO (Either IOException Text.Text)
    case loaded of
      Left problem -> Unreadable <$ hPutStrLn stderr ("pudu fmt: cannot read " <> path <> ": " <> show problem)
      Right contents -> formatText path contents
  formatText path contents = do
    source <- newSource (SourceName (Text.pack path)) contents
    let result = formatSource source
        changed = formatChanged result
    unless (null (formatDiagnostics result)) $
      hPutStrLn stderr (Text.unpack (Text.pack path <> ": " <> renderSummary (formatDiagnostics result)))
    if hasErrors (formatDiagnostics result) then pure Unreadable else do
      replaced <- case mode of
        ToStdout -> Right () <$ TextIO.putStr (formatText' result)
        CheckOnly -> Right () <$ when changed (hPutStrLn stderr (path <> ": not formatted"))
        InPlace | changed -> do
          written <- replaceFile path (formatText' result)
          written <$ when (isRight written) (putStrLn path)
        InPlace -> pure (Right ())
      case replaced of
        Left problem -> Unreadable <$ hPutStrLn stderr ("pudu fmt: cannot replace " <> path <> ": " <> show problem)
        Right () -> pure (if changed then Changed else Unchanged)

{-| @Program.Cli.DocOutput — who the index is being written for.

    Text is for a reader at a terminal, JSON for an editor or search server,
    and HTML for a browser. They are the same index, and nothing is included in
    one that the others cannot express, so a tool never has to scrape the human
    form. -}
data DocOutput = TextOutput | JsonOutput | HtmlOutput
  deriving stock (Eq, Show)

{-| Index every named file and its imports.

    Documentation is produced even when the program has errors: a module that
    fails to check is exactly when a reader most wants to see what it declares,
    and the entries that did check are still true. Errors are reported to
    stderr so the index on stdout stays machine-readable. -}
documentPaths :: DocOutput -> [FilePath] -> IO ()
documentPaths output paths = do
  (index, failed) <- indexPaths paths
  case output of
    JsonOutput -> TextIO.putStrLn (encodeIndex index)
    HtmlOutput -> TextIO.putStr (renderSite index)
    TextOutput -> mapM_ describe (indexEntries index)
  if failed then exitFailure else exitSuccess
 where
  describe entry = do
    mapM_ TextIO.putStrLn (renderEntryLines entry)
    TextIO.putStrLn Text.empty

{-| Answer one query against every named file and its imports. -}
searchPaths :: Text -> [FilePath] -> IO ()
searchPaths query paths
  | null paths = do
      hPutStrLn stderr "pudu search: no files given"
      exitFailure
  | otherwise = do
      (index, failed) <- indexPaths paths
      case searchText query index of
        [] -> do
          TextIO.putStrLn ("no results for " <> query)
          exitFailure
        matches -> mapM_ (mapM_ TextIO.putStrLn . renderEntryLines . matchEntry) matches
      if failed then exitFailure else exitSuccess

{-| Run every named test file, or discover them under standard directories.

    Each test file is compiled and evaluated as a standalone program. A test
    whose `main` returns an `Int` reports that many held assertions. A test
    whose evaluation produces diagnostics is a failure regardless of the value,
    because a program that panics during an assertion pass is not a passing
    program.

    Without a path, a run at the top of a workspace covers every package in it,
    each from its own directory, and `--since` only those a change reaches.

    The runner prints one line per file as it goes — the number held if it
    passed, or the reason it did not — and a summary line at the end. Exit
    status is 0 when every file passed, 1 otherwise. -}
testPaths :: RenderStyle -> Maybe Text -> [FilePath] -> IO ()
testPaths style since paths = do
  places <- if null paths then either refuse pure =<< testDirectories since else pure ["."]
  when (null places) $ do
    TextIO.putStrLn "no package of this workspace changed"
    exitSuccess
  here <- getCurrentDirectory
  suites <- forM places $ \place -> do
    files <- withCurrentDirectory place (discoverTestFiles paths)
    pure (place, sortOn fst files)
  when (all (null . snd) suites) $ do
    hPutStrLn stderr "pudu test: no test files found"
    exitFailure
  ran <- forM (filter (not . null . snd) suites) $ \(place, files) -> do
    when (length places > 1) $
      TextIO.putStrLn (Text.pack (makeRelative here place))
    withCurrentDirectory place (mapM (uncurry (runTestFile style)) files)
  let results = [result | Just result <- concat ran]
  when (null results) $ do
    hPutStrLn stderr "pudu test: no test programs found; every file found is a library without main"
    exitFailure
  let passed = length (filter fst results)
      total  = length results
      checks verdict = sum [count | (held, count) <- results, held == verdict]
  TextIO.putStrLn ""
  TextIO.putStrLn (testSummaryLine passed total (checks True) (checks False))
  if passed == total then exitSuccess else exitFailure
 where
  refuse problem = do
    hPutStrLn stderr ("pudu test: " <> Text.unpack problem)
    exitFailure

{-| Resolve the file list for `pudu test`.

    A path that names a directory is walked, and one that names a file is
    taken as it stands. Naming a directory is what a reader does when they
    mean "the tests in here", and reading it as a file to compile answers a
    reasonable request with a compilation error about a directory.

    When no path is given the runner looks in `test`, `tests`, and
    `test-fixtures` — the three a project might use — and collects every
    `.pudu` file beneath them.

    Each file is paired with whether it was named. A named file must be a
    program; a file found by walking a directory may be a helper library the
    tests import, and is skipped when it has no entry. -}
discoverTestFiles :: [FilePath] -> IO [(FilePath, Bool)]
discoverTestFiles explicit
  | not (null explicit) = concat <$> mapM fileOrDirectory explicit
  | otherwise = map (, False) . concat <$> mapM collectPuduFiles standardTestDirs

{-| The `.pudu` files a path stands for: those beneath it when it is a
    directory, and the path itself, named, when it is not. -}
fileOrDirectory :: FilePath -> IO [(FilePath, Bool)]
fileOrDirectory path = do
  isDirectory <- doesDirectoryExist path
  if isDirectory then map (, False) <$> collectPuduFiles path else pure [(path, True)]

standardTestDirs :: [FilePath]
standardTestDirs = ["test", "tests", "test-fixtures"]

collectPuduFiles :: FilePath -> IO [FilePath]
collectPuduFiles root = do
  exists <- doesDirectoryExist root
  if exists then walk root else pure []
 where
  walk dir = do
    entries <- listDirectory dir
    let fullPaths = map (dir </>) entries
    (files, dirs) <- partitionPaths fullPaths
    let puduFiles = filter isPuduFile files
    nested <- concat <$> mapM walk dirs
    pure (puduFiles <> nested)

partitionPaths :: [FilePath] -> IO ([FilePath], [FilePath])
partitionPaths = go [] []
 where
  go files dirs remaining = case remaining of
    []     -> pure (files, dirs)
    p : ps -> do
      isDir <- doesDirectoryExist p
      if isDir
        then go files (p : dirs) ps
        else go (p : files) dirs ps

isPuduFile :: FilePath -> Bool
isPuduFile path = takeExtension path == ".pudu"

{-| Compile and evaluate one test file, printing progress as it goes.

    A test passes when it compiles without errors, evaluates to an `IntValue`,
    and produces no runtime diagnostics. The integer is the assertion count.
    A library found by walking a directory is skipped and counts as nothing.
    A suite that passed answers how many checks held, and one that failed how
    many did not. -}
runTestFile :: RenderStyle -> FilePath -> Bool -> IO (Maybe (Bool, Int))
runTestFile style path named = do
  program <- compileReusing path
  let diagnostics = programDiagnostics program
  unless (null diagnostics) $
    TextIO.putStrLn (renderProgramDiagnostics style program diagnostics)
  if hasErrors diagnostics
    then do
      TextIO.putStrLn (testFileLine path "FAIL" "compilation errors")
      pure (Just (False, 0))
    else case rootCompileResult program >>= compileModule of
      Nothing -> do
        TextIO.putStrLn (testFileLine path "FAIL" "no module produced")
        pure (Just (False, 0))
      Just parsed -> case entryRefusals parsed of
        refusals@(_ : _)
          | named -> do
              TextIO.putStrLn (renderProgramDiagnostics style program refusals)
              TextIO.putStrLn (testFileLine path "FAIL" "not a program")
              pure (Just (False, 0))
          | otherwise -> do
              TextIO.putStrLn (testFileLine path "SKIP" "a library without main")
              pure Nothing
        [] -> Just <$> do
          outcome <-
            evaluateProgramEntryPlaced
              (renderPlace (sourcesByName program))
              (programFolded program)
              (programIntegerKinds program)
              (programDependencies program)
              entryName
              parsed
          mapM_ (TextIO.putStrLn . renderRuntime style program) (outcomeDiagnostics outcome)
          classifyOutcome path outcome

{-| What a suite's answer says about it.

    A suite answers how many of its checks held. That number alone cannot
    carry a verdict, because a suite where two of five held answers two, and
    so does a suite of two that passed — so a suite that stops asserting
    halfway looks exactly like a shorter one. The sign carries it instead: a
    suite that had checks fail answers the negative of how many, which no
    passing suite can answer. `Std.Test.report` answers that, and names the
    checks that did not hold on its way out.

    Answering nothing at all is a failure rather than an empty pass. A suite
    that holds nothing asserted nothing, and reporting that as passing is how
    a file that stopped testing goes unnoticed for a year. -}
classifyOutcome :: FilePath -> EvalOutcome -> IO (Bool, Int)
classifyOutcome path outcome
  | not (null (outcomeDiagnostics outcome)) = do
      TextIO.putStrLn (testFileLine path "FAIL" "runtime diagnostics")
      pure (False, 0)
  | otherwise = case outcomeValue outcome of
      Just (IntValue _ n)
        | n < 0 -> do
            let failed = fromInteger (negate n)
            TextIO.putStrLn (testFileLine path "FAIL" (plural failed "check" <> " did not hold"))
            pure (False, failed)
        | n == 0 -> do
            TextIO.putStrLn (testFileLine path "FAIL" "held nothing")
            pure (False, 0)
        | otherwise -> do
            let count = fromInteger n
            TextIO.putStrLn (testFileLine path "PASS" (show count <> " held"))
            pure (True, count)
      Just _ -> do
        TextIO.putStrLn (testFileLine path "PASS" "non-integer result")
        pure (True, 0)
      Nothing -> do
        TextIO.putStrLn (testFileLine path "FAIL" "no value returned")
        pure (False, 0)

{-| A count and the word for it, with the ending the count calls for. -}
plural :: Int -> String -> String
plural count word = show count <> " " <> word <> (if count == 1 then "" else "s")

testFileLine :: FilePath -> String -> String -> Text
testFileLine path status detail =
  Text.pack ("  " <> status <> "  " <> takeFileName path <> "  " <> detail)

{-| The run in one line. A failing suite answers only what did not hold, so
    what held is counted over the suites that passed. -}
testSummaryLine :: Int -> Int -> Int -> Int -> Text
testSummaryLine passed total held broken =
  Text.pack (intercalate ", " (concat
    [ [show passed <> "/" <> show total <> " suites passed"]
    , [show held <> " assertions held" | held > 0]
    , [plural broken "check" <> " did not hold" | broken > 0]
    ]))

data InitMode = InitApp | InitLib | InitMobile | InitPlugin
  deriving stock (Eq)

initArguments :: [String] -> Either String (Maybe FilePath, Maybe Text.Text, InitMode)
initArguments = go Nothing Nothing InitApp
 where
  invalid = Left "usage: pudu init [directory] [--name @owner/repo] [--lib | --mobile | --plugin]"
  go target identity mode arguments = case arguments of
    [] -> Right (target, identity, mode)
    "--lib" : rest | mode == InitApp -> go target identity InitLib rest
    "--mobile" : rest | mode == InitApp -> go target identity InitMobile rest
    "--plugin" : rest | mode == InitApp -> go target identity InitPlugin rest
    "--name" : name : rest | identity == Nothing -> go target (Just (Text.pack name)) mode rest
    path : rest | take 2 path /= "--" && target == Nothing -> go (Just path) identity mode rest
    _ -> invalid

initProject :: Maybe FilePath -> Maybe Text.Text -> Bool -> IO ()
initProject target identity library = do
  result <- createProjectWith target identity library
  case result of
    Left problem -> hPutStrLn stderr ("pudu init: " <> Text.unpack (renderInitError problem)) >> exitFailure
    Right root -> TextIO.putStrLn ("initialized " <> Text.pack root)

{-| Build one index over every named program, reporting each program's
    diagnostics to stderr so they cannot corrupt the index on stdout. -}
indexPaths :: [FilePath] -> IO (DocIndex, Bool)
indexPaths paths = do
  indexed <- mapM one paths
  pure (mconcat (map fst indexed), or (map snd indexed))
 where
  one path = do
    program <- compileProgram path
    let diagnostics = programDiagnostics program
    unless (null diagnostics) $
      hPutStrLn stderr (Text.unpack (Text.pack path <> ": " <> renderSummary diagnostics))
    pure (programDocs program, hasErrors diagnostics)

renderProgramDiagnostics :: RenderStyle -> ProgramResult -> [Diagnostic] -> Text
renderProgramDiagnostics style program =
  Text.intercalate "\n" . map renderOne
 where
  sources = sourcesByName program
  renderOne value = case Map.lookup (spanSource (diagnosticSpan value)) sources of
    Nothing ->
      -- A diagnostic about the project rather than a module — its manifest or
      -- its lock — names a file the program never read as source. It is still
      -- a sentence the reader needs, so it is written without the excerpt.
      "error[" <> diagnosticCodeText (diagnosticCode value) <> "]: " <> diagnosticMessage value
        <> "\n  --> " <> unSourceName (spanSource (diagnosticSpan value))
    Just source -> renderDiagnosticsWithSources (defaultRenderConfig style) sources source [value]

sourcesByName :: ProgramResult -> Map.Map SourceName Source
sourcesByName program = Map.fromList [(sourceName source, source) | source <- programSources program]

{-| Colour is used only for an interactive terminal, and never when NO_COLOR is
    set, so piped and redirected output stays plain. -}
detectStyle :: IO RenderStyle
detectStyle = do
  terminal <- hIsTerminalDevice stdout
  noColor <- lookupEnv "NO_COLOR"
  pure (if terminal && noColor == Nothing then ColorStyle else PlainStyle)

usage :: IO ()
usage = do
  terminal <- hIsTerminalDevice stdout
  noColor <- lookupEnv "NO_COLOR"
  forceColor <- lookupEnv "PUDU_COLOR"
  ciEnv <- lookupEnv "CI"
  noAnim <- lookupEnv "PUDU_NO_ANIM"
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
  printHelp useColor animate versionText

versionLine :: Text
versionLine = "pudu " <> versionText


apiCheckPaths :: FilePath -> [FilePath] -> IO ()
apiCheckPaths _ [] = hPutStrLn stderr "pudu api check: no files given" >> exitFailure
apiCheckPaths baseline paths = do
  programs <- mapM compileProgram paths
  if any (hasErrors . programDiagnostics) programs
    then hPutStrLn stderr "pudu api check: compilation failed" >> exitFailure
    else do
      written <- TextIO.readFile baseline
      case apiCheck written (apiIndex versionText programs) of
        Left problem -> hPutStrLn stderr ("pudu api check: " <> Text.unpack problem) >> exitFailure
        Right (report, failing) -> TextIO.putStr report >> when failing exitFailure

apiPaths :: [FilePath] -> IO ()
apiPaths [] = hPutStrLn stderr "pudu api --json: no files given" >> exitFailure
apiPaths paths = do
  programs <- mapM compileProgram paths
  if any (hasErrors . programDiagnostics) programs
    then hPutStrLn stderr "pudu api: compilation failed; no API index emitted" >> exitFailure
    else TextIO.putStrLn (apiIndex versionText programs)

{-| Store-release settings read from the raw `[app]` entries of the manifest
    at `root`: the icon path (relative to the project), associated domains,
    push environment, and Sign in with Apple. -}
releaseConfigOf :: FilePath -> [(Text, Text)] -> ReleaseConfig
releaseConfigOf root kvs = ReleaseConfig
  { releaseIcon = fmap (\p -> root </> Text.unpack p) (lookup "icon" kvs)
  , releaseAssociatedDomains = case lookup "associated-domains" kvs of
      Just raw -> case Text.stripPrefix "[" (Text.strip raw) >>= Text.stripSuffix "]" of
        Just inner -> filter (not . Text.null) (map (Text.dropWhile (== '"') . Text.dropWhileEnd (== '"') . Text.strip) (Text.splitOn "," inner))
        Nothing -> []
      Nothing -> []
  , releasePushEnv = lookup "push-environment" kvs
  , releaseSignInWithApple = lookup "sign-in-with-apple" kvs == Just "true"
  }

{-| Scaffolds a standalone, zero-compiler-touch cross-platform native plugin
    package (`pudu plugin init <name>`) with iOS ObjC, Android Java + C, and
    Pudu wrapper modules. -}
runPluginCommand :: [String] -> IO ()
runPluginCommand ["init", rawName] = do
  let validName =
        not (null rawName)
          && not (".." `isInfixOf` rawName)
          && all (\c -> isAscii c && (isAlphaNum c || c == '-' || c == '_')) rawName
          && case rawName of
               c : _ -> isAscii c && isAlpha c
               [] -> False
  unless validName $ do
    hPutStrLn stderr ("pudu plugin init: invalid plugin name '" <> rawName <> "' (must start with an ASCII letter and contain only letters, digits, '-', or '_')")
    exitFailure
  let slug = map (\c -> if c == '_' then '-' else toLower c) rawName
      cPrefix = map (\c -> if c == '-' then '_' else toLower c) rawName
      pascal = concatMap capitalize (words (map (\c -> if c == '-' || c == '_' then ' ' else c) rawName))
      modName = if null pascal then "Plugin" else pascal
      dir = slug
  exists <- doesDirectoryExist dir
  when exists $ do
    hPutStrLn stderr ("pudu plugin init: directory already exists: " <> dir)
    exitFailure
  createDirectoryIfMissing True (dir </> "src")
  createDirectoryIfMissing True (dir </> "ios")
  createDirectoryIfMissing True (dir </> "android")
  createDirectoryIfMissing True (dir </> "test")
  TextIO.writeFile (dir </> "pudu.toml") $ Text.unlines
    [ "[package]"
    , "name = \"" <> Text.pack slug <> "\""
    , "version = \"0.1.0\""
    , "source = \"src\""
    , ""
    , "[unstable]"
    , "features = [\"mobile\"]"
    , ""
    , "[native.ios]"
    , "sources = [\"ios/" <> Text.pack modName <> "Plugin.m\"]"
    , "frameworks = []"
    , "symbols = [\"pudu_" <> Text.pack cPrefix <> "_version\"]"
    , "# swift = []"
    , "# xcframeworks = []"
    , "# libs = []"
    , "# plist = []"
    , "# entitlements = []"
    , ""
    , "[native.android]"
    , "c = [\"android/" <> Text.pack cPrefix <> "_native.c\"]"
    , "java = [\"android/" <> Text.pack modName <> "Plugin.java\"]"
    , "symbols = [\"pudu_" <> Text.pack cPrefix <> "_version\"]"
    , "# jars = []"
    , "# aars = []"
    , "# libs = []"
    , "# permissions = []"
    , "# manifest = []"
    ]
  TextIO.writeFile (dir </> "src" </> (modName <> ".pudu")) $ Text.unlines
    [ "module " <> Text.pack modName
    , ""
    , "import Std.Mobile.Plugin as Plugin"
    , ""
    , "foreign \"c\" {"
    , "  fn pudu_" <> Text.pack cPrefix <> "_version() -> Int64"
    , "}"
    , ""
    , "export fn nativeVersion() -> Int64 {"
    , "  unsafe { pudu_" <> Text.pack cPrefix <> "_version() }"
    , "}"
    , ""
    , "export fn call(tag: UInt32, method: Str, payload: Str) -> Bytes {"
    , "  Plugin.call(tag, \"" <> Text.pack slug <> "\", method, payload)"
    , "}"
    , ""
    , "export fn createView(node: UInt32) -> Bytes {"
    , "  Plugin.createView(node)"
    , "}"
    , ""
    , "export fn mountView(node: UInt32, initialProps: Str) -> Bytes {"
    , "  Plugin.mountView(node, \"" <> Text.pack slug <> "-view\", initialProps)"
    , "}"
    , ""
    , "export fn setViewProp(node: UInt32, key: Str, value: Str) -> Bytes {"
    , "  Plugin.setViewProp(node, \"" <> Text.pack slug <> "-view\", key, value)"
    , "}"
    ]
  TextIO.writeFile (dir </> "ios" </> (modName <> "Plugin.m")) $ Text.unlines
    [ "#import <Foundation/Foundation.h>"
    , "#include \"pudu_plugin.h\""
    , ""
    , "int64_t pudu_" <> Text.pack cPrefix <> "_version(void) { return PUDU_PLUGIN_API_VERSION; }"
    , ""
    , "static void handle_call(uint32_t tag, const char *method, const char *payload) {"
    , "  NSString *reply = [NSString stringWithFormat:@\"ios:%s:%s\", method ?: \"\", payload ?: \"\"];"
    , "  pudu_plugin_emit(tag, 1, reply.UTF8String);"
    , "}"
    , ""
    , "__attribute__((constructor))"
    , "static void register_plugin(void) {"
    , "  pudu_plugin_register(\"" <> Text.pack slug <> "\", handle_call);"
    , "}"
    ]
  TextIO.writeFile (dir </> "android" </> (cPrefix <> "_native.c")) $ Text.unlines
    [ "#include <stdint.h>"
    , ""
    , "int64_t pudu_" <> Text.pack cPrefix <> "_version(void) { return 1; }"
    ]
  TextIO.writeFile (dir </> "android" </> (modName <> "Plugin.java")) $ Text.unlines
    [ "package org.pudu.plugin." <> Text.pack cPrefix <> ";"
    , ""
    , "import org.pudu.PuduPlugin;"
    , ""
    , "public final class " <> Text.pack modName <> "Plugin {"
    , "  static {"
    , "    PuduPlugin.register(\"" <> Text.pack slug <> "\", (activity, tag, method, payload) -> {"
    , "      PuduPlugin.emit(tag, true, \"android:\" + method + \":\" + payload);"
    , "    });"
    , "  }"
    , "}"
    ]
  TextIO.writeFile (dir </> "test" </> (modName <> "Test.pudu")) $ Text.unlines
    [ "module " <> Text.pack modName <> "Test"
    , ""
    , "import Std.Test as Test"
    , "import " <> Text.pack modName <> " as " <> Text.pack modName
    , ""
    , "fn main() -> Int {"
    , "  let callBytes = " <> Text.pack modName <> ".call(1u32, \"ping\", \"ok\").toArray()"
    , "  let viewBytes = " <> Text.pack modName <> ".createView(1u32).toArray()"
    , "  let checks = Test.suite(\"" <> Text.pack slug <> "\", &["
    , "    Test.that(\"call emits non-empty stream\", callBytes.length() > 0),"
    , "    Test.equals(\"createView emits 12 bytes\", &viewBytes.length(), &12)"
    , "  ])"
    , "  Test.report(&Test.run(&checks))"
    , "}"
    ]
  TextIO.writeFile (dir </> ".gitignore") $ Text.unlines
    [ ".pudu/"
    , "deps/"
    , "*.o"
    , "*.app/"
    , "*.apk"
    , ".DS_Store"
    ]
  TextIO.writeFile (dir </> "README.md") $ Text.unlines
    [ "# " <> Text.pack slug
    , ""
    , "Cross-platform Pudu Native plugin (iOS + Android)."
    , ""
    , "## Usage"
    , ""
    , "Add to your app's `pudu.toml`:"
    , ""
    , "```toml"
    , "[dependencies]"
    , Text.pack cPrefix <> " = \"../" <> Text.pack dir <> "/src\""
    , "```"
    , ""
    , "Verify:"
    , ""
    , "```bash"
    , "pudu check src/" <> Text.pack modName <> ".pudu"
    , "pudu test"
    , "```"
    ]
  TextIO.putStrLn ("Created native plugin package at " <> Text.pack dir <> "/")
  TextIO.putStrLn ("  Manifest    " <> Text.pack (dir </> "pudu.toml"))
  TextIO.putStrLn ("  Module      " <> Text.pack (dir </> "src" </> (modName <> ".pudu")))
  TextIO.putStrLn ("  iOS         " <> Text.pack (dir </> "ios" </> (modName <> "Plugin.m")))
  TextIO.putStrLn ("  Android     " <> Text.pack (dir </> "android" </> (modName <> "Plugin.java")))
  TextIO.putStrLn ("  Test        " <> Text.pack (dir </> "test" </> (modName <> "Test.pudu")))
  TextIO.putStrLn ("  Next        cd " <> Text.pack dir <> " && pudu test")
 where
  capitalize [] = []
  capitalize (c : cs) = toUpper c : cs
runPluginCommand _ = do
  hPutStrLn stderr "usage: pudu plugin init <name>"
  exitFailure
