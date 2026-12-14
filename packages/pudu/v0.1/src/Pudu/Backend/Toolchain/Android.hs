{-| @Pudu.Backend.Toolchain.Android — Android builds through the NDK and the
    SDK's build tools, as ADR-0029 designed: a static library and header for a
    host project, or an application package holding the program linked with
    the embedded host as `libpudu_app.so`.

    Every step runs in a temporary directory beside the output and the result
    is published by rename, so the output path never holds a partial build.
    A missing NDK, platform or build tool is refused by name before any tool
    runs.
-}
module Pudu.Backend.Toolchain.Android
  ( AndroidTools (..)
  , androidAbi
  , androidTools
  , appLinkFilters
  , applicationPackage
  , compileAndroidLibrary
  , compileApk
  , compileApkWith
  , compileApkWithNative
  , packageLinkFlags
  , packageManifest
  , packageManifestWith
  ) where

import Control.Exception (finally, mask)
import Control.Monad (filterM, void)
import qualified Data.ByteString as ByteString
import qualified Data.ByteString.Char8 as Char8
import Data.Char (isAsciiLower, isAsciiUpper, isDigit)
import Data.List (intercalate, sort, sortOn)
import Data.Maybe (catMaybes, listToMaybe)
import Data.Ord (Down (..))
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding
import Pudu.Backend.Emit.Entry (embeddedHeader, embeddedHeaderName)
import Pudu.Backend.Runtime.Host.Compress (compressLibraryMarker)
import Pudu.Backend.Toolchain (compilerFlags)
import Pudu.Backend.Identity (Identity (..), defaultIdentity)
import Pudu.Backend.Toolchain.Assets (stageAssets)
import Pudu.Backend.Toolchain.Cache (nativeKey, restoreNative, storeNative)
import Pudu.Backend.Toolchain.HostSources (androidHostSources, androidJavaSources, androidManifest, sqliteSourceMarker, sqliteSources)
import Pudu.Backend.Toolchain.Process (ToolchainFailure (..), problemText, runTool, timeoutSeconds, tryIO)
import Pudu.Compiler.Manifest (AppConfig (..), NativePluginConfig (..), defaultAppConfig, emptyNativePluginConfig)
import Pudu.Backend.Toolchain.Release (ReleaseConfig (..), androidKeystoreOptions, defaultReleaseConfig, stageAndroidIcon)
import System.Directory (copyFile, createDirectoryIfMissing, doesDirectoryExist, doesFileExist, findExecutable, getHomeDirectory, listDirectory, makeAbsolute, removeDirectoryRecursive, renameFile, withCurrentDirectory)
import System.Environment (lookupEnv)
import System.FilePath (takeBaseName, takeDirectory, takeExtension, takeFileName, (</>))
import System.Info (os)
import System.IO.Temp (createTempDirectory)

{-| The oldest Android release a program runs on; it matches the triples. -}
minimumApi :: Int
minimumApi = 24

{-| The ABI directory and the NDK clang triple of an Android target. -}
androidAbi :: Text -> Maybe (String, String)
androidAbi name = case name of
  "android-arm64" -> Just ("arm64-v8a", "aarch64-linux-android" <> show minimumApi)
  "android-x86_64" -> Just ("x86_64", "x86_64-linux-android" <> show minimumApi)
  _ -> Nothing

{-| @Backend.Toolchain.AndroidTools — what an Android build reaches: the NDK's
    clang for the target's triple and its archiver, and for applications the
    platform jar and the build tools. -}
data AndroidTools = AndroidTools
  { toolClang :: !FilePath
  , toolArchiver :: !FilePath
  , toolAbi :: !String
  , toolSdk :: !(Maybe FilePath)
  }

{-| The newest version directory under a directory, by numeric components. -}
newest :: FilePath -> IO (Maybe FilePath)
newest directory = do
  present <- doesDirectoryExist directory
  if not present then pure Nothing else do
    entries <- listDirectory directory
    let number part = read ('0' : filter isDigit (Text.unpack part)) :: Integer
        ordered = sortOn (Down . map number . Text.splitOn "." . Text.pack) entries
    pure ((directory </>) <$> listToMaybe ordered)

{-| The NDK named by `ANDROID_NDK_HOME` or `ANDROID_NDK_ROOT`, else the newest
    under the SDK's `ndk` directory; the SDK named by `ANDROID_HOME` or
    `ANDROID_SDK_ROOT`, else the platform's usual place. -}
locate :: IO (Maybe FilePath, Maybe FilePath)
locate = do
  home <- getHomeDirectory
  named <- catMaybes <$> traverse lookupEnv ["ANDROID_HOME", "ANDROID_SDK_ROOT"]
  let usual = [home </> "Library" </> "Android" </> "sdk", home </> "Android" </> "Sdk"]
  sdks <- filterM doesDirectoryExist (filter (not . null) named <> usual)
  ndkNamed <- catMaybes <$> traverse lookupEnv ["ANDROID_NDK_HOME", "ANDROID_NDK_ROOT"]
  ndks <- filterM doesDirectoryExist (filter (not . null) ndkNamed)
  bundled <- traverse (newest . (</> "ndk")) (take 1 sdks)
  pure (listToMaybe (ndks <> catMaybes bundled), listToMaybe sdks)

{-| The tools a target needs, or the first one missing named. -}
androidTools :: Text -> Bool -> IO (Either ToolchainFailure AndroidTools)
androidTools name application = case androidAbi name of
  Nothing -> pure (Left (ToolchainTargetUnbuilt name))
  Just (abi, triple) -> do
    (ndk, sdk) <- locate
    case ndk of
      Nothing -> pure (Left (ToolchainSdkMissing name "ANDROID_NDK_HOME or ANDROID_NDK_ROOT naming an NDK directory, or an NDK under the Android SDK"))
      Just root -> do
        let bin = root </> "toolchains" </> "llvm" </> "prebuilt" </> hostTag </> "bin"
            clang = bin </> (triple <> "-clang")
            archiver = bin </> "llvm-ar"
        found <- traverse doesFileExist [clang, archiver]
        pure $ case (found, sdk) of
          ([True, True], _) | not application || sdk /= Nothing -> Right (AndroidTools clang archiver abi sdk)
          ([True, True], _) -> Left (ToolchainSdkMissing name "ANDROID_HOME naming an Android SDK with a platform and build tools")
          _ -> Left (ToolchainSdkMissing name (Text.pack clang))
 where
  hostTag = (if os == "darwin" then "darwin" else "linux") <> "-x86_64"

{-| The static library and its header, published by rename. -}
compileAndroidLibrary :: AndroidTools -> Text -> [Text] -> FilePath -> IO (Either ToolchainFailure ([Text], Text))
compileAndroidLibrary tools source exports output = staged output $ \directory -> do
  seconds <- timeoutSeconds
  devFast <- (== Just "1") <$> lookupEnv "PUDU_DEV_FAST"
  let optFlag = if devFast then "-O0" else "-Os"
      sourcePath = directory </> "program.c"
      objectPath = directory </> "program.o"
      sqlitePath = directory </> "pudu_sqlite.c"
      sqliteObject = directory </> "sqlite.o"
      engineObject = directory </> "sqlite3_engine.o"
      needsSqlite = sqliteSourceMarker `Text.isInfixOf` source
      archivePath = directory </> "program.a"
      headerPath = directory </> embeddedHeaderName
      links = ["-lz" | compressLibraryMarker `Text.isInfixOf` source]
      cFlags = compilerFlags <> [optFlag, "-ffunction-sections", "-fdata-sections", "-fPIC"]
      sqliteFlags = compilerFlags <> ["-Os", "-ffunction-sections", "-fdata-sections", "-fPIC"]
  sqliteAmalg <- if needsSqlite then findAndroidSqliteAmalgamation else pure Nothing
  let hasEngine = maybe False (const True) sqliteAmalg
      objects = objectPath : [sqliteObject | needsSqlite] <> [engineObject | hasEngine]
  ByteString.writeFile sourcePath (Encoding.encodeUtf8 source)
  if needsSqlite
    then mapM_ (\(f, c) -> Char8.writeFile (directory </> f) (Char8.pack c)) sqliteSources
    else pure ()
  progKey <- nativeKey (toolClang tools) ("android-prog-obj" : toolAbi tools : cFlags) source
  cachedProg <- maybe (pure Nothing) (`restoreNative` objectPath) progKey
  compiled <- case cachedProg of
    Just warnings -> pure (Right warnings)
    Nothing -> do
      res <- invoke (toolClang tools) (cFlags <> ["-c", sourcePath, "-o", objectPath]) seconds
      case res of
        Right w -> maybe (pure ()) (\k -> storeNative k objectPath w) progKey >> pure (Right w)
        Left err -> pure (Left err)
  sqliteCompiled <- if not needsSqlite
    then pure compiled
    else either (pure . Left) (\w -> fmap (joinWarnings w) <$> compileAndroidSqliteObject tools sqliteFlags directory sqlitePath sqliteObject seconds) compiled
  engineCompiled <- case (sqliteCompiled, sqliteAmalg) of
    (Right w, Just amalgPath) -> fmap (joinWarnings w) <$> compileAndroidSqliteEngine tools amalgPath engineObject seconds
    (other, _) -> pure other
  archived <- either (pure . Left) (\warnings -> fmap (const warnings) <$> invoke (toolArchiver tools) (["rcs", archivePath] <> objects) seconds) engineCompiled
  case archived of
    Left failure -> pure (Left failure)
    Right warnings -> do
      ByteString.writeFile headerPath (Encoding.encodeUtf8 (embeddedHeader links exports))
      renameFile archivePath output
      renameFile headerPath (takeDirectory output </> embeddedHeaderName)
      pure (Right (links, warnings))

compileAndroidSqliteObject :: AndroidTools -> [String] -> FilePath -> FilePath -> FilePath -> Int -> IO (Either ToolchainFailure Text)
compileAndroidSqliteObject tools flags directory sqlitePath sqliteObject seconds = do
  let sourceKey = Text.intercalate "\0" [Text.pack f <> "\n" <> Text.pack c | (f, c) <- sqliteSources]
  key <- nativeKey (toolClang tools) ("android-sqlite-obj" : toolAbi tools : flags) sourceKey
  cached <- maybe (pure Nothing) (`restoreNative` sqliteObject) key
  case cached of
    Just warnings -> pure (Right warnings)
    Nothing -> do
      compiled <- invoke (toolClang tools) (flags <> ["-I", directory, "-c", sqlitePath, "-o", sqliteObject]) seconds
      case compiled of
        Left failure -> pure (Left failure)
        Right warnings -> do
          maybe (pure ()) (\k -> storeNative k sqliteObject warnings) key
          pure (Right warnings)

findAndroidSqliteAmalgamation :: IO (Maybe FilePath)
findAndroidSqliteAmalgamation = do
  envPath <- lookupEnv "PUDU_ANDROID_SQLITE_C"
  home <- getHomeDirectory
  let candidates = catMaybes [envPath] <> [home </> ".cache" </> "pudu" </> "sqlite3" </> "sqlite3.c"]
  found <- filterM doesFileExist (filter (not . null) candidates)
  pure (listToMaybe found)

compileAndroidSqliteEngine :: AndroidTools -> FilePath -> FilePath -> Int -> IO (Either ToolchainFailure Text)
compileAndroidSqliteEngine tools amalgPath engineObject seconds = do
  let flags = ["-Os", "-fPIC", "-DSQLITE_THREADSAFE=1", "-DSQLITE_ENABLE_FTS5", "-DSQLITE_ENABLE_JSON1", "-DSQLITE_OMIT_LOAD_EXTENSION", "-Wno-everything"]
  key <- nativeKey (toolClang tools) ("android-sqlite3-engine" : toolAbi tools : flags) (Text.pack amalgPath)
  cached <- maybe (pure Nothing) (`restoreNative` engineObject) key
  case cached of
    Just warnings -> pure (Right warnings)
    Nothing -> do
      compiled <- invoke (toolClang tools) (flags <> ["-c", amalgPath, "-o", engineObject]) seconds
      case compiled of
        Left failure -> pure (Left failure)
        Right warnings -> do
          maybe (pure ()) (\k -> storeNative k engineObject warnings) key
          pure (Right warnings)

{-| An application package: the program linked with the host as the ABI's
    `libpudu_app.so`, the bridge classes dexed, the manifest linked against
    the platform, the library stored uncompressed and page-aligned, and the
    whole signed with a key made for this build. `assets` is the asset
    directory and its checked files, packaged for the asset manager. -}
compileApk :: AndroidTools -> Text -> [Text] -> Text -> FilePath -> Maybe (FilePath, [FilePath]) -> IO (Either ToolchainFailure Text)
compileApk tools source exports label = compileApkWith tools source exports label (defaultIdentity label ("org.pudu." <> packageName label)) [] defaultAppConfig defaultReleaseConfig

{-| `compileApk` with the application's `identity`, the manifest entries of its
    declared `permissions`, its `[app]` packaging settings, and its release
    settings: a launcher icon compiled into the package's resources when one
    is declared, and the store keystore named by the environment used for
    signing in place of the build key. -}
compileApkWith :: AndroidTools -> Text -> [Text] -> Text -> Identity -> [Text] -> AppConfig -> ReleaseConfig -> FilePath -> Maybe (FilePath, [FilePath]) -> IO (Either ToolchainFailure Text)
compileApkWith tools source exports label identity permissions cfg release =
  compileApkWithNative tools source exports label identity permissions cfg release emptyNativePluginConfig

{-| `compileApkWith` with third-party or app-local native C and Java plugins
    declared under `[native.android]`. -}
compileApkWithNative :: AndroidTools -> Text -> [Text] -> Text -> Identity -> [Text] -> AppConfig -> ReleaseConfig -> NativePluginConfig -> FilePath -> Maybe (FilePath, [FilePath]) -> IO (Either ToolchainFailure Text)
compileApkWithNative tools source exports label identity permissions cfg release nativeCfg output assets = case toolSdk tools of
  Nothing -> pure (Left (ToolchainSdkMissing "android" "an Android SDK"))
  Just sdk -> do
    testing <- maybe False (not . null) <$> lookupEnv testBuildVariable
    platform <- newest (sdk </> "platforms")
    buildTools <- newest (sdk </> "build-tools")
    javac <- findExecutable "javac"
    jar <- findExecutable "jar"
    keytool <- findExecutable "keytool"
    case (platform, buildTools, javac, jar, keytool) of
      (Just platformDir, Just toolsDir, Just compiler, Just packer, Just keys) ->
        staged output (assemble testing (platformDir </> "android.jar") toolsDir compiler packer keys)
      (Nothing, _, _, _, _) -> missing "an Android platform under the SDK's platforms directory"
      (_, Nothing, _, _, _) -> missing "the Android SDK build tools"
      _ -> missing "a Java development kit (javac, jar and keytool)"
 where
  missing detail = pure (Left (ToolchainSdkMissing "android" detail))
  assemble testing androidJar toolsDir javac jar keytool directory = do
    seconds <- timeoutSeconds
    let library = directory </> "libprogram.a"
        nativeDir = directory </> "lib" </> toolAbi tools
        shared = nativeDir </> "libpudu_app.so"
        javaDir = directory </> "java"
        classes = directory </> "classes"
        classesJar = directory </> "classes.jar"
        manifest = directory </> "AndroidManifest.xml"
        base = directory </> "base.apk"
        aligned = directory </> "aligned.apk"
        signed = directory </> "signed.apk"
        keystore = directory </> "build.jks"
        staging = directory </> "assets"
        resZip = directory </> "res.zip"
        carried = maybe [] snd assets
        step = chain seconds
    archived <- compileAndroidLibrary tools source exports library
    case archived of
      Left failure -> pure (Left failure)
      Right (links, libraryWarnings) -> do
        createDirectoryIfMissing True nativeDir
        hasIcon <- case releaseIcon release of
          Nothing -> pure False
          Just iconPath -> do
            present <- doesFileExist iconPath
            if present then void (stageAndroidIcon iconPath directory) >> pure True else pure False
        let declared = appLinkFilters (releaseAssociatedDomains release) (packageManifestWith testing label identity permissions cfg)
            withIcon = if hasIcon
              then Text.replace "android:hasCode=\"true\"" "android:hasCode=\"true\" android:icon=\"@mipmap/ic_launcher\"" declared
              else declared
        manifestExtras <- readAndroidFragments (nativeAndroidManifestFragments nativeCfg)
        let finalManifest = mergeAndroidManifest withIcon (nativeAndroidPermissions nativeCfg) manifestExtras
        ByteString.writeFile manifest (Encoding.encodeUtf8 finalManifest)
        mapM_ (\(from, files) -> stageAssets from files staging) assets
        storeKey <- androidKeystoreOptions
        let hostObject = directory </> "pudu_android_host.o"
            dexFile = directory </> "classes.dex"
            signArgs = case storeKey of
              Just (path, alias, password) -> ["sign", "--ks", path, "--ks-key-alias", alias, "--ks-pass", "pass:" <> password, "--out", signed, aligned]
              Nothing -> ["sign", "--ks", keystore, "--ks-pass", "pass:pudu-build", "--out", signed, aligned]
            buildKey warnings = case storeKey of
              Just _ -> pure (Right warnings)
              Nothing -> fmap (joinWarnings warnings) <$> ensureAndroidKeystore keytool keystore seconds
        aarsExtracted <- extractAndroidAars jar (toolAbi tools) (nativeAndroidAars nativeCfg) (directory </> "aar-extract") seconds
        case aarsExtracted of
          Left failure -> pure (Left failure)
          Right (aarJars, aarSos) -> do
            let allJars = nativeAndroidJars nativeCfg <> aarJars
                allPrebuiltSos = nativeAndroidLibs nativeCfg <> aarSos
            stagedSos <- stagePrebuiltSos allPrebuiltSos nativeDir
            case stagedSos of
              Left failure -> pure (Left failure)
              Right () -> do
                hostBuilt <- compileAndroidHostObject tools directory hostObject seconds
                pluginCBuilt <- either (pure . Left) (\w -> fmap (\(objs, pw) -> (objs, joinWarnings w pw)) <$> compileAndroidPluginObjects tools directory (nativeAndroidCSources nativeCfg) seconds) hostBuilt
                dexBuilt <- either (pure . Left) (\(objs, w) -> fmap (\dw -> (objs, joinWarnings w dw)) <$> compileAndroidDex javac jar androidJar toolsDir javaDir classes classesJar directory dexFile (nativeAndroidJavaSources nativeCfg) allJars seconds) pluginCBuilt
                keyBuilt <- either (pure . Left) (\(objs, w) -> fmap (objs,) <$> buildKey w) dexBuilt
                case keyBuilt of
                  Left failure -> pure (Left failure)
                  Right (pluginObjects, cachedWarnings) -> do
                    let sqliteRootArgs =
                          if sqliteSourceMarker `Text.isInfixOf` source
                            then ["-Wl,--whole-archive", library, "-Wl,--no-whole-archive"]
                            else [library]
                        symbolRootArgs = ["-Wl,-u," <> Text.unpack sym | sym <- nativeAndroidSymbols nativeCfg]
                    ran <- step $
                      [ (toolClang tools, ["-std=c11", "-Os", "-fPIC", "-shared", "-Wl,--gc-sections", "-Wl,--strip-debug"
                          , "-Wl,-z,max-page-size=16384"
                          , "-Wl,-u,pudu_ui_apply", "-Wl,-u,pudu_ui_wait", "-Wl,-u,pudu_ui_event_detail"
                          , "-Wl,-u,pudu_ui_event_word_count", "-Wl,-u,pudu_ui_event_word", "-Wl,-u,pudu_ui_event_text"]
                          <> symbolRootArgs
                          <> [hostObject] <> pluginObjects <> sqliteRootArgs
                          <> map Text.unpack links <> ["-lm", "-llog", "-landroid", "-o", shared]) ]
                      <> [ (toolsDir </> "aapt2", ["compile", "--dir", directory </> "res", "-o", resZip]) | hasIcon ]
                      <> [ (toolsDir </> "aapt2", ["link", "-o", base, "-I", androidJar, "--manifest", manifest, "--min-sdk-version", show minimumApi]
                             <> [resZip | hasIcon] <> packageLinkFlags testing <> concat [["-A", staging] | not (null carried)])
                         , (jar, ["uf", base, "-C", directory, "classes.dex"])
                         , (jar, ["u0f", base, "-C", directory, "lib"])
                         , (toolsDir </> "zipalign", ["-P", "16", "-f", "4", base, aligned])
                         , (toolsDir </> "apksigner", signArgs) ]
                    case ran of
                      Left failure -> pure (Left failure)
                      Right warnings -> do
                        renameFile signed output
                        pure (Right (Text.strip (Text.unlines (filter (not . Text.null) [libraryWarnings, cachedWarnings, warnings]))))

joinWarnings :: Text -> Text -> Text
joinWarnings a b = Text.strip (Text.unlines (filter (not . Text.null) [a, b]))

{-| Compiles the embedded Android C JNI host once per NDK clang/ABI and reuses
    the cached `.o` across every APK build. -}
compileAndroidHostObject :: AndroidTools -> FilePath -> FilePath -> Int -> IO (Either ToolchainFailure Text)
compileAndroidHostObject tools directory hostObject seconds = do
  let compileArgs = ["-std=c11", "-Os", "-ffunction-sections", "-fdata-sections", "-fPIC", "-c"]
      hostSource = Text.intercalate "\0" [Text.pack file <> "\n" <> Text.pack src | (file, src) <- androidHostSources]
  key <- nativeKey (toolClang tools) ("android-host-obj" : toolAbi tools : compileArgs) hostSource
  cached <- maybe (pure Nothing) (`restoreNative` hostObject) key
  case cached of
    Just warnings -> pure (Right warnings)
    Nothing -> do
      let hostDir = directory </> "android-host-src"
      createDirectoryIfMissing True hostDir
      mapM_ (\(file, text) -> Char8.writeFile (hostDir </> file) (Char8.pack text)) androidHostSources
      ByteString.writeFile (hostDir </> "pudu_program.h") "int pudu_program_run(int argc, char **argv);\n"
      compiled <- invoke (toolClang tools) (compileArgs <> ["-I", hostDir, hostDir </> "pudu_android_host.c", "-o", hostObject]) seconds
      case compiled of
        Left failure -> pure (Left failure)
        Right warnings -> do
          maybe (pure ()) (\k -> storeNative k hostObject warnings) key
          pure (Right warnings)

readAndroidFragments :: [FilePath] -> IO [Text]
readAndroidFragments [] = pure []
readAndroidFragments (p : ps) = do
  present <- doesFileExist p
  rest <- readAndroidFragments ps
  if not present
    then pure rest
    else do
      bytes <- ByteString.readFile p
      pure (Encoding.decodeUtf8Lenient bytes : rest)

{-| Injects plugin `<uses-permission>` entries before `<application` and
    generic `<application>` child XML fragments before `</application>`. -}
mergeAndroidManifest :: Text -> [Text] -> [Text] -> Text
mergeAndroidManifest base perms fragments =
  let permXml = Text.unlines ["  <uses-permission android:name=\"" <> p <> "\"/>" | p <- perms, not (p `Text.isInfixOf` base)]
      withPerms = if Text.null permXml then base else Text.replace "<application" (permXml <> "<application") base
      fragXml = Text.unlines (filter (not . Text.null) (map Text.strip fragments))
   in if Text.null fragXml then withPerms else Text.replace "</application>" (fragXml <> "\n</application>") withPerms

{-| Unpacks prebuilt `.aar` archives via `jar xf` (zero extra dependencies),
    collecting `classes.jar` and any matching `jni/<abi>/*.so` libraries. -}
extractAndroidAars :: FilePath -> String -> [FilePath] -> FilePath -> Int -> IO (Either ToolchainFailure ([FilePath], [FilePath]))
extractAndroidAars _ _ [] _ _ = pure (Right ([], []))
extractAndroidAars jarTool abi aars extractRoot seconds = go (zip [0 :: Int ..] aars) [] []
 where
  go [] jars sos = pure (Right (reverse jars, reverse sos))
  go ((idx, aarPath) : rest) jars sos = do
    present <- doesFileExist aarPath
    if not present
      then pure (Left (ToolchainPublishFailed ("missing Android AAR: " <> Text.pack aarPath)))
      else do
        let outDir = extractRoot </> ("aar_" <> show idx)
        createDirectoryIfMissing True outDir
        absAar <- makeAbsolute aarPath
        unpacked <- withCurrentDirectory outDir (invoke jarTool ["xf", absAar] seconds)
        case unpacked of
          Left err -> pure (Left err)
          Right _ -> do
            let cJar = outDir </> "classes.jar"
            hasJar <- doesFileExist cJar
            let jniDir = outDir </> "jni" </> abi
            hasJni <- doesDirectoryExist jniDir
            foundSos <- if not hasJni then pure [] else do
              entries <- sort <$> listDirectory jniDir
              pure [jniDir </> e | e <- entries, takeExtension e == ".so"]
            go rest (if hasJar then cJar : jars else jars) (foundSos <> sos)

{-| Copies prebuilt native `.so` libraries into `lib/<abi>/` before APK packing. -}
stagePrebuiltSos :: [FilePath] -> FilePath -> IO (Either ToolchainFailure ())
stagePrebuiltSos [] _ = pure (Right ())
stagePrebuiltSos (soPath : rest) nativeDir = do
  present <- doesFileExist soPath
  if not present
    then pure (Left (ToolchainPublishFailed ("missing Android native library: " <> Text.pack soPath)))
    else do
      copied <- tryIO (copyFile soPath (nativeDir </> takeFileName soPath))
      case copied of
        Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
        Right () -> stagePrebuiltSos rest nativeDir

{-| Hashes sibling `.h` headers so header edits invalidate cached plugin `.o` files. -}
androidHeadersFingerprint :: FilePath -> IO Text
androidHeadersFingerprint srcPath = do
  let dir = takeDirectory srcPath
  entries <- either (const []) id <$> tryIO (listDirectory dir)
  let headers = sort [dir </> e | e <- entries, takeExtension e == ".h"]
  parts <- traverse (\h -> do
    raw <- tryIO (ByteString.readFile h)
    pure $ case raw of
      Left _ -> Text.empty
      Right b -> Text.pack (takeFileName h) <> "\n" <> Encoding.decodeUtf8Lenient b) headers
  pure (Text.intercalate "\0" parts)

{-| Compiles custom C sources declared under `[native.android].c` into cached
    object files linked into `libpudu_app.so`. -}
compileAndroidPluginObjects :: AndroidTools -> FilePath -> [FilePath] -> Int -> IO (Either ToolchainFailure ([FilePath], Text))
compileAndroidPluginObjects tools directory sources seconds = go (zip [0 :: Int ..] sources) [] Text.empty
 where
  cFlags = ["-std=c11", "-Os", "-ffunction-sections", "-fdata-sections", "-fPIC", "-c"]
  go [] acc warnings = pure (Right (reverse acc, warnings))
  go ((idx, srcPath) : rest) acc warnings = do
    present <- doesFileExist srcPath
    if not present
      then pure (Left (ToolchainPublishFailed ("missing Android native plugin C source: " <> Text.pack srcPath)))
      else do
        raw <- tryIO (ByteString.readFile srcPath)
        case raw of
          Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
          Right bytes -> do
            hdrFp <- androidHeadersFingerprint srcPath
            let objPath = directory </> ("pudu_android_plugin_" <> show idx <> ".o")
                contentText = Encoding.decodeUtf8Lenient bytes
            key <- nativeKey (toolClang tools) ("android-plugin-obj" : toolAbi tools : cFlags) (Text.pack srcPath <> "\0" <> contentText <> "\0" <> hdrFp)
            cached <- maybe (pure Nothing) (`restoreNative` objPath) key
            case cached of
              Just w -> go rest (objPath : acc) (joinWarnings warnings w)
              Nothing -> do
                compiled <- invoke (toolClang tools) (cFlags <> ["-I", takeDirectory srcPath, srcPath, "-o", objPath]) seconds
                case compiled of
                  Left failure -> pure (Left failure)
                  Right w -> do
                    maybe (pure ()) (\k -> storeNative k objPath w) key
                    go rest (objPath : acc) (joinWarnings warnings w)

{-| Compiles and dexes the embedded `org.pudu.*` Java host classes (plus any
    custom plugin `.java` files and prebuilt `.jar`/`.aar` classes) once per
    JDK/SDK/build-tools/source combination and reuses the cached `classes.dex`. -}
compileAndroidDex :: FilePath -> FilePath -> FilePath -> FilePath -> FilePath -> FilePath -> FilePath -> FilePath -> FilePath -> [FilePath] -> [FilePath] -> Int -> IO (Either ToolchainFailure Text)
compileAndroidDex javac jar androidJar toolsDir javaDir classes classesJar directory dexFile customJava extraJars seconds = do
  loadedCustom <- loadCustomJava customJava
  jarsChecked <- checkJars extraJars
  case (loadedCustom, jarsChecked) of
    (Left failure, _) -> pure (Left failure)
    (_, Left failure) -> pure (Left failure)
    (Right pluginEntries, Right jarFingerprints) -> do
      let bootstrapClass = javaBootstrapSource [cls | (_, cls, _) <- pluginEntries]
          hostPart = Text.intercalate "\0" [Text.pack file <> "\n" <> Text.pack src | (file, src) <- androidJavaSources]
          customPart = Text.intercalate "\0" [Text.pack rel <> "\n" <> src | (rel, _, src) <- pluginEntries]
          jarPart = Text.intercalate "\0" jarFingerprints
          javaSource =
            if null pluginEntries && null extraJars
              then hostPart
              else hostPart <> "\0" <> customPart <> "\0" <> bootstrapClass <> "\0" <> jarPart
      key <- nativeKey javac ["android-host-dex", androidJar, toolsDir, show minimumApi] javaSource
      cached <- maybe (pure Nothing) (`restoreNative` dexFile) key
      case cached of
        Just warnings -> pure (Right warnings)
        Nothing -> do
          createDirectoryIfMissing True (javaDir </> "org" </> "pudu")
          createDirectoryIfMissing True classes
          mapM_ (\(file, text) -> Char8.writeFile (javaDir </> "org" </> "pudu" </> file) (Char8.pack text)) androidJavaSources
          let hostFiles = [javaDir </> "org" </> "pudu" </> file | (file, _) <- androidJavaSources]
          extraFiles <- if null pluginEntries
            then pure []
            else do
              let bootstrapPath = javaDir </> "org" </> "pudu" </> "PuduPluginBootstrap.java"
              ByteString.writeFile bootstrapPath (Encoding.encodeUtf8 bootstrapClass)
              stagedJava <- traverse (\(rel, _, src) -> do
                let dest = javaDir </> rel
                createDirectoryIfMissing True (takeDirectory dest)
                ByteString.writeFile dest (Encoding.encodeUtf8 src)
                pure dest) pluginEntries
              pure (bootstrapPath : stagedJava)
          let cpSep = if os == "mingw32" then ";" else ":"
              classpath = intercalate cpSep (androidJar : extraJars)
          built <- chain seconds
            [ (javac, ["-source", "11", "-target", "11", "-nowarn", "-cp", classpath, "-d", classes] <> hostFiles <> extraFiles)
            , (jar, ["cf", classesJar, "-C", classes, "."])
            , (toolsDir </> "d8", ["--min-api", show minimumApi, "--lib", androidJar, "--output", directory, classesJar] <> extraJars) ]
          case built of
            Left failure -> pure (Left failure)
            Right warnings -> do
              maybe (pure ()) (\k -> storeNative k dexFile warnings) key
              pure (Right warnings)
 where
  checkJars [] = pure (Right [])
  checkJars (jp : rest) = do
    present <- doesFileExist jp
    if not present
      then pure (Left (ToolchainPublishFailed ("missing Android JAR: " <> Text.pack jp)))
      else do
        raw <- tryIO (ByteString.readFile jp)
        case raw of
          Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
          Right bytes -> fmap ((Text.pack jp <> ":" <> Text.pack (show (ByteString.length bytes))) :) <$> checkJars rest
  loadCustomJava [] = pure (Right [])
  loadCustomJava (path : rest) = do
    present <- doesFileExist path
    if not present
      then pure (Left (ToolchainPublishFailed ("missing Android native plugin Java source: " <> Text.pack path)))
      else do
        raw <- tryIO (ByteString.readFile path)
        case raw of
          Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
          Right bytes -> do
            let src = Encoding.decodeUtf8Lenient bytes
                pkg = javaPackageOf src
                stem = takeBaseName path
                className = if Text.null pkg then Text.pack stem else pkg <> "." <> Text.pack stem
                relDir = if Text.null pkg then "" else foldr (</>) "" (map Text.unpack (Text.splitOn "." pkg))
                relPath = if null relDir then takeFileName path else relDir </> takeFileName path
            fmap ((relPath, className, src) :) <$> loadCustomJava rest

  javaPackageOf src =
    case [Text.strip (Text.dropEnd 1 rest) | line <- Text.lines src
          , let trimmed = Text.strip line
          , Just rest <- [Text.stripPrefix "package " trimmed]
          , Text.isSuffixOf ";" trimmed] of
      pkg : _ -> pkg
      [] -> Text.empty

  javaBootstrapSource classNames = Text.unlines $
    [ "package org.pudu;"
    , "final class PuduPluginBootstrap {"
    , "  static void init() {"
    ]
    <> ["    load(\"" <> cls <> "\");" | cls <- classNames]
    <> [ "  }"
       , "  private static void load(String name) {"
       , "    try { Class.forName(name); } catch (Throwable ignored) {}"
       , "  }"
       , "}"
       ]

{-| Generates the debug signing keystore once and reuses it across rebuilds,
    avoiding RSA 2048 keygen latency and enabling in-place `adb install -r`. -}
ensureAndroidKeystore :: FilePath -> FilePath -> Int -> IO (Either ToolchainFailure Text)
ensureAndroidKeystore keytool keystore seconds = do
  key <- nativeKey keytool ["android-debug-keystore", "pudu-build", "RSA-2048"] "CN=Pudu"
  cached <- maybe (pure Nothing) (`restoreNative` keystore) key
  case cached of
    Just warnings -> pure (Right warnings)
    Nothing -> do
      created <- invoke keytool
        ["-genkeypair", "-keystore", keystore, "-storepass", "pudu-build", "-keypass", "pudu-build", "-alias", "pudu",
         "-dname", "CN=Pudu", "-keyalg", "RSA", "-keysize", "2048", "-validity", "10000"]
        seconds
      case created of
        Left failure -> pure (Left failure)
        Right warnings -> do
          maybe (pure ()) (\k -> storeNative k keystore warnings) key
          pure (Right warnings)

{-| Set to a non-empty value while building, it makes the package a test build. -}
testBuildVariable :: String
testBuildVariable = "PUDU_ANDROID_TEST_BUILD"

{-| The launcher activity is exported, so any application can send it extras.
    Only a test build is debuggable; a release package is not. -}
packageLinkFlags :: Bool -> [String]
packageLinkFlags testing = ["--debug-mode" | testing]

{-| The manifest for a program named `label` with its `identity` and the
    entries of its declared `permissions`, over the default packaging settings. -}
packageManifest :: Bool -> Text -> Identity -> [Text] -> Text
packageManifest testing label identity permissions = packageManifestWith testing label identity permissions defaultAppConfig

{-| The manifest for a program named `label` with its `identity`, the entries
    of its declared `permissions`, and its `[app]` packaging settings. The
    package is the declared identifier, or one derived from the label; each
    scheme the application opens is a VIEW filter; a permission the `[app]`
    table lists without a manifest entry is added. A test build also carries
    the marker the activity requires before it reads self-test extras. -}
packageManifestWith :: Bool -> Text -> Identity -> [Text] -> AppConfig -> Text
packageManifestWith testing label identity permissions cfg
  | testing = Text.replace "  </application>" (selfTestMarker <> "\n  </application>") oriented
  | otherwise = oriented
 where
  listed =
    [ "  <uses-permission android:name=\"" <> androidPerm <> "\" />"
    | (key, androidPerm) <-
        [ ("camera", "android.permission.CAMERA")
        , ("location", "android.permission.ACCESS_FINE_LOCATION")
        , ("biometrics", "android.permission.USE_BIOMETRIC")
        , ("notifications", "android.permission.POST_NOTIFICATIONS")
        , ("photos", "android.permission.READ_MEDIA_IMAGES")
        , ("microphone", "android.permission.RECORD_AUDIO")
        ]
    , key `elem` appConfigPermissions cfg
    , not (any (Text.isInfixOf androidPerm) permissions)
    ]
  oriented = case appConfigOrientation cfg of
    Just "portrait" -> Text.replace "android:exported=\"true\"" "android:exported=\"true\"\n        android:screenOrientation=\"portrait\"" named
    Just "landscape" -> Text.replace "android:exported=\"true\"" "android:exported=\"true\"\n        android:screenOrientation=\"landscape\"" named
    _ -> named
  -- Applied from the last pair to the first, so the name, the only free text,
  -- is placed after every other placeholder is gone and cannot be mistaken for one.
  named = foldr (uncurry Text.replace) (Text.pack androidManifest)
    [ ("PUDU_LABEL", escaped (identityName identity))
    , ("PUDU_VERSION", escaped (identityVersion identity))
    , ("PUDU_BUILD", Text.pack (show (identityBuild identity)))
    , ("PUDU_PACKAGE", applicationPackage label identity)
    , ("PUDU_LINKS", Text.concat (map linkFilter (identitySchemes identity)))
    , ("  <application", Text.concat [entry <> "\n" | entry <- permissions <> listed] <> "  <application")
    ]
  linkFilter scheme = Text.unlines
    [ "      <intent-filter>"
    , "        <action android:name=\"android.intent.action.VIEW\" />"
    , "        <category android:name=\"android.intent.category.DEFAULT\" />"
    , "        <category android:name=\"android.intent.category.BROWSABLE\" />"
    , "        <data android:scheme=\"" <> escaped scheme <> "\" />"
    , "      </intent-filter>" ]

{-| The manifest with one verified https filter per `applinks:` host among
    the associated `domains`, so a tapped link to that site opens the
    application without a chooser. Other associated services describe no link. -}
appLinkFilters :: [Text] -> Text -> Text
appLinkFilters domains manifest = case hosts of
  [] -> manifest
  _ -> Text.replace "    </activity>" (Text.concat (map filterFor hosts) <> "    </activity>") manifest
 where
  hosts = [Text.takeWhile (/= '?') host | domain <- domains, Just host <- [Text.stripPrefix "applinks:" (Text.strip domain)], not (Text.null host)]
  filterFor host = Text.unlines
    [ "      <intent-filter android:autoVerify=\"true\">"
    , "        <action android:name=\"android.intent.action.VIEW\" />"
    , "        <category android:name=\"android.intent.category.DEFAULT\" />"
    , "        <category android:name=\"android.intent.category.BROWSABLE\" />"
    , "        <data android:scheme=\"https\" />"
    , "        <data android:host=\"" <> escaped host <> "\" />"
    , "      </intent-filter>" ]

selfTestMarker :: Text
selfTestMarker = "    <meta-data android:name=\"org.pudu.selftest\" android:value=\"true\" />"

{-| The package an application is installed and opened under: the declared
    identifier with the characters a package admits, or one derived from the
    program's name. -}
applicationPackage :: Text -> Identity -> Text
applicationPackage label identity
  | identityDeclared identity = Text.replace "-" "_" (identityIdentifier identity)
  | otherwise = "org.pudu." <> packageName label

{-| The package's last segment derived from the program's name: ASCII letters
    and digits kept, everything else dropped, a leading digit prefixed. -}
packageName :: Text -> Text
packageName name = case Text.filter (\c -> isAsciiLower c || isAsciiUpper c || isDigit c) name of
  "" -> "app"
  kept | isDigit (Text.head kept) -> "p" <> kept
       | otherwise -> Text.toLower kept

escaped :: Text -> Text
escaped = Text.concatMap $ \c -> case c of
  '&' -> "&amp;"
  '<' -> "&lt;"
  '>' -> "&gt;"
  '"' -> "&quot;"
  '\'' -> "&apos;"
  _ -> Text.singleton c

invoke :: FilePath -> [String] -> Int -> IO (Either ToolchainFailure Text)
invoke executable arguments seconds = do
  ran <- tryIO (runTool executable arguments seconds)
  pure (either (Left . ToolchainInvocation . problemText) id ran)

{-| Each tool in order, stopping at the first failure; the output of every
    step that printed something is kept as warnings. -}
chain :: Int -> [(FilePath, [String])] -> IO (Either ToolchainFailure Text)
chain seconds = go []
 where
  go printed [] = pure (Right (Text.strip (Text.unlines (reverse printed))))
  go printed ((executable, arguments) : rest) = do
    ran <- invoke executable arguments seconds
    case ran of
      Left failure -> pure (Left failure)
      Right said -> go (if Text.null (Text.strip said) then printed else said : printed) rest

{-| A temporary directory beside the output, removed whatever happens. -}
staged :: FilePath -> (FilePath -> IO (Either ToolchainFailure a)) -> IO (Either ToolchainFailure a)
staged output work = mask $ \restore -> do
  created <- tryIO (createTempDirectory (takeDirectory output) (takeFileName output <> ".pudu-tmp"))
  case created of
    Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
    Right directory -> do
      result <- tryIO (restore (work directory)) `finally` void (tryIO (removeDirectoryRecursive directory))
      pure (either (Left . ToolchainPublishFailed . problemText) id result)
