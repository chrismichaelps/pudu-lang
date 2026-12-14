{-# LANGUAGE CApiFFI #-}
{-# LANGUAGE CPP #-}

{-| @Pudu.Backend.Toolchain.App — a signed simulator application: the
    program's static library linked with the embedded iOS host into a bundle.

    Everything is built in a temporary directory beside the output and the
    finished bundle is published by rename, so the output path never holds a
    partial application.
-}
module Pudu.Backend.Toolchain.App
  ( AppRequest (..)
  , BuildPhase (..)
  , bundleIdentifier
  , compileApp
  , compileAppWith
  , infoPlist
  , infoPlistWith
  , privacyManifest
  ) where

import Control.Exception (finally, mask)
import Control.Monad (void)
import qualified Data.ByteString.Char8 as ByteString
import Data.Char (isAsciiLower, isAsciiUpper, isDigit)
import Data.List (isInfixOf, sort)
import Data.Maybe (fromMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding
#if defined(darwin_HOST_OS)
import Foreign.C.Error (throwErrnoIfMinus1_)
import Foreign.C.String (CString)
import Foreign.C.Types (CInt (..), CUInt (..))
import qualified GHC.Foreign as Foreign
import GHC.IO.Encoding (getFileSystemEncoding)
#endif
import Pudu.Backend.Ledger (Finding, appleLedger, ledgerDeployment, renderRelease)
import Pudu.Backend.Target (AppleSdk (..), NativeTarget (..), TargetPlatform (..))
import Pudu.Backend.Toolchain.Android (androidTools, compileApkWithNative)
import Pudu.Backend.Identity (Identity (..))
import Pudu.Backend.Permissions (Permission, androidEntries, appleFlags, appleFrameworks, appleUsageKeys)
import Pudu.Backend.Toolchain.Assets (assetFiles, stageAssets)
import Pudu.Backend.Toolchain.Cache (nativeKey, restoreNative, storeNative)
import Pudu.Backend.Toolchain.HostSources (iosHostSources)
import Pudu.Backend.Toolchain.Library (LibraryProducts (..), LibraryRequest (..), appleTools, compileLibrary)
import Pudu.Backend.Toolchain.Process (ToolchainFailure (..), invoke, problemText, timeoutSeconds, tryIO)
import Pudu.Backend.Toolchain.Release (ReleaseConfig (..), entitlementsPlist, iosIconPlistEntries, iosSigningOptions, stageIosIcon)
import System.Directory (copyFile, createDirectory, doesDirectoryExist, doesFileExist, findExecutable, getFileSize, listDirectory, removeDirectoryRecursive)
import System.FilePath (takeBaseName, takeDirectory, takeExtension, takeFileName, (</>))
import System.IO.Error (isAlreadyExistsError)
import Pudu.Compiler.Manifest (AppConfig (..), NativePluginConfig (..), defaultAppConfig)
import System.IO.Temp (createTempDirectory)

data AppRequest = AppRequest
  { appSource :: !Text
  , appOutput :: !FilePath
  , appTarget :: !NativeTarget
  , appExports :: ![Text]
  , appName :: !Text
  , appAssets :: !(Maybe FilePath)
  -- ^ The program's asset directory, packaged under the same relative names.
  , appConfig :: !AppConfig
  -- ^ Declarative application metadata from `pudu.toml` `[app]`.
  , appRelease :: !ReleaseConfig
  -- ^ Store-release metadata: app icon and Apple entitlements.
  , appIdentity :: !Identity
  -- ^ What the application is called, its identifier, version and build, and the schemes it opens.
  , appPermissions :: ![Permission]
  -- ^ The declared permissions, each written into the platform's declarations.
  , appNative :: !NativePluginConfig
  -- ^ Native plugin sources, frameworks, and exported C symbols from `pudu.toml`.
  }
  deriving stock (Eq, Show)

{-| The SDK whose applications run without a signing identity. -}
simulatorSdk :: Text
simulatorSdk = "iphonesimulator"

{-| The oldest system the application runs on; it matches the targets' triples. -}
minimumSystem :: Text
minimumSystem = renderRelease (ledgerDeployment appleLedger)

{-| The prefix of an identifier derived from a program's name. -}
identifierPrefix :: Text
identifierPrefix = "org.pudu."

{-| The frameworks the iOS host links. -}
hostFrameworks :: [String]
hostFrameworks =
  [ "UIKit", "Foundation", "CoreGraphics", "QuartzCore", "ImageIO", "CoreText", "Security", "Photos"
  , "PhotosUI", "UniformTypeIdentifiers", "Network", "LocalAuthentication", "UserNotifications", "SafariServices", "AVFoundation", "CoreMotion"
  , "WebKit", "CoreMedia", "ContactsUI", "Contacts", "StoreKit", "EventKit", "EventKitUI", "MessageUI"
  , "MapKit", "AuthenticationServices", "CoreTelephony", "BackgroundTasks", "CoreLocation", "Speech", "CoreBluetooth", "AudioToolbox" ]

{-| Live build stage events reported during application assembly. -}
data BuildPhase
  = PhaseStart !Text
  | PhaseDone !(Maybe Text)
  | PhaseFail !(Maybe Text)
  deriving stock (Eq, Show)

{-| The application at the output path, answering the tools' warnings and the
    platform ledger's findings that let the build proceed. A device
    application needs a signing identity and is not built yet. -}
compileApp :: AppRequest -> IO (Either ToolchainFailure (Text, [Finding]))
compileApp = compileAppWith (const (pure ()))

compileAppWith :: (BuildPhase -> IO ()) -> AppRequest -> IO (Either ToolchainFailure (Text, [Finding]))
compileAppWith onPhase request = case nativeTargetPlatform (appTarget request) of
  ApplePlatform sdk | appleSdkName sdk == simulatorSdk -> buildBundle onPhase request sdk
  AndroidPlatform -> do
    onPhase (PhaseStart "Compile Android native APK")
    tools <- androidTools (nativeTargetName (appTarget request)) True
    case tools of
      Left failure -> onPhase (PhaseFail Nothing) >> pure (Left failure)
      Right found -> do
        listed <- assetsOf request
        case listed of
          Left failure -> onPhase (PhaseFail Nothing) >> pure (Left failure)
          Right files -> do
            res <- fmap (, []) <$> compileApkWithNative found (appSource request) (appExports request) (appName request)
              (appIdentity request) (androidEntries (appPermissions request)) (appConfig request) (appRelease request)
              (appNative request) (appOutput request) ((, files) <$> appAssets request)
            case res of
              Left _ -> onPhase (PhaseFail Nothing)
              Right _ -> onPhase (PhaseDone Nothing)
            pure res
  _ -> pure (Left (ToolchainTargetUnbuilt (nativeTargetName (appTarget request) <> " applications, which need a signing identity,")))

buildBundle :: (BuildPhase -> IO ()) -> AppRequest -> AppleSdk -> IO (Either ToolchainFailure (Text, [Finding]))
buildBundle onPhase request sdk = do
  seconds <- timeoutSeconds
  tools <- appleTools target sdk seconds
  signer <- findExecutable "codesign"
  case (tools, signer) of
    (Left failure, _) -> pure (Left failure)
    (Right _, Nothing) -> pure (Left (ToolchainSdkMissing target "codesign"))
    (Right (root, clang, _, _), Just codesign) -> mask $ \restore -> do
      created <- tryIO (createTempDirectory (takeDirectory output) (takeFileName output <> ".pudu-tmp"))
      case created of
        Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
        Right directory ->
          restore (assemble seconds root clang codesign directory)
            `finally` void (tryIO (removeDirectoryRecursive directory))
 where
  target = nativeTargetName (appTarget request)
  output = appOutput request
  name = Text.unpack (appName request)
  fmtSize bytes
    | bytes >= 1048576 =
        Text.pack (show (fromIntegral (round (fromIntegral bytes / 104857.6 :: Double) :: Int) / 10 :: Double)) <> " MB"
    | bytes >= 1024 =
        Text.pack (show (fromIntegral (round (fromIntegral bytes / 102.4 :: Double) :: Int) / 10 :: Double)) <> " KB"
    | otherwise = Text.pack (show bytes) <> " B"
  fileSizeText path = either (const Nothing) (Just . fmtSize) <$> tryIO (getFileSize path)
  assemble seconds root clang codesign directory = do
    let library = directory </> "libprogram.a"
        hostObject = directory </> "pudu_ios_host.o"
        bundle = directory </> (name <> ".app")
    onPhase (PhaseStart "Compile C11 & runtime -> libprogram.a")
    built <- compileLibrary LibraryRequest
      { librarySource = appSource request
      , libraryOutput = library
      , libraryTarget = appTarget request
      , libraryExports = appExports request
      }
    case built of
      Left failure -> onPhase (PhaseFail Nothing) >> pure (Left failure)
      Right products -> do
        libSz <- fileSizeText library
        onPhase (PhaseDone libSz)
        assetsOf request >>= either (pure . Left) (\files -> do
          onPhase (PhaseStart "Stage bundle, Info.plist & app icons")
          prepared <- tryIO (do
            createDirectory bundle
            hasIcon <- case releaseIcon (appRelease request) of
              Nothing -> pure False
              Just iconPath -> do
                present <- doesFileExist iconPath
                if present then stageIosIcon iconPath bundle >> pure True else pure False
            plistExtras <- readXmlFragments (nativeIosPlistFragments (appNative request))
            entExtras <- readXmlFragments (nativeIosEntitlementsFragments (appNative request))
            let basePlist = infoPlistWith (appName request) (appIdentity request) (appleUsageKeys (appPermissions request)) (appConfig request) hasIcon
                finalPlist = mergePlistFragments basePlist plistExtras
                baseSimEnt = simulatedEntitlements (identityIdentifier (appIdentity request))
                finalSimEnt = mergePlistFragments baseSimEnt entExtras
            ByteString.writeFile (bundle </> "Info.plist") (Encoding.encodeUtf8 finalPlist)
            ByteString.writeFile (bundle </> "PrivacyInfo.xcprivacy") (Encoding.encodeUtf8 privacyManifest)
            ByteString.writeFile (directory </> "entitlements.xcent") (Encoding.encodeUtf8 finalSimEnt)
            mapM_ (\assets -> stageAssets assets files (bundle </> "assets")) (appAssets request))
          case prepared of
            Left problem -> onPhase (PhaseFail Nothing) >> pure (Left (ToolchainPublishFailed (problemText problem)))
            Right () -> do
              onPhase (PhaseDone Nothing)
              onPhase (PhaseStart "Compile iOS host & link Mach-O")
              hostBuilt <- compileIosHostObject clang root sdk (map Text.unpack (appleFlags (appPermissions request))) directory hostObject seconds
              pluginsBuilt <- either (pure . Left) (\w -> fmap (\(objs, pw) -> (objs, Text.strip (Text.unlines (filter (not . Text.null) [w, pw])))) <$> compileIosPluginObjects clang root sdk (nativeIosSources (appNative request)) (nativeIosSwift (appNative request)) directory seconds) hostBuilt
              xcResolved <- either (pure . Left) (\(objs, w) -> fmap (\xcFlags -> (objs, xcFlags, w)) <$> resolveIosXcframeworks sdk (nativeIosXcframeworks (appNative request)) (nativeIosLibs (appNative request))) pluginsBuilt
              -- The simulator reads an application's entitlements from its
              -- executable, as XML and as DER; derq writes the DER form.
              encoded <- either (pure . Left) (\(objs, xcFlags, w) -> fmap (const (objs, xcFlags, w)) <$> invoke "/usr/bin/derq"
                ["query", "-f", "xml", "-i", directory </> "entitlements.xcent", "-o", directory </> "entitlements.der", "--raw"] seconds) xcResolved
              case encoded of
                Left failure -> onPhase (PhaseFail Nothing) >> pure (Left failure)
                Right (pluginObjects, xcLinkFlags, hostWarnings) -> do
                  let nativeCfg = appNative request
                      pluginSymFlags =
                        (if null pluginObjects then [] else
                          [ "-Wl,-u,_pudu_plugin_register", "-Wl,-u,_pudu_plugin_emit"
                          , "-Wl,-u,_pudu_plugin_view_controller", "-Wl,-u,_pudu_plugin_on_open_url"
                          , "-Wl,-u,_pudu_plugin_on_lifecycle", "-Wl,-u,_pudu_plugin_on_push_token"
                          , "-Wl,-u,_pudu_plugin_register_view" ])
                        <> ["-Wl,-u,_" <> Text.unpack sym | sym <- nativeIosSymbols nativeCfg]
                      extraFrameworks = map Text.unpack (nativeIosFrameworks nativeCfg)
                  linked <- invoke clang
                    (["-target", Text.unpack (appleTriple sdk), "-isysroot", root, "-fobjc-arc", "-Os", "-Wl,-dead_strip", "-Wl,-dead_strip_dylibs", "-Wl,-S"
                      , "-Wl,-u,_pudu_ui_apply", "-Wl,-u,_pudu_ui_wait", "-Wl,-u,_pudu_ui_event_detail"
                      , "-Wl,-u,_pudu_ui_event_word_count", "-Wl,-u,_pudu_ui_event_word", "-Wl,-u,_pudu_ui_event_text"]
                      <> pluginSymFlags
                      <> [hostObject] <> pluginObjects <> [library]
                      <> xcLinkFlags
                      <> map Text.unpack (libraryLinks products)
                      <> concat [["-framework", framework] | framework <- hostFrameworks <> map Text.unpack (appleFrameworks (appPermissions request)) <> extraFrameworks]
                      <> concat [["-Xlinker", flag] | flag <- ["-sectcreate", "__TEXT", "__entitlements", directory </> "entitlements.xcent"]]
                      <> concat [["-Xlinker", flag] | flag <- ["-sectcreate", "__TEXT", "__ents_der", directory </> "entitlements.der"]]
                      <> ["-o", bundle </> name])
                    seconds
                  case linked of
                    Left failure -> onPhase (PhaseFail Nothing) >> pure (Left failure)
                    Right linkWarnings -> do
                      onPhase (PhaseDone Nothing)
                      onPhase (PhaseStart "Strip, codesign & publish .app")
                      (signIdentity, maybeProfile) <- iosSigningOptions
                      let entPath = directory </> "app.entitlements"
                      entArgs <- case entitlementsPlist (appRelease request) of
                        Nothing -> pure []
                        Just xml -> do
                          ByteString.writeFile entPath (Encoding.encodeUtf8 xml)
                          pure ["--entitlements", entPath]
                      case maybeProfile of
                        Just profPath -> do
                          ok <- doesFileExist profPath
                          if ok then copyFile profPath (bundle </> "embedded.mobileprovision") else pure ()
                        Nothing -> pure ()
                      stripTool <- findExecutable "strip"
                      case stripTool of
                        Just st -> void (tryIO (invoke st ["-x", bundle </> name] seconds))
                        Nothing -> pure ()
                      binSz <- fileSizeText (bundle </> name)
                      signed <- fmap (const linkWarnings) <$> invoke codesign (["--force", "--sign", signIdentity] <> entArgs <> [bundle]) seconds
                      case signed of
                        Left failure -> onPhase (PhaseFail Nothing) >> pure (Left failure)
                        Right warnings -> do
                          published <- tryIO (publish bundle output)
                          case published of
                            Left problem -> do
                              onPhase (PhaseFail Nothing)
                              pure $ Left $
                                if isAlreadyExistsError problem
                                  then ToolchainPublishFailed ("application output already exists: " <> Text.pack output)
                                  else ToolchainPublishFailed (problemText problem)
                            Right () -> do
                              onPhase (PhaseDone (fmap ("Mach-O " <>) binSz))
                              pure (Right (Text.strip (Text.unlines (filter (not . Text.null) [libraryWarnings products, hostWarnings, warnings])), libraryFindings products)))

{-| Compiles the embedded Objective-C iOS host once per compiler, SDK, target
    and set of permission `defines`, which switch on each declared
    permission's host code, and reuses the cached `.o` across every
    subsequent app build with the same set. -}
compileIosHostObject :: FilePath -> FilePath -> AppleSdk -> [String] -> FilePath -> FilePath -> Int -> IO (Either ToolchainFailure Text)
compileIosHostObject clang root sdk defines directory hostObject seconds = do
  let compileArgs = ["-c", "-target", Text.unpack (appleTriple sdk), "-isysroot", root, "-fobjc-arc", "-Os", "-ffunction-sections", "-fdata-sections"] <> defines
      hostSource = Text.intercalate "\0" [Text.pack file <> "\n" <> Text.pack src | (file, src) <- iosHostSources]
  key <- nativeKey clang ("ios-host-obj" : compileArgs) hostSource
  cached <- maybe (pure Nothing) (`restoreNative` hostObject) key
  case cached of
    Just warnings -> pure (Right warnings)
    Nothing -> do
      let hostDir = directory </> "ios-host-src"
          hostFile = hostDir </> "pudu_ios_host.m"
      staged <- tryIO $ do
        createDirectory hostDir
        mapM_ (\(file, src) -> ByteString.writeFile (hostDir </> file) (ByteString.pack src)) iosHostSources
        ByteString.writeFile (hostDir </> "pudu_program.h") "int pudu_program_run(int argc, char **argv);\n"
      case staged of
        Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
        Right () -> do
          compiled <- invoke clang (compileArgs <> ["-I", hostDir, hostFile, "-o", hostObject]) seconds
          case compiled of
            Left failure -> pure (Left failure)
            Right warnings -> do
              maybe (pure ()) (\k -> storeNative k hostObject warnings) key
              pure (Right warnings)

{-| Public versioned header staged into the include path of third-party iOS
    native plugins (`PUDU_PLUGIN_API_VERSION 1`). -}
iosPluginHeader :: ByteString.ByteString
iosPluginHeader = ByteString.unlines
  [ "#ifndef PUDU_PLUGIN_H"
  , "#define PUDU_PLUGIN_H"
  , "#include <stdint.h>"
  , "#define PUDU_PLUGIN_API_VERSION 1"
  , "#ifdef __cplusplus"
  , "extern \"C\" {"
  , "#endif"
  , "typedef void (*pudu_plugin_handler)(uint32_t tag, const char *method, const char *payload);"
  , "typedef int (*pudu_plugin_url_hook)(const char *url);"
  , "typedef void (*pudu_plugin_lifecycle_hook)(int state);"
  , "typedef void (*pudu_plugin_push_token_hook)(const uint8_t *bytes, uint32_t length);"
  , "typedef void *(*pudu_view_make_fn)(const char *initial_props);"
  , "typedef void (*pudu_view_update_fn)(void *view, const char *key, const char *value);"
  , "typedef void (*pudu_view_destroy_fn)(void *view);"
  , "void pudu_plugin_register(const char *name, pudu_plugin_handler handler);"
  , "void pudu_plugin_emit(uint32_t tag, int ok, const char *payload);"
  , "void *pudu_plugin_view_controller(void);"
  , "void pudu_plugin_on_open_url(pudu_plugin_url_hook hook);"
  , "void pudu_plugin_on_lifecycle(pudu_plugin_lifecycle_hook hook);"
  , "void pudu_plugin_on_push_token(pudu_plugin_push_token_hook hook);"
  , "void pudu_plugin_register_view(const char *type_name, pudu_view_make_fn make_fn, pudu_view_update_fn update_fn, pudu_view_destroy_fn destroy_fn);"
  , "#ifdef __cplusplus"
  , "}"
  , "#endif"
  , "#endif"
  ]

{-| Reads and concatenates XML fragments declared by native plugins. -}
readXmlFragments :: [FilePath] -> IO [Text]
readXmlFragments [] = pure []
readXmlFragments (p : ps) = do
  present <- doesFileExist p
  rest <- readXmlFragments ps
  if not present
    then pure rest
    else do
      bytes <- ByteString.readFile p
      pure (Encoding.decodeUtf8Lenient bytes : rest)

{-| Injects raw XML `<key>/<value>` fragments before `</dict>\n</plist>`. -}
mergePlistFragments :: Text -> [Text] -> Text
mergePlistFragments base [] = base
mergePlistFragments base fragments =
  let joined = Text.unlines (filter (not . Text.null) (map Text.strip fragments))
   in case Text.breakOnEnd "</dict>" base of
        (prefix, suffix) | not (Text.null prefix) ->
          Text.dropEnd (Text.length "</dict>") prefix <> joined <> "\n</dict>" <> suffix
        _ -> base

{-| Hashes all `.h` header files in the same directory as a plugin source so
    header edits automatically invalidate the cached `.o`. -}
siblingHeadersFingerprint :: FilePath -> IO Text
siblingHeadersFingerprint srcPath = do
  let dir = takeDirectory srcPath
  entries <- either (const []) id <$> tryIO (listDirectory dir)
  let headers = sort [dir </> e | e <- entries, takeExtension e == ".h"]
  parts <- traverse (\h -> do
    raw <- tryIO (ByteString.readFile h)
    pure $ case raw of
      Left _ -> Text.empty
      Right b -> Text.pack (takeFileName h) <> "\n" <> Encoding.decodeUtf8Lenient b) headers
  pure (Text.intercalate "\0" parts)

{-| Compiles custom ObjC/C (`[native.ios].sources`) and Swift (`[native.ios].swift`)
    plugin files into cached `.o` files with `pudu_plugin.h` on the include path. -}
compileIosPluginObjects :: FilePath -> FilePath -> AppleSdk -> [FilePath] -> [FilePath] -> FilePath -> Int -> IO (Either ToolchainFailure ([FilePath], Text))
compileIosPluginObjects _ _ _ [] [] _ _ = pure (Right ([], Text.empty))
compileIosPluginObjects clang root sdk sources swiftSources directory seconds = do
  let pluginIncDir = directory </> "plugin-include"
      compileArgs = ["-c", "-target", Text.unpack (appleTriple sdk), "-isysroot", root, "-fobjc-arc", "-Os", "-ffunction-sections", "-fdata-sections"]
  staged <- tryIO $ do
    createDirectory pluginIncDir
    ByteString.writeFile (pluginIncDir </> "pudu_plugin.h") iosPluginHeader
  case staged of
    Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
    Right () -> do
      cRes <- goC pluginIncDir compileArgs (zip [0 :: Int ..] sources) [] Text.empty
      case cRes of
        Left err -> pure (Left err)
        Right (cObjs, cWarn) ->
          if null swiftSources
            then pure (Right (cObjs, cWarn))
            else do
              sRes <- compileIosSwiftObjects root sdk pluginIncDir swiftSources directory seconds
              pure (fmap (\(sObjs, sWarn) -> (cObjs <> sObjs, joinW cWarn sWarn)) sRes)
 where
  goC _ _ [] acc warnings = pure (Right (reverse acc, warnings))
  goC incDir args ((idx, srcPath) : rest) acc warnings = do
    present <- doesFileExist srcPath
    if not present
      then pure (Left (ToolchainPublishFailed ("missing iOS native plugin source: " <> Text.pack srcPath)))
      else do
        raw <- tryIO (ByteString.readFile srcPath)
        case raw of
          Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
          Right bytes -> do
            hdrFp <- siblingHeadersFingerprint srcPath
            let objPath = directory </> ("pudu_ios_plugin_" <> show idx <> ".o")
                contentText = Encoding.decodeUtf8Lenient bytes
            key <- nativeKey clang ("ios-plugin-obj" : args) (Text.pack srcPath <> "\0" <> contentText <> "\0" <> hdrFp)
            cached <- maybe (pure Nothing) (`restoreNative` objPath) key
            case cached of
              Just w -> goC incDir args rest (objPath : acc) (joinW warnings w)
              Nothing -> do
                compiled <- invoke clang (args <> ["-I", incDir, "-I", takeDirectory srcPath, srcPath, "-o", objPath]) seconds
                case compiled of
                  Left failure -> pure (Left failure)
                  Right w -> do
                    maybe (pure ()) (\k -> storeNative k objPath w) key
                    goC incDir args rest (objPath : acc) (joinW warnings w)

  compileIosSwiftObjects sdkRoot targetSdk incDir swifts dir secs = do
    swiftTool <- findExecutable "swiftc"
    case swiftTool of
      Nothing -> pure (Left (ToolchainSdkMissing (appleSdkName targetSdk) "swiftc"))
      Just swiftc -> goS swiftc (zip [0 :: Int ..] swifts) [] Text.empty
   where
    sArgs = ["-c", "-Osize", "-parse-as-library", "-target", Text.unpack (appleTriple targetSdk), "-sdk", sdkRoot, "-import-objc-header", incDir </> "pudu_plugin.h"]
    goS _ [] acc warnings = pure (Right (reverse acc, warnings))
    goS swiftc ((idx, srcPath) : rest) acc warnings = do
      present <- doesFileExist srcPath
      if not present
        then pure (Left (ToolchainPublishFailed ("missing iOS Swift plugin source: " <> Text.pack srcPath)))
        else do
          raw <- tryIO (ByteString.readFile srcPath)
          case raw of
            Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
            Right bytes -> do
              let objPath = dir </> ("pudu_ios_swift_" <> show idx <> ".o")
                  contentText = Encoding.decodeUtf8Lenient bytes
              key <- nativeKey swiftc ("ios-swift-obj" : sArgs) (Text.pack srcPath <> "\0" <> contentText)
              cached <- maybe (pure Nothing) (`restoreNative` objPath) key
              case cached of
                Just w -> goS swiftc rest (objPath : acc) (joinW warnings w)
                Nothing -> do
                  compiled <- invoke swiftc (sArgs <> ["-module-name", "PuduPlugin" <> show idx, srcPath, "-o", objPath]) secs
                  case compiled of
                    Left failure -> pure (Left failure)
                    Right w -> do
                      maybe (pure ()) (\k -> storeNative k objPath w) key
                      goS swiftc rest (objPath : acc) (joinW warnings w)

  joinW a b = Text.strip (Text.unlines (filter (not . Text.null) [a, b]))

{-| Resolves prebuilt `.xcframework` slices matching the active Apple SDK/arch
    and validates prebuilt `.a` static libraries. -}
resolveIosXcframeworks :: AppleSdk -> [FilePath] -> [FilePath] -> IO (Either ToolchainFailure [String])
resolveIosXcframeworks sdk xcframeworks staticLibs = do
  xcFlags <- goXc xcframeworks []
  case xcFlags of
    Left err -> pure (Left err)
    Right flags -> goLib staticLibs flags
 where
  wantSim = appleSdkName sdk == simulatorSdk
  wantArch = if "x86_64" `Text.isInfixOf` appleTriple sdk then "x86_64" else "arm64"
  matchesSlice name =
    let isSimSlice = "simulator" `isInfixOf` name
     in isSimSlice == wantSim && wantArch `isInfixOf` name

  goXc [] acc = pure (Right acc)
  goXc (xc : rest) acc = do
    present <- doesDirectoryExist xc
    if not present
      then pure (Left (ToolchainPublishFailed ("missing iOS xcframework: " <> Text.pack xc)))
      else do
        entries <- sort <$> listDirectory xc
        let candidates = filter matchesSlice entries
        case candidates of
          [] -> pure (Left (ToolchainPublishFailed ("no matching slice in xcframework: " <> Text.pack xc)))
          slice : _ -> do
            let sliceDir = xc </> slice
            sliceEntries <- sort <$> listDirectory sliceDir
            let fwDirs = [e | e <- sliceEntries, takeExtension e == ".framework"]
                aFiles = [sliceDir </> e | e <- sliceEntries, takeExtension e == ".a"]
                sliceFlags = case fwDirs of
                  fw : _ -> ["-F", sliceDir, "-framework", takeBaseName fw]
                  [] -> aFiles
            goXc rest (acc <> sliceFlags)

  goLib [] acc = pure (Right acc)
  goLib (libPath : rest) acc = do
    present <- doesFileExist libPath
    if not present
      then pure (Left (ToolchainPublishFailed ("missing iOS static library: " <> Text.pack libPath)))
      else goLib rest (acc <> [libPath])

{-| The entitlements a simulator application carries, embedded in its
    executable as XML and as DER, as a device build carries them in its
    signature; an ad-hoc signature cannot carry them, since the platform
    refuses to launch an ad-hoc application claiming an identifier. It holds
    only a keychain group of the application's own, without which the
    simulator's keychain refuses the application's secure storage; claiming an
    application identifier as well changes how the platform opens the
    application's own links. The team
    prefix is a placeholder; the simulator does not check it. -}
simulatedEntitlements :: Text -> Text
simulatedEntitlements identifier = Text.unlines
  [ "<?xml version=\"1.0\" encoding=\"UTF-8\"?>"
  , "<plist version=\"1.0\"><dict>"
  , "<key>keychain-access-groups</key><array><string>" <> prefixed <> "</string></array>"
  , "</dict></plist>"
  ]
 where
  prefixed = "SIMULATOR." <> identifier

{-| The program's assets, checked; none when it has no asset directory. -}
assetsOf :: AppRequest -> IO (Either ToolchainFailure [FilePath])
assetsOf request = case appAssets request of
  Nothing -> pure (Right [])
  Just directory -> either (Left . ToolchainAssetRefused) Right <$> assetFiles directory

{-| Publish without replacing any existing directory entry, even if another
    build reaches the same output between staging and publication. -}
publish :: FilePath -> FilePath -> IO ()
#if defined(darwin_HOST_OS)
publish bundle output = do
  encoding <- getFileSystemEncoding
  Foreign.withCString encoding bundle $ \from ->
    Foreign.withCString encoding output $ \to ->
      throwErrnoIfMinus1_ "renamex_np" (renameExclusive from to renameExcl)

foreign import capi unsafe "stdio.h renamex_np"
  renameExclusive :: CString -> CString -> CUInt -> IO CInt

foreign import capi "stdio.h value RENAME_EXCL"
  renameExcl :: CUInt
#else
publish _ _ = ioError (userError "publishing an iOS application requires macOS")
#endif

{-| The bundle identifier derived from a program's name: the prefix, then the
    name with every character outside ASCII letters, digits, `-` and `.`
    replaced by `-`. -}
bundleIdentifier :: Text -> Text
bundleIdentifier name = identifierPrefix <> Text.map kept name
 where
  kept c
    | isAsciiLower c || isAsciiUpper c || isDigit c || c == '-' || c == '.' = c
    | otherwise = '-'

{-| The one window scene of an application and the host class that runs it. -}
sceneManifest :: Text
sceneManifest = Text.concat
  [ "<key>UIApplicationSceneManifest</key><dict><key>UIApplicationSupportsMultipleScenes</key><false/>"
  , "<key>UISceneConfigurations</key><dict><key>UIWindowSceneSessionRoleApplication</key><array><dict>"
  , "<key>UISceneConfigurationName</key><string>Default</string>"
  , "<key>UISceneDelegateClassName</key><string>PuduSceneDelegate</string>"
  , "</dict></array></dict></dict>"
  ]

{-| The property list of a simulator application whose executable is `name`,
    with its `identity` and the permission `usage` keys with their reasons,
    over the default packaging settings, its text escaped for XML. -}
infoPlist :: Text -> Identity -> [(Text, Text)] -> Text
infoPlist name identity usage = infoPlistWith name identity usage defaultAppConfig False

{-| The property list of an application with its `identity`, the permission
    `usage` keys with their reasons, its `[app]` packaging settings
    (orientations, and usage descriptions the permission table leaves out)
    and, when `hasIcon`, the staged application icon. -}
infoPlistWith :: Text -> Identity -> [(Text, Text)] -> AppConfig -> Bool -> Text
infoPlistWith name identity usage cfg hasIcon = Text.unlines $
  [ "<?xml version=\"1.0\" encoding=\"UTF-8\"?>"
  , "<plist version=\"1.0\"><dict>"
  , entry "CFBundleIdentifier" (identityIdentifier identity)
  , entry "CFBundleExecutable" name
  , entry "CFBundleName" name
  , entry "CFBundleDisplayName" (identityName identity)
  , entry "CFBundlePackageType" "APPL"
  , entry "CFBundleVersion" (Text.pack (show (identityBuild identity)))
  , entry "CFBundleShortVersionString" (identityVersion identity)
  , entry "MinimumOSVersion" minimumSystem
  , "<key>CFBundleSupportedPlatforms</key><array><string>iPhoneSimulator</string></array>"
  , "<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>"
  , if hasIcon
      then "<key>UILaunchScreen</key><dict><key>UIImageName</key><string>LaunchIcon</string><key>UIImageRespectsSafeAreaInsets</key><true/></dict>"
      else "<key>UILaunchScreen</key><dict/>"
  , "<key>CADisableMinimumFrameDurationOnPhone</key><true/>"
  , sceneManifest
  ]
  <> [entry key reason | (key, reason) <- usage]
  <> [line | line <- usageEntries (appConfigPermissions cfg) (appConfigUsageDescriptions cfg), not (any (\(key, _) -> ("<key>" <> key <> "</key>") `Text.isPrefixOf` line) usage)]
  <> [ "<key>CFBundleURLTypes</key><array><dict><key>CFBundleURLName</key><string>" <> escaped (identityIdentifier identity)
         <> "</string><key>CFBundleURLSchemes</key><array>" <> Text.concat ["<string>" <> escaped scheme <> "</string>" | scheme <- identitySchemes identity]
         <> "</array></dict></array>"
     | not (null (identitySchemes identity)) ]
  <> orientationEntries (appConfigOrientation cfg)
  <> iosIconPlistEntries hasIcon
  <> ["</dict></plist>"]
 where
  entry key value = "<key>" <> key <> "</key><string>" <> escaped value <> "</string>"
  orientationEntries orient = case orient of
    Just "portrait" -> ["<key>UISupportedInterfaceOrientations</key><array><string>UIInterfaceOrientationPortrait</string></array>"]
    Just "landscape" -> ["<key>UISupportedInterfaceOrientations</key><array><string>UIInterfaceOrientationLandscapeLeft</string><string>UIInterfaceOrientationLandscapeRight</string></array>"]
    Just "all" -> ["<key>UISupportedInterfaceOrientations</key><array><string>UIInterfaceOrientationPortrait</string><string>UIInterfaceOrientationLandscapeLeft</string><string>UIInterfaceOrientationLandscapeRight</string><string>UIInterfaceOrientationPortraitUpsideDown</string></array>"]
    _ -> []
  usageEntries perms custom =
    [ entry plistKey (fromMaybe fallback (lookup usageKey custom))
    | (perm, usageKey, plistKey, fallback) <-
        [ ("camera", "camera-usage", "NSCameraUsageDescription", "This app uses the camera.")
        , ("location", "location-usage", "NSLocationWhenInUseUsageDescription", "This app uses your location.")
        , ("biometrics", "biometrics-usage", "NSFaceIDUsageDescription", "This app uses biometrics to authenticate you.")
        , ("photos", "photos-usage", "NSPhotoLibraryUsageDescription", "This app accesses your photo library.")
        , ("microphone", "microphone-usage", "NSMicrophoneUsageDescription", "This app uses the microphone.")
        ]
    , perm `elem` perms || any ((== usageKey) . fst) custom
    ]
  escaped = Text.concatMap $ \c -> case c of
    '&' -> "&amp;"
    '<' -> "&lt;"
    '>' -> "&gt;"
    '"' -> "&quot;"
    '\'' -> "&apos;"
    _ -> Text.singleton c

{-| Apple privacy manifest declaring required-reason APIs used by the iOS host. -}
privacyManifest :: Text
privacyManifest = Text.unlines
  [ "<?xml version=\"1.0\" encoding=\"UTF-8\"?>"
  , "<plist version=\"1.0\"><dict>"
  , "<key>NSPrivacyTracking</key><false/>"
  , "<key>NSPrivacyTrackingDomains</key><array/>"
  , "<key>NSPrivacyCollectedDataTypes</key><array/>"
  , "<key>NSPrivacyAccessedAPITypes</key><array>"
  , "<dict><key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategoryUserDefaults</string><key>NSPrivacyAccessedAPITypeReasons</key><array><string>CA92.1</string></array></dict>"
  , "<dict><key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategoryFileTimestamp</string><key>NSPrivacyAccessedAPITypeReasons</key><array><string>C617.1</string></array></dict>"
  , "<dict><key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategorySystemBootTime</string><key>NSPrivacyAccessedAPITypeReasons</key><array><string>35F9.1</string></array></dict>"
  , "</array></dict></plist>"
  ]
