{-# LANGUAGE TemplateHaskell #-}

{-| @Backend.Toolchain.HostSources — packaged platform translation units
    selected by the generated program. -}
module Pudu.Backend.Toolchain.HostSources
  ( androidHostSources, androidJavaSources, androidManifest, audioSourceMarker, desktopSourceMarker, iosHostSources
  , liveScreenSource, loaderSourceLines, sqliteSourceMarker, sqliteSources, stageSources, sysConstantLines, sysSourceMarker, sysSources, webviewSourceMarker, withHostSourceArguments ) where

import qualified Data.ByteString.Char8 as ByteString
import Data.Text (Text)
import qualified Data.Text as Text
import Language.Haskell.TH (runIO)
import Language.Haskell.TH.Syntax (addDependentFile, lift, makeRelativeToProject)
import System.Directory (createDirectoryIfMissing)
import System.FilePath ((</>), takeDirectory, takeExtension)
import System.IO.Temp (withSystemTempDirectory)

desktopSourceMarker :: Text
desktopSourceMarker = "/* pudu host source: desktop */"

webviewSourceMarker :: Text
webviewSourceMarker = "/* pudu host source: webview */"

audioSourceMarker :: Text
audioSourceMarker = "/* pudu host source: audio */"

sqliteSourceMarker :: Text
sqliteSourceMarker = "/* pudu host source: sqlite */"

sysSourceMarker :: Text
sysSourceMarker = "/* pudu host source: sys */"

{-| The packaged sources a unit's markers select, staged for a compile for
    the platform named by `system`. -}
withHostSourceArguments :: String -> Text -> ([String] -> IO a) -> IO a
withHostSourceArguments system source compile
  | null sources = compile []
  | otherwise = withSystemTempDirectory "pudu-host" $ \directory -> do
      stageSources directory sources
      compile
        (["-I", directory] <> ["-fobjc-arc" | apple, desktop || webview]
          <> [directory </> file | (file, _) <- sources, takeExtension file /= ".h"]
          <> concat [["-framework", framework] | framework <- frameworks])
 where
  desktop = desktopSourceMarker `Text.isInfixOf` source
  webview = webviewSourceMarker `Text.isInfixOf` source
  audio = audioSourceMarker `Text.isInfixOf` source
  apple = system == "darwin"
  sqlite = sqliteSourceMarker `Text.isInfixOf` source
  sys = sysSourceMarker `Text.isInfixOf` source
  -- The desktop, web view and audio hosts exist only on Apple platforms; the
  -- SQLite and systems shims are portable C.
  sources = (if apple && desktop then desktopSources else []) <> (if apple && webview then webviewSources else []) <> (if apple && audio then audioSources else [])
    <> (if sqlite then sqliteSources else []) <> (if sys then sysSources else [])
  frameworks = concat [["AppKit", "CoreGraphics"] | apple, desktop || webview] <> concat [["WebKit", "LocalAuthentication", "Security"] | apple, webview] <> ["AudioToolbox" | apple, audio]

{-| Packaged files written under `directory` at their own relative paths. -}
stageSources :: FilePath -> [(FilePath, String)] -> IO ()
stageSources directory = mapM_ $ \(file, contents) -> do
  createDirectoryIfMissing True (takeDirectory (directory </> file))
  ByteString.writeFile (directory </> file) (ByteString.pack contents)

desktopSources :: [(FilePath, String)]
desktopSources = $(do
  let files =
        [ "pudu_desktop.h", "pudu_desktop_host.h", "pudu_desktop.m"
        , "pudu_desktop_access.m", "pudu_desktop_menu.m", "pudu_desktop_window.m"
        ]
  paths <- traverse (makeRelativeToProject . ("cbits" </>)) files
  mapM_ addDependentFile paths
  contents <- runIO (traverse ByteString.readFile paths)
  lift (zip files (map ByteString.unpack contents)))

webviewSources :: [(FilePath, String)]
webviewSources = $(do
  let files =
        [ "pudu_webview.h", "pudu_webview_records.h", "pudu_webview_records.c", "pudu_webview_macos.h"
        , "pudu_webview_macos.m", "pudu_webview_macos_view.m", "pudu_webview_macos_window.m"
        , "pudu_webview_macos_os.m", "pudu_webview_macos_native.m"
        ]
  paths <- traverse (makeRelativeToProject . ("cbits" </>)) files
  mapM_ addDependentFile paths
  contents <- runIO (traverse ByteString.readFile paths)
  lift (zip files (map ByteString.unpack contents)))

{-| The SQLite binding the interpreter links, compiled into a native program
    whose foreign block names it. -}
sqliteSources :: [(FilePath, String)]
sqliteSources = $(do
  let files = ["pudu_sqlite.c", "pudu_loader.h"]
  paths <- traverse (makeRelativeToProject . ("cbits" </>)) files
  mapM_ addDependentFile paths
  contents <- runIO (traverse ByteString.readFile paths)
  lift (zip files (map ByteString.unpack contents)))

{-| The native systems shim the interpreter links, compiled into a native
    program whose foreign block names it. -}
sysSources :: [(FilePath, String)]
sysSources = $(do
  let files =
        [ "pudu_sys.c"
        , "sys/pudu_sys_abi.h"
        , "sys/pudu_sys_c23.h"
        , "sys/pudu_sys_constants.h"
        , "sys/pudu_sys_posix.h"
        , "sys/pudu_sys_platform.h"
        ]
  paths <- traverse (makeRelativeToProject . ("cbits" </>)) files
  mapM_ addDependentFile paths
  contents <- runIO (traverse ByteString.readFile paths)
  lift (zip files (map ByteString.unpack contents)))

loaderSourceLines :: [Text]
loaderSourceLines = map Text.pack $(do
  path <- makeRelativeToProject ("cbits" </> "pudu_loader.h")
  addDependentFile path
  contents <- runIO (ByteString.readFile path)
  lift (lines (ByteString.unpack contents)))

{-| The program of an application that draws for a live run. -}
liveScreenSource :: Text
liveScreenSource = Text.pack $(do
  path <- makeRelativeToProject ("cbits" </> "pudu_live_screen.c")
  addDependentFile path
  contents <- runIO (ByteString.readFile path)
  lift (ByteString.unpack contents))

{-| The constants header a generated unit carries itself. -}
sysConstantLines :: [Text]
sysConstantLines = map Text.pack $(do
  path <- makeRelativeToProject ("cbits" </> "sys" </> "pudu_sys_constants.h")
  addDependentFile path
  contents <- runIO (ByteString.readFile path)
  lift (lines (ByteString.unpack contents)))

{-| The iOS host and its private header, staged only for app builds. -}
iosHostSources :: [(FilePath, String)]
iosHostSources = $(do
  let files = ["pudu_ios_host.m", "pudu_ios_layout.h", "pudu_ios_theme.h", "pudu_ios_events.h", "pudu_ios_list.h", "pudu_ios_controls.h", "pudu_ios_material.h", "pudu_ios_stream.h", "pudu_ios_gesture.h", "pudu_ios_feedback.h", "pudu_ios_access.h", "pudu_ios_scene.h", "pudu_ios_motion.h", "pudu_ios_nodes.h", "pudu_ios_navigation.h", "pudu_ios_refresh.h", "pudu_ios_fetch.h", "pudu_ios_kinds.h", "pudu_ios_values.h", "pudu_ios_image.h", "pudu_ios_system.h", "pudu_ios_secure.h", "pudu_ios_essentials.h", "pudu_ios_platform.h", "pudu_ios_capability_test.h", "pudu_ios_tabs.h", "pudu_ios_permission.h", "pudu_ios_permission_location.h", "pudu_ios_storage.h", "pudu_ios_device.h", "pudu_ios_location.h", "pudu_ios_notify.h", "pudu_ios_media.h", "pudu_ios_web.h", "pudu_ios_pick.h", "pudu_ios_compose.h", "pudu_ios_scan.h", "pudu_ios_surface.h", "pudu_ios_extended.h", "pudu_ios_tools.h", "pudu_ios_hardware.h", "pudu_ios_commerce.h", "pudu_ios_wave6.h", "pudu_ios_services.h", "pudu_ios_plugin.h", "pudu_ios_window_scene.h"]
  paths <- traverse (makeRelativeToProject . ("cbits" </>)) files
  mapM_ addDependentFile paths
  contents <- runIO (traverse ByteString.readFile paths)
  lift (zip files (map ByteString.unpack contents)))

{-| The Android host: one translation unit and its private headers, staged
    only for application builds. -}
androidHostSources :: [(FilePath, String)]
androidHostSources = $(do
  let files = [ "pudu_android_host.c", "pudu_android_jni.h", "pudu_android_events.h", "pudu_android_theme.h"
              , "pudu_android_controls.h", "pudu_android_values.h", "pudu_android_list.h", "pudu_android_kinds.h"
              , "pudu_android_nodes.h", "pudu_android_capabilities.h", "pudu_android_routes.h", "pudu_android_services.h", "pudu_android_java.h" ]
  paths <- traverse (makeRelativeToProject . ("cbits" </>)) files
  mapM_ addDependentFile paths
  contents <- runIO (traverse ByteString.readFile paths)
  lift (zip files (map ByteString.unpack contents)))

{-| The Java side of the Android host, by file name under `org/pudu`. -}
androidJavaSources :: [(FilePath, String)]
androidJavaSources = $(do
  let files = [ "PuduActivity.java", "PuduBridge.java", "PuduListener.java", "PuduList.java", "PuduMenus.java", "PuduAccess.java"
              , "PuduGestures.java", "PuduMoment.java", "PuduPages.java", "PuduWell.java", "PuduTests.java", "PuduNavigator.java", "PuduChrome.java"
              , "PuduRefresh.java", "PuduFetch.java", "PuduImage.java", "PuduSystem.java", "PuduSecure.java", "PuduEssentials.java"
              , "PuduPlatform.java", "PuduPermission.java", "PuduTabs.java", "PuduStore.java", "PuduDevice.java", "PuduLocation.java"
              , "PuduNotify.java", "PuduAlarm.java", "PuduRefusal.java", "PuduLater.java", "PuduFence.java", "PuduJob.java", "PuduCapture.java"
              , "PuduAuth.java", "PuduMedia.java", "PuduWeb.java", "PuduPick.java"
              , "PuduCompose.java", "PuduFiles.java", "PuduScan.java", "PuduSurface.java", "PuduExtended.java"
              , "PuduTools.java", "PuduHardware.java", "PuduCommerce.java", "PuduWave6.java", "PuduServices.java", "PuduPlugin.java" ]
  paths <- traverse (makeRelativeToProject . (("android" </> "org" </> "pudu") </>)) files
  mapM_ addDependentFile paths
  contents <- runIO (traverse ByteString.readFile paths)
  lift (zip files (map ByteString.unpack contents)))

{-| The application manifest; the build fills in the package and label. -}
androidManifest :: String
androidManifest = $(do
  path <- makeRelativeToProject ("android" </> "AndroidManifest.xml")
  addDependentFile path
  contents <- runIO (ByteString.readFile path)
  lift (ByteString.unpack contents))

audioSources :: [(FilePath, String)]
audioSources = $(do
  let files = ["pudu_audio.h", "pudu_audio.c", "pudu_audio_stream.h", "pudu_audio_stream.c"]
  paths <- traverse (makeRelativeToProject . ("cbits" </>)) files
  mapM_ addDependentFile paths
  contents <- runIO (traverse ByteString.readFile paths)
  lift (zip files (map ByteString.unpack contents)))
