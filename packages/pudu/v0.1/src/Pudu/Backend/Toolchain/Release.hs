{-| @Pudu.Backend.Toolchain.Release — store-release packaging helpers: app icons,
    Apple entitlements, iOS distribution signing/provisioning, and Android
    release keystore configuration. -}
module Pudu.Backend.Toolchain.Release
  ( ReleaseConfig (..)
  , defaultReleaseConfig
  , entitlementsPlist
  , iosIconPlistEntries
  , iosSigningOptions
  , stageIosIcon
  , stageAndroidIcon
  , androidKeystoreOptions
  ) where

import Control.Monad (void)
import Data.Maybe (fromMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Backend.Toolchain.Process (runTool, tryIO)
import System.Directory (copyFile, createDirectoryIfMissing, doesFileExist, findExecutable)
import System.Environment (lookupEnv)
import System.FilePath ((</>))

{-| Store-release metadata declared under `[app]` in `pudu.toml`. -}
data ReleaseConfig = ReleaseConfig
  { releaseIcon :: !(Maybe FilePath)
  , releaseAssociatedDomains :: ![Text]
  , releasePushEnv :: !(Maybe Text)
  , releaseSignInWithApple :: !Bool
  }
  deriving stock (Eq, Show)

defaultReleaseConfig :: ReleaseConfig
defaultReleaseConfig = ReleaseConfig Nothing [] Nothing False

{-| Apple `.entitlements` property list when at least one capability is declared. -}
entitlementsPlist :: ReleaseConfig -> Maybe Text
entitlementsPlist cfg
  | null entries = Nothing
  | otherwise = Just (Text.unlines (header <> entries <> ["</dict></plist>"]))
 where
  header = ["<?xml version=\"1.0\" encoding=\"UTF-8\"?>", "<plist version=\"1.0\"><dict>"]
  entries = pushEntries <> domainEntries <> appleSignInEntries
  pushEntries = case releasePushEnv cfg of
    Nothing -> []
    Just envName -> ["<key>aps-environment</key><string>" <> escaped envName <> "</string>"]
  domainEntries
    | null (releaseAssociatedDomains cfg) = []
    | otherwise =
        [ "<key>com.apple.developer.associated-domains</key><array>"
            <> Text.concat ["<string>" <> escaped d <> "</string>" | d <- releaseAssociatedDomains cfg]
            <> "</array>"
        ]
  appleSignInEntries
    | releaseSignInWithApple cfg =
        ["<key>com.apple.developer.applesignin</key><array><string>Default</string></array>"]
    | otherwise = []

{-| `CFBundleIcons` entries for `Info.plist` when an app icon is staged. -}
iosIconPlistEntries :: Bool -> [Text]
iosIconPlistEntries False = []
iosIconPlistEntries True =
  [ "<key>CFBundleIcons</key><dict><key>CFBundlePrimaryIcon</key><dict><key>CFBundleIconFiles</key>"
      <> "<array><string>AppIcon60x60</string></array></dict></dict>"
  ]

{-| Reads iOS signing identity (`PUDU_IOS_SIGN_IDENTITY`, defaulting to ad-hoc `-`)
    and optional provisioning profile path (`PUDU_IOS_PROVISIONING_PROFILE`). -}
iosSigningOptions :: IO (String, Maybe FilePath)
iosSigningOptions = do
  rawIdentity <- lookupEnv "PUDU_IOS_SIGN_IDENTITY"
  rawProfile <- lookupEnv "PUDU_IOS_PROVISIONING_PROFILE"
  let identity = case rawIdentity of
        Just s | not (null s) -> s
        _ -> "-"
      profile = case rawProfile of
        Just p | not (null p) -> Just p
        _ -> Nothing
  pure (identity, profile)

{-| Stages an icon PNG into the iOS bundle at 2x (120px) and 3x (180px),
    plus LaunchIcon assets for `UILaunchScreen`, resizing with `sips` when
    available and falling back to a direct copy. -}
stageIosIcon :: FilePath -> FilePath -> IO ()
stageIosIcon iconPath bundle = do
  present <- doesFileExist iconPath
  if not present then pure () else do
    sips <- findExecutable "sips"
    let targets =
          [ (bundle </> "AppIcon60x60@2x.png", "120")
          , (bundle </> "AppIcon60x60@3x.png", "180")
          , (bundle </> "AppIcon76x76@2x~ipad.png", "152")
          , (bundle </> "LaunchIcon.png", "160")
          , (bundle </> "LaunchIcon@2x.png", "240")
          , (bundle </> "LaunchIcon@3x.png", "360")
          ]
    case sips of
      Just tool ->
        mapM_ (\(dest, px) -> do
          void (tryIO (runTool tool ["-z", px, px, iconPath, "--out", dest] 30))
          ok <- doesFileExist dest
          if not ok then copyFile iconPath dest else pure ()) targets
      Nothing ->
        mapM_ (\(dest, _) -> copyFile iconPath dest) targets

{-| Stages an icon PNG into `res/mipmap-xxxhdpi/ic_launcher.png` under `directory`. -}
stageAndroidIcon :: FilePath -> FilePath -> IO FilePath
stageAndroidIcon iconPath directory = do
  let mipmapDir = directory </> "res" </> "mipmap-xxxhdpi"
      dest = mipmapDir </> "ic_launcher.png"
  createDirectoryIfMissing True mipmapDir
  copyFile iconPath dest
  pure dest

{-| Reads optional Android release keystore settings from environment variables:
    `PUDU_ANDROID_KEYSTORE`, `PUDU_ANDROID_KEY_ALIAS` (default `release`),
    and `PUDU_ANDROID_KEY_PASS` (default empty). -}
androidKeystoreOptions :: IO (Maybe (FilePath, String, String))
androidKeystoreOptions = do
  rawStore <- lookupEnv "PUDU_ANDROID_KEYSTORE"
  case rawStore of
    Just store | not (null store) -> do
      alias <- fromMaybe "release" <$> lookupEnv "PUDU_ANDROID_KEY_ALIAS"
      pass <- fromMaybe "" <$> lookupEnv "PUDU_ANDROID_KEY_PASS"
      pure (Just (store, alias, pass))
    _ -> pure Nothing

escaped :: Text -> Text
escaped = Text.concatMap $ \c -> case c of
  '&' -> "&amp;"
  '<' -> "&lt;"
  '>' -> "&gt;"
  '"' -> "&quot;"
  '\'' -> "&apos;"
  _ -> Text.singleton c
