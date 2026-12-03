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
  , bundleIdentifier
  , compileApp
  , infoPlist
  , infoPlistWith
  , privacyManifest
  ) where

import Control.Exception (finally, mask)
import Control.Monad (void)
import qualified Data.ByteString.Char8 as ByteString
import Data.Char (isAsciiLower, isAsciiUpper, isDigit)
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
import Pudu.Backend.Toolchain.Android (androidTools, compileApkWith)
import Pudu.Backend.Identity (Identity (..))
import Pudu.Backend.Permissions (Permission, androidEntries, appleFlags, appleFrameworks, appleUsageKeys)
import Pudu.Backend.Toolchain.Assets (assetFiles, stageAssets)
import Pudu.Backend.Toolchain.Cache (nativeKey, restoreNative, storeNative)
import Pudu.Backend.Toolchain.HostSources (iosHostSources)
import Pudu.Backend.Toolchain.Library (LibraryProducts (..), LibraryRequest (..), appleTools, compileLibrary, invoke)
import Pudu.Backend.Toolchain.Process (ToolchainFailure (..), problemText, timeoutSeconds, tryIO)
import Pudu.Backend.Toolchain.Release (ReleaseConfig (..), entitlementsPlist, iosIconPlistEntries, iosSigningOptions, stageIosIcon)
import System.Directory (copyFile, createDirectory, doesFileExist, findExecutable, removeDirectoryRecursive)
import System.FilePath (takeDirectory, takeFileName, (</>))
import System.IO.Error (isAlreadyExistsError)
import Pudu.Compiler.Manifest (AppConfig (..), defaultAppConfig)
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

{-| The application at the output path, answering the tools' warnings and the
    platform ledger's findings that let the build proceed. A device
    application needs a signing identity and is not built yet. -}
compileApp :: AppRequest -> IO (Either ToolchainFailure (Text, [Finding]))
compileApp request = case nativeTargetPlatform (appTarget request) of
  ApplePlatform sdk | appleSdkName sdk == simulatorSdk -> buildBundle request sdk
  AndroidPlatform -> do
    tools <- androidTools (nativeTargetName (appTarget request)) True
    case tools of
      Left failure -> pure (Left failure)
      Right found -> do
        listed <- assetsOf request
        case listed of
          Left failure -> pure (Left failure)
          Right files ->
            fmap (, []) <$> compileApkWith found (appSource request) (appExports request) (appName request)
              (appIdentity request) (androidEntries (appPermissions request)) (appConfig request) (appRelease request)
              (appOutput request) ((, files) <$> appAssets request)
  _ -> pure (Left (ToolchainTargetUnbuilt (nativeTargetName (appTarget request) <> " applications, which need a signing identity,")))

buildBundle :: AppRequest -> AppleSdk -> IO (Either ToolchainFailure (Text, [Finding]))
buildBundle request sdk = do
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
  assemble seconds root clang codesign directory = do
    let library = directory </> "libprogram.a"
        hostObject = directory </> "pudu_ios_host.o"
        bundle = directory </> (name <> ".app")
    built <- compileLibrary LibraryRequest
      { librarySource = appSource request
      , libraryOutput = library
      , libraryTarget = appTarget request
      , libraryExports = appExports request
      }
    case built of
      Left failure -> pure (Left failure)
      Right products -> assetsOf request >>= either (pure . Left) (\files -> do
        prepared <- tryIO (do
          createDirectory bundle
          hasIcon <- case releaseIcon (appRelease request) of
            Nothing -> pure False
            Just iconPath -> do
              present <- doesFileExist iconPath
              if present then stageIosIcon iconPath bundle >> pure True else pure False
          ByteString.writeFile (bundle </> "Info.plist") (Encoding.encodeUtf8 (infoPlistWith (appName request) (appIdentity request) (appleUsageKeys (appPermissions request)) (appConfig request) hasIcon))
          ByteString.writeFile (bundle </> "PrivacyInfo.xcprivacy") (Encoding.encodeUtf8 privacyManifest)
          ByteString.writeFile (directory </> "entitlements.xcent") (Encoding.encodeUtf8 (simulatedEntitlements (identityIdentifier (appIdentity request))))
          mapM_ (\assets -> stageAssets assets files (bundle </> "assets")) (appAssets request))
        case prepared of
          Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
          Right () -> do
            hostBuilt <- compileIosHostObject clang root sdk (map Text.unpack (appleFlags (appPermissions request))) directory hostObject seconds
            -- The simulator reads an application's entitlements from its
            -- executable, as XML and as DER; derq writes the DER form.
            encoded <- either (pure . Left) (\w -> fmap (const w) <$> invoke "/usr/bin/derq"
              ["query", "-f", "xml", "-i", directory </> "entitlements.xcent", "-o", directory </> "entitlements.der", "--raw"] seconds) hostBuilt
            case encoded of
              Left failure -> pure (Left failure)
              Right hostWarnings -> do
                linked <- invoke clang
                  (["-target", Text.unpack (appleTriple sdk), "-isysroot", root, "-fobjc-arc", "-O2", hostObject, library]
                    <> map Text.unpack (libraryLinks products)
                    <> concat [["-framework", framework] | framework <- hostFrameworks <> map Text.unpack (appleFrameworks (appPermissions request))]
                    <> concat [["-Xlinker", flag] | flag <- ["-sectcreate", "__TEXT", "__entitlements", directory </> "entitlements.xcent"]]
                    <> concat [["-Xlinker", flag] | flag <- ["-sectcreate", "__TEXT", "__ents_der", directory </> "entitlements.der"]]
                    <> ["-o", bundle </> name])
                  seconds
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
                signed <- either (pure . Left) (\warnings -> fmap (const warnings) <$> invoke codesign (["--force", "--sign", signIdentity] <> entArgs <> [bundle]) seconds) linked
                case signed of
                  Left failure -> pure (Left failure)
                  Right warnings -> do
                    published <- tryIO (publish bundle output)
                    pure $ case published of
                      Left problem
                        | isAlreadyExistsError problem -> Left (ToolchainPublishFailed ("application output already exists: " <> Text.pack output))
                        | otherwise -> Left (ToolchainPublishFailed (problemText problem))
                      Right () ->
                        Right (Text.strip (Text.unlines (filter (not . Text.null) [libraryWarnings products, hostWarnings, warnings])), libraryFindings products))

{-| Compiles the embedded Objective-C iOS host once per compiler, SDK, target
    and set of permission `defines`, which switch on each declared
    permission's host code, and reuses the cached `.o` across every
    subsequent app build with the same set. -}
compileIosHostObject :: FilePath -> FilePath -> AppleSdk -> [String] -> FilePath -> FilePath -> Int -> IO (Either ToolchainFailure Text)
compileIosHostObject clang root sdk defines directory hostObject seconds = do
  let compileArgs = ["-c", "-target", Text.unpack (appleTriple sdk), "-isysroot", root, "-fobjc-arc", "-O2"] <> defines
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
  , "<key>UILaunchScreen</key><dict/>"
  , "<key>CADisableMinimumFrameDurationOnPhone</key><true/>"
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
