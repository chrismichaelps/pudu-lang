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
  ) where

import Control.Exception (finally, mask)
import Control.Monad (void)
import qualified Data.ByteString.Char8 as ByteString
import Data.Char (isAsciiLower, isAsciiUpper, isDigit)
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
import Pudu.Backend.Toolchain.Android (androidTools, compileApkWithRelease)
import Pudu.Backend.Toolchain.Assets (assetFiles, stageAssets)
import Pudu.Backend.Toolchain.Cache (nativeKey, restoreNative, storeNative)
import Pudu.Backend.Toolchain.HostSources (iosHostSources)
import Pudu.Backend.Toolchain.Library (LibraryProducts (..), LibraryRequest (..), appleTools, compileLibrary, invoke)
import Pudu.Backend.Toolchain.Process (ToolchainFailure (..), problemText, timeoutSeconds, tryIO)
import Pudu.Backend.Toolchain.Release (ReleaseConfig (..), entitlementsPlist, iosIconPlistEntries, iosSigningOptions, stageIosIcon)
import System.Directory (copyFile, createDirectory, doesFileExist, findExecutable, removeDirectoryRecursive)
import System.FilePath (takeDirectory, takeFileName, (</>))
import System.IO.Error (isAlreadyExistsError)
import System.IO.Temp (createTempDirectory)

data AppRequest = AppRequest
  { appSource :: !Text
  , appOutput :: !FilePath
  , appTarget :: !NativeTarget
  , appExports :: ![Text]
  , appName :: !Text
  , appIdentifier :: !Text
  , appAssets :: !(Maybe FilePath)
  -- ^ The program's asset directory, packaged under the same relative names.
  , appRelease :: !ReleaseConfig
  -- ^ Store-release metadata: app icon and Apple entitlements.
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
hostFrameworks = ["UIKit", "Foundation", "CoreGraphics", "QuartzCore", "ImageIO"]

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
            fmap (, []) <$> compileApkWithRelease found (appSource request) (appExports request) (appName request) (appRelease request) (appOutput request)
              ((, files) <$> appAssets request)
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
          let rel = appRelease request
          hasIcon <- case releaseIcon rel of
            Nothing -> pure False
            Just iconPath -> do
              ok <- doesFileExist iconPath
              if ok then stageIosIcon iconPath bundle >> pure True else pure False
          ByteString.writeFile (bundle </> "Info.plist") (Encoding.encodeUtf8 (infoPlistWithIcon (appName request) (appIdentifier request) hasIcon))
          mapM_ (\assets -> stageAssets assets files (bundle </> "assets")) (appAssets request))
        case prepared of
          Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
          Right () -> do
            hostBuilt <- compileIosHostObject clang root sdk directory hostObject seconds
            case hostBuilt of
              Left failure -> pure (Left failure)
              Right hostWarnings -> do
                linked <- invoke clang
                  (["-target", Text.unpack (appleTriple sdk), "-isysroot", root, "-fobjc-arc", "-O2", hostObject, library]
                    <> map Text.unpack (libraryLinks products)
                    <> concat [["-framework", framework] | framework <- hostFrameworks]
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

{-| Compiles the embedded Objective-C iOS host once per compiler/SDK/target
    combination and reuses the cached `.o` across every subsequent app build. -}
compileIosHostObject :: FilePath -> FilePath -> AppleSdk -> FilePath -> FilePath -> Int -> IO (Either ToolchainFailure Text)
compileIosHostObject clang root sdk directory hostObject seconds = do
  let compileArgs = ["-c", "-target", Text.unpack (appleTriple sdk), "-isysroot", root, "-fobjc-arc", "-O2"]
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

{-| The property list of a simulator application named `name` with
    `identifier`, its text escaped for XML. -}
infoPlist :: Text -> Text -> Text
infoPlist name identifier = infoPlistWithIcon name identifier False

infoPlistWithIcon :: Text -> Text -> Bool -> Text
infoPlistWithIcon name identifier hasIcon = Text.unlines $
  [ "<?xml version=\"1.0\" encoding=\"UTF-8\"?>"
  , "<plist version=\"1.0\"><dict>"
  , entry "CFBundleIdentifier" identifier
  , entry "CFBundleExecutable" name
  , entry "CFBundleName" name
  , entry "CFBundlePackageType" "APPL"
  , entry "CFBundleVersion" "1"
  , entry "CFBundleShortVersionString" "1.0"
  , entry "MinimumOSVersion" minimumSystem
  , "<key>CFBundleSupportedPlatforms</key><array><string>iPhoneSimulator</string></array>"
  , "<key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>"
  , "<key>UILaunchScreen</key><dict/>"
  , "<key>CADisableMinimumFrameDurationOnPhone</key><true/>"
  ] <> iosIconPlistEntries hasIcon <> ["</dict></plist>"]
 where
  entry key value = "<key>" <> key <> "</key><string>" <> escaped value <> "</string>"
  escaped = Text.concatMap $ \c -> case c of
    '&' -> "&amp;"
    '<' -> "&lt;"
    '>' -> "&gt;"
    '"' -> "&quot;"
    '\'' -> "&apos;"
    _ -> Text.singleton c
