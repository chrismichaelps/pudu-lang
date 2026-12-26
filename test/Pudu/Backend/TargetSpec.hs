{-| @Test.Backend.TargetSpec — mobile target selection, SDK diagnostics, and
    the entry and architecture of real Apple SDK products. -}
module Pudu.Backend.TargetSpec (backendTargetProperties) where

import Pudu.Backend.Identity (defaultIdentity)
import Control.Exception (bracket)
import qualified Data.ByteString.Char8 as Char8
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Backend.Emit (EmittedUnit (..), EntryForm (..), emitUnit)
import Pudu.Backend.Target (NativeTarget, TargetRefusal (..), nativeTargetNamed, nativeTargetNames, targetRefusals)
import Pudu.Backend.Toolchain (ToolchainFailure (..))
import Pudu.Backend.Toolchain.Android (packageLinkFlags, packageManifest)
import Pudu.Backend.Toolchain.HostSources (androidJavaSources, sqliteSourceMarker, sysSourceMarker)
import Pudu.Backend.Toolchain.Library (LibraryProducts (..), LibraryRequest (..), compileLibrary)
import Pudu.Compiler.Frame (lowerFrames)
import Pudu.Compiler.Lower (LowerResult (..), lowerProgram, programNativeModules)
import Pudu.Compiler.Program (compileProgram, programDiagnostics, programSources)
import Pudu.Version (versionText)
import System.Directory (findExecutable, getPermissions, listDirectory, setOwnerExecutable, setPermissions)
import System.Environment (lookupEnv, setEnv, unsetEnv)
import System.Exit (ExitCode (..))
import System.FilePath (takeBaseName, (</>))
import System.Info (arch, os)
import System.IO.Temp (withSystemTempDirectory)
import System.Process (readProcessWithExitCode)
import System.Timeout (timeout)
import Test.QuickCheck (Property, conjoin, counterexample, once, property, (===))

backendTargetProperties :: [(String, IO Property)]
backendTargetProperties =
  [ ("mobile targets select library paths and refuse escapes", pure (once targetPaths))
  , ("mobile entry emits a host function and refuses desktop runtime parts", once <$> entryForms)
  , ("mobile SDK discovery diagnoses absence without publishing", once <$> sdkFailures)
  , ("mobile TLS requests each target provider before publishing", once <$> missingTlsProvider)
  , ("mobile Apple SDK builds export only the host entry on both slices", once <$> appleArchives)
  , ("mobile libraries carry the shims their program selects and no other", once <$> shimArchives)
  , ("Android components the manifest names are packaged and closed to other applications", pure (once androidComponents))
  , ("Android release packages are neither debuggable nor marked for self-tests", pure (once androidTestBuilds))
  ]

{-| A component the system starts by name fails only on a device when its
    class is not packaged, so each one named here must have its source. -}
androidComponents :: Property
androidComponents = conjoin
  [ counterexample "the alarm, region, job and file components are declared"
      (declared === ["PuduAlarm", "PuduFence", "PuduJob", "PuduFiles"])
  , conjoin [counterexample (Text.unpack name) (property (name `elem` packaged)) | name <- declared]
  , conjoin [counterexample (Text.unpack part) (property ("android:exported=\"false\"" `Text.isInfixOf` part)) | part <- components]
  , counterexample "only the system may start a job"
      (property (any ("android.permission.BIND_JOB_SERVICE" `Text.isInfixOf`) (filter ("PuduJob" `Text.isInfixOf`) components)))
  ]
 where
  manifest = packageManifest False "Counter" (defaultIdentity "Counter" "org.pudu.Counter") []
  components =
    [ Text.takeWhile (/= '>') part
    | part <- drop 1 (Text.splitOn "<" manifest)
    , any (`Text.isPrefixOf` part) ["receiver ", "service ", "provider "]
    ]
  declared = [Text.takeWhile (/= '"') (snd (Text.breakOnEnd "android:name=\"org.pudu." part)) | part <- components]
  packaged = [Text.pack (takeBaseName file) | (file, _) <- androidJavaSources]

androidTestBuilds :: Property
androidTestBuilds = conjoin
  [ counterexample "a release package links without --debug-mode" (packageLinkFlags False === [])
  , counterexample "a test build links with --debug-mode" (packageLinkFlags True === ["--debug-mode"])
  , counterexample "a release manifest has no self-test marker" (property (not (marker `Text.isInfixOf` release)))
  , counterexample "a test build manifest has exactly one marker" (Text.count marker test === 1)
  , counterexample "the marker sits inside the application element"
      (property (marker `Text.isInfixOf` fst (Text.breakOn "</application>" test)))
  , counterexample "both name the program" (property (all ("org.pudu.counter" `Text.isInfixOf`) [release, test]))
  ]
 where
  marker = "android:name=\"org.pudu.selftest\""
  release = packageManifest False "Counter" (defaultIdentity "Counter" "org.pudu.Counter") []
  test = packageManifest True "Counter" (defaultIdentity "Counter" "org.pudu.Counter") []

targetPaths :: Property
targetPaths = withTarget "ios-simulator-arm64" $ \ios ->
  withTarget "android-arm64" $ \android ->
    conjoin
      [ nativeTargetNames === ["android-arm64", "android-x86_64", "ios-arm64", "ios-simulator-arm64"]
      , nativeTargetNamed "linux-musl-x86_64" === Nothing
      , nativeTargetNamed "ios" === Nothing
      , targetRefusals ios Set.empty (unversioned ["c", "sqlite3", framework, bundled]) === []
      , map refusedConstruct (targetRefusals ios Set.empty [("sqlite3", Just "../../external")]) === [label "sqlite3"]
      , refused ios [outside, outside, traversal] === [label outside, label traversal]
      , refused android ["sqlite3", framework, bundled] === [label framework, label bundled]
      ]
 where
  framework = "/System/Library/Frameworks/Foo.framework/Foo"
  bundled = "@rpath/Foo.framework/Foo"
  outside = "/tmp/libfoo.dylib"
  traversal = "@executable_path/../../libfoo.dylib"
  label library = "the foreign library \"" <> library <> "\""
  unversioned = map (, Nothing)
  refused target = map refusedConstruct . targetRefusals target Set.empty . unversioned

withTarget :: Text -> (NativeTarget -> Property) -> Property
withTarget name test = maybe (counterexample ("missing target " <> show name) False) test (nativeTargetNamed name)

entryForms :: IO Property
entryForms = withSystemTempDirectory "pudu-mobile-entry" $ \root -> do
  let path = root </> "Main.pudu"
  TextIO.writeFile path "module Main\n\nfn main() -> Int {\n  print(\"hello\")\n  0\n}"
  mobile <- emitFile EmbeddedEntry path
  desktop <- emitFile ExecutableEntry path
  TextIO.writeFile path "module Main\n\nfn main() -> Int {\n  print(show(runProgram(\"/bin/sh\", [], \"\")))\n  0\n}"
  child <- emitFile EmbeddedEntry path
  pure $ withTarget "ios-simulator-arm64" $ \target -> case (mobile, desktop, child) of
    (Right library, Right executable, Right children) ->
      conjoin
        [ Text.isInfixOf "int pudu_program_run(" (emittedSource library) === True
        , Text.isInfixOf "int main(" (emittedSource library) === False
        , Text.isInfixOf "int main(" (emittedSource executable) === True
        , targetRefusals target (emittedParts library) (emittedLibraries library) === []
        , map refusedConstruct (targetRefusals target (emittedParts children) (emittedLibraries children)) === ["child programs"]
        ]
    other -> counterexample (show other) False

emitFile :: EntryForm -> FilePath -> IO (Either String EmittedUnit)
emitFile form path = do
  program <- compileProgram path
  pure $ case programNativeModules program of
    Nothing -> Left (show (programDiagnostics program))
    Just modules -> case lowerProgram "main" modules of
      LowerRefused refusals -> Left (show refusals)
      Lowered core ->
        either (Left . show) Right (lowerFrames core >>= emitUnit form versionText (programSources program))

sdkFailures :: IO Property
sdkFailures = withSystemTempDirectory "pudu-mobile-sdk" $ \root ->
  case nativeTargetNamed "ios-simulator-arm64" of
    Nothing -> pure (property False)
    Just target -> do
      let fake = root </> "fake-xcrun"
          request = LibraryRequest "" (root </> "libMain.a") target []
      TextIO.writeFile fake "#!/bin/sh\nprintf 'SDK is absent\\n' >&2\nexit 1\n"
      permissions <- getPermissions fake
      setPermissions fake (setOwnerExecutable True permissions)
      missing <- withEnvironment "PATH" (Just root) $
        withEnvironment "PUDU_XCRUN" Nothing (compileLibrary request)
      rejected <- withEnvironment "PUDU_XCRUN" (Just fake) (compileLibrary request)
      collision <- compileLibrary request{libraryOutput = root </> "pudu_program.h"}
      timedOut <- if os == "mingw32"
        then pure (property True)
        else do
          TextIO.writeFile fake "#!/bin/sh\n/bin/sleep 30 &\nprintf '/some/sdk\\n'\n"
          result <- withEnvironment "PUDU_XCRUN" (Just fake) $
            withEnvironment "PUDU_CC_TIMEOUT" (Just "1") (timeout 5000000 (compileLibrary request))
          pure $ case result of
            Just (Left (ToolchainSdkMissing name detail)) ->
              conjoin [name === "ios-simulator-arm64", Text.isInfixOf "did not answer in time" detail === True]
            other -> counterexample (show other) False
      files <- listDirectory root
      pure $ conjoin
        [ missing === Left (ToolchainSdkMissing "ios-simulator-arm64" "xcrun")
        , case rejected of
            Left (ToolchainSdkMissing name detail) ->
              conjoin [name === "ios-simulator-arm64", Text.isInfixOf "SDK is absent" detail === True]
            other -> counterexample (show other) False
        , case collision of
            Left (ToolchainPublishFailed _) -> property True
            other -> counterexample (show other) False
        , timedOut
        , files === ["fake-xcrun"]
        ]

missingTlsProvider :: IO Property
missingTlsProvider = withSystemTempDirectory "pudu-mobile-tls" $ \root ->
  case (nativeTargetNamed "ios-simulator-arm64", nativeTargetNamed "android-arm64") of
    (Just apple, Just android) -> do
      let sourcePath = root </> "Main.pudu"
      TextIO.writeFile sourcePath (Text.unlines
        [ "module Main", "fn main() -> Int {"
        , "  print(show(tlsConnectWithin(\"127.0.0.1\", 1, 0)))"
        , "  0", "}" ])
      emitted <- emitFile EmbeddedEntry sourcePath
      case emitted of
        Left failure -> pure (counterexample failure False)
        Right unit -> do
          let output = root </> "libMain.a"
              refusals target = map refusedConstruct (targetRefusals target (emittedParts unit) (emittedLibraries unit))
          appleBuild <- withEnvironment "PUDU_IOS_OPENSSL_PREFIX" Nothing $
            compileLibrary (LibraryRequest (emittedSource unit) output apple [])
          androidBuild <- withEnvironment "PUDU_ANDROID_OPENSSL_PREFIX" Nothing $
            compileLibrary (LibraryRequest (emittedSource unit) output android [])
          files <- listDirectory root
          let missing name variable result = case result of
                Left (ToolchainSdkMissing actual detail) -> conjoin
                  [ actual === name, property (Text.isInfixOf variable detail) ]
                other -> counterexample (show other) False
          pure $ conjoin
            [ refusals apple === []
            , refusals android === []
            , files === ["Main.pudu"]
            , missing "ios-simulator-arm64" "PUDU_IOS_OPENSSL_PREFIX" appleBuild
            , missing "android-arm64" "PUDU_ANDROID_OPENSSL_PREFIX" androidBuild
            ]
    _ -> pure (counterexample "missing mobile targets" False)

appleArchives :: IO Property
appleArchives
  | os /= "darwin" || arch /= "aarch64" = pure (property True)
  | otherwise = do
      xcrun <- findExecutable "xcrun"
      case xcrun of
        Nothing -> pure (property True)
        Just executable -> conjoin <$> traverse (checkAppleArchive executable)
          [("ios-arm64", "iphoneos", "2"), ("ios-simulator-arm64", "iphonesimulator", "7")]

checkAppleArchive :: FilePath -> (Text, String, String) -> IO Property
checkAppleArchive xcrun (name, sdk, platform) = do
  (available, _, _) <- readProcessWithExitCode xcrun ["--sdk", sdk, "--show-sdk-path"] ""
  case (available, nativeTargetNamed name) of
    (ExitSuccess, Just target) -> withSystemTempDirectory "pudu-mobile-archive" $ \root -> do
      let path = root </> "Main.pudu"
          archive = root </> "libMain.a"
      TextIO.writeFile path "module Main\n\nfn main() -> Int {\n  print(\"hello\")\n  0\n}"
      emitted <- emitFile EmbeddedEntry path
      case emitted of
        Left problem -> pure (counterexample problem False)
        Right unit -> do
          built <- compileLibrary (LibraryRequest (emittedSource unit) archive target [])
          case built of
            Left problem -> pure (counterexample (show problem) False)
            Right products -> do
              header <- TextIO.readFile (libraryHeader products)
              (nmStatus, symbols, nmError) <- readProcessWithExitCode xcrun ["nm", "-gjU", archive] ""
              (otoolStatus, info, otoolError) <- readProcessWithExitCode xcrun ["otool", "-l", archive] ""
              pure $ conjoin
                [ libraryWarnings products === ""
                , Text.isInfixOf "int pudu_program_run(" header === True
                , counterexample nmError (nmStatus === ExitSuccess)
                , filter ("_" `Text.isPrefixOf`) (Text.lines (Text.pack symbols)) === ["_pudu_program_run"]
                , counterexample otoolError (otoolStatus === ExitSuccess)
                , counterexample info (any ((== ["platform", platform]) . words) (lines info) === True)
                ]
    _ -> putStrLn ("SKIP Apple archive: " <> sdk <> " SDK unavailable") >> pure (property True)

{-| Every target whose SDK is present builds a unit that selects each shim, and
    the archive lists the selected objects as members. -}
shimArchives :: IO Property
shimArchives = conjoin <$> traverse checkTarget nativeTargetNames
 where
  selections =
    [ ([], [])
    , ([sqliteSourceMarker], ["pudu_sqlite.o"])
    , ([sysSourceMarker], ["pudu_sys.o"])
    , ([sqliteSourceMarker, sysSourceMarker], ["pudu_sqlite.o", "pudu_sys.o"])
    ]
  checkTarget name = case nativeTargetNamed name of
    Nothing -> pure (counterexample ("missing target " <> show name) False)
    Just target -> conjoin <$> traverse (checkSelection name target) selections
  checkSelection name target (markers, expected) = withSystemTempDirectory "pudu-mobile-shims" $ \root -> do
    let archive = root </> "libMain.a"
        unit = Text.unlines (markers <> ["int pudu_program_run(void);", "int pudu_program_run(void) { return 0; }"])
    built <- compileLibrary (LibraryRequest unit archive target [])
    case built of
      Left (ToolchainSdkMissing _ _) -> do
        putStrLn ("SKIP shims: " <> Text.unpack name <> " SDK unavailable")
        pure (property True)
      Left problem -> pure (counterexample (show (name, problem)) False)
      Right products -> do
        contents <- Char8.readFile archive
        pure $ counterexample (Text.unpack name) $ conjoin
          [ libraryWarnings products === ""
          , [member | member <- ["pudu_sqlite.o", "pudu_sys.o"], Char8.pack member `Char8.isInfixOf` contents] === expected
          ]

withEnvironment :: String -> Maybe String -> IO a -> IO a
withEnvironment name value action =
  bracket (lookupEnv name) (set name) (const (set name value >> action))
 where
  set key = maybe (unsetEnv key) (setEnv key)
