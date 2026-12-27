{-| @Compiler.Manifest.Parse — what `pudu.toml` says, without reading anything else -}
module Pudu.Compiler.Manifest.Parse
  ( Manifest (..)
  , AppConfig (..)
  , defaultAppConfig
  , WorkspaceTable (..)
  , NativePluginConfig (..)
  , emptyNativePluginConfig
  , Dependency (..)
  , DependencySource (..)
  , dependencyPath
  , emptyManifest
  , manifestAppEntries
  , parseManifest
  ) where

import Data.Char (isSpace)
import Data.Maybe (mapMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Package.Identity (insideRepository, isRegistered, parsePackageId)

{-| Where a dependency's code comes from.

    A path is used where it is. A repository is checked out at a revision and
    installed into `deps/`. A registry release is named by a requirement and
    installed into `deps/` too. A value that is none of these is kept with the
    reason, so `pudu install` can point at the line. -}
data DependencySource
  = PathSource !FilePath
  | GitSource !Text !(Maybe Text) !FilePath
  -- ^ The repository, the revision, and the directory in it, empty for its top.
  | RegistrySource !Text
  | UnreadableSource !Text
  deriving stock (Eq, Show)

{-| One dependency, under the name the manifest gives it, with the line it is
    written on. -}
data Dependency = Dependency
  { dependencyName :: !Text
  , dependencySource :: !DependencySource
  , dependencyLine :: !Int
  }
  deriving stock (Eq, Show)

data AppConfig = AppConfig
  { appConfigDisplayName :: !(Maybe Text)
  , appConfigIdentifier :: !(Maybe Text)
  , appConfigVersion :: !(Maybe Text)
  , appConfigBuild :: !(Maybe Text)
  , appConfigOrientation :: !(Maybe Text)
  , appConfigPermissions :: ![Text]
  , appConfigUsageDescriptions :: ![(Text, Text)]
  }
  deriving stock (Eq, Show)

defaultAppConfig :: AppConfig
defaultAppConfig = AppConfig Nothing Nothing Nothing Nothing Nothing [] []

{-| Native platform sources, prebuilt artifacts, manifest/plist fragments,
    frameworks, and exported C symbols declared under `[native.ios]` and
    `[native.android]` in a project or dependency manifest. -}
data NativePluginConfig = NativePluginConfig
  { nativePluginNames :: ![Text]
  , nativeIosSources :: ![FilePath]
  , nativeIosSwift :: ![FilePath]
  , nativeIosFrameworks :: ![Text]
  , nativeIosXcframeworks :: ![FilePath]
  , nativeIosLibs :: ![FilePath]
  , nativeIosSymbols :: ![Text]
  , nativeIosPlistFragments :: ![FilePath]
  , nativeIosEntitlementsFragments :: ![FilePath]
  , nativeAndroidCSources :: ![FilePath]
  , nativeAndroidJavaSources :: ![FilePath]
  , nativeAndroidJars :: ![FilePath]
  , nativeAndroidAars :: ![FilePath]
  , nativeAndroidLibs :: ![FilePath]
  , nativeAndroidSymbols :: ![Text]
  , nativeAndroidPermissions :: ![Text]
  , nativeAndroidManifestFragments :: ![FilePath]
  }
  deriving stock (Eq, Show)

emptyNativePluginConfig :: NativePluginConfig
emptyNativePluginConfig = NativePluginConfig [] [] [] [] [] [] [] [] [] [] [] [] [] [] [] [] []

data Manifest = Manifest
  { manifestName :: !(Maybe Text)
  , manifestLanguage :: !(Maybe Text)
  , manifestSource :: !(Maybe FilePath)
  , manifestDependencies :: ![Dependency]
  , manifestVersion :: !(Maybe Text)
  , manifestRoot :: !(Maybe Text)
  , manifestDescription :: !(Maybe Text)
  , manifestLicense :: !(Maybe Text)
  , manifestKeywords :: ![Text]
  , manifestInstall :: ![(Text, Text)]
  -- ^ The keys of the `[install]` table, such as `registry` and `min-release-age`.
  , manifestApp :: !AppConfig
  -- ^ Mobile application metadata declared under `[app]`.
  , manifestAppLines :: ![(Text, Text, Int)]
  -- ^ The `[app]` table: each key, its value as written, and its line.
  , manifestPermissions :: ![(Text, Text, Int)]
  -- ^ The `[app.permissions]` table: each permission key, the reason the
  -- person reads, and its line, in written order.
  , manifestWorkspace :: !(Maybe WorkspaceTable)
  , manifestNative :: !NativePluginConfig
  -- ^ Native plugin declarations from `[native.ios]` and `[native.android]`.
  }
  deriving stock (Eq, Show)

{-| The `[workspace]` table: the directories holding its packages, each written
    from the manifest's directory, where a last segment `*` is every directory
    there, and those left out. -}
data WorkspaceTable = WorkspaceTable
  { workspacePackages :: ![Text]
  , workspaceExclude :: ![Text]
  }
  deriving stock (Eq, Show)

dependencyPath :: Dependency -> Maybe FilePath
dependencyPath dependency = case dependencySource dependency of
  PathSource path -> Just path
  _ -> Nothing

emptyManifest :: Manifest
emptyManifest = Manifest Nothing Nothing Nothing [] Nothing Nothing Nothing Nothing [] [] defaultAppConfig [] [] Nothing emptyNativePluginConfig

{-| The `[app]` table's keys with their values unquoted, in written order. -}
manifestAppEntries :: Manifest -> [(Text, Text)]
manifestAppEntries manifest = [(key, unquote value) | (key, value, _line) <- manifestAppLines manifest]

{-| Read the parts of the manifest the compiler and `pudu install` act on.

    Deliberately not the whole of TOML: this runs before anything is compiled,
    including `Std.Toml`, and a manifest is a handful of keys under two
    headings. A key this does not recognise is passed over rather than
    refused, so a manifest may carry whatever else a project needs. -}
parseManifest :: Text -> Manifest
parseManifest contents = go (wholeLists (zip [1 ..] (map dropComment (Text.lines contents)))) "" emptyManifest
 where
  go [] _ manifest = manifest{manifestDependencies = reverse (manifestDependencies manifest)}
  go ((number, line) : rest) section manifest =
    let trimmed = Text.strip line
     in if Text.null trimmed
          then go rest section manifest
          else case Text.stripPrefix "[" trimmed >>= Text.stripSuffix "]" of
            Just heading
              | Text.strip heading == "workspace" -> go rest "workspace" manifest{manifestWorkspace = Just (WorkspaceTable [] [])}
              | otherwise -> go rest (Text.strip heading) manifest
            Nothing -> case splitAssignment trimmed of
              Nothing -> go rest section manifest
              Just (rawKey, value)
                | section == "package" -> go rest section (packageField (unquote rawKey) value manifest)
                | section == "dependencies" ->
                    let key = unquote rawKey
                     in go rest section
                          manifest
                            { manifestDependencies =
                                Dependency key (dependencySourceOf key value) number
                                  : manifestDependencies manifest
                            }
                | section == "workspace" -> go rest section manifest{manifestWorkspace = workspaceField (unquote rawKey) (stringList value) <$> manifestWorkspace manifest}
                | section == "install" -> go rest section manifest{manifestInstall = manifestInstall manifest <> [(unquote rawKey, unquote value)]}
                | section == "app" ->
                    go rest section manifest
                      { manifestApp = appField (unquote rawKey) value (manifestApp manifest)
                      , manifestAppLines = manifestAppLines manifest <> [(unquote rawKey, value, number)]
                      }
                | section == "app.permissions" ->
                    go rest section manifest{manifestPermissions = manifestPermissions manifest <> [(unquote rawKey, unquote value, number)]}
                | section == "native.ios" ->
                    go rest section manifest{manifestNative = nativeIosField (unquote rawKey) value (manifestNative manifest)}
                | section == "native.android" ->
                    go rest section manifest{manifestNative = nativeAndroidField (unquote rawKey) value (manifestNative manifest)}
                | otherwise -> go rest section manifest
  nativeIosField key value cfg = case key of
    "sources" -> cfg{nativeIosSources = nativeIosSources cfg <> map Text.unpack (stringList value)}
    "swift" -> cfg{nativeIosSwift = nativeIosSwift cfg <> map Text.unpack (stringList value)}
    "frameworks" -> cfg{nativeIosFrameworks = nativeIosFrameworks cfg <> stringList value}
    "xcframeworks" -> cfg{nativeIosXcframeworks = nativeIosXcframeworks cfg <> map Text.unpack (stringList value)}
    "libs" -> cfg{nativeIosLibs = nativeIosLibs cfg <> map Text.unpack (stringList value)}
    "symbols" -> cfg{nativeIosSymbols = nativeIosSymbols cfg <> stringList value}
    "plist" -> cfg{nativeIosPlistFragments = nativeIosPlistFragments cfg <> map Text.unpack (stringList value)}
    "entitlements" -> cfg{nativeIosEntitlementsFragments = nativeIosEntitlementsFragments cfg <> map Text.unpack (stringList value)}
    _ -> cfg
  nativeAndroidField key value cfg = case key of
    "c" -> cfg{nativeAndroidCSources = nativeAndroidCSources cfg <> map Text.unpack (stringList value)}
    "java" -> cfg{nativeAndroidJavaSources = nativeAndroidJavaSources cfg <> map Text.unpack (stringList value)}
    "jars" -> cfg{nativeAndroidJars = nativeAndroidJars cfg <> map Text.unpack (stringList value)}
    "aars" -> cfg{nativeAndroidAars = nativeAndroidAars cfg <> map Text.unpack (stringList value)}
    "libs" -> cfg{nativeAndroidLibs = nativeAndroidLibs cfg <> map Text.unpack (stringList value)}
    "symbols" -> cfg{nativeAndroidSymbols = nativeAndroidSymbols cfg <> stringList value}
    "permissions" -> cfg{nativeAndroidPermissions = nativeAndroidPermissions cfg <> stringList value}
    "manifest" -> cfg{nativeAndroidManifestFragments = nativeAndroidManifestFragments cfg <> map Text.unpack (stringList value)}
    _ -> cfg
  workspaceField key values table = case key of
    "packages" -> table{workspacePackages = values}
    "exclude" -> table{workspaceExclude = values}
    _ -> table
  appField key value cfg = case key of
    "display-name" -> cfg{appConfigDisplayName = Just (unquote value)}
    "identifier" -> cfg{appConfigIdentifier = Just (unquote value)}
    "version" -> cfg{appConfigVersion = Just (unquote value)}
    "build" -> cfg{appConfigBuild = Just (unquote value)}
    "orientation" -> cfg{appConfigOrientation = Just (unquote value)}
    "permissions" -> cfg{appConfigPermissions = stringList value}
    k | Text.isSuffixOf "-usage" k -> cfg{appConfigUsageDescriptions = appConfigUsageDescriptions cfg <> [(k, unquote value)]}
    _ -> cfg
  packageField key value manifest = case key of
    "name" -> manifest{manifestName = Just (unquote value)}
    "language" -> manifest{manifestLanguage = Just (unquote value)}
    "source" -> manifest{manifestSource = Just (Text.unpack (unquote value))}
    "version" -> manifest{manifestVersion = Just (unquote value)}
    "root" -> manifest{manifestRoot = Just (unquote value)}
    "description" -> manifest{manifestDescription = Just (unquote value)}
    "license" -> manifest{manifestLicense = Just (unquote value)}
    "keywords" -> manifest{manifestKeywords = stringList value}
    _ -> manifest

{-| A list written over several lines, as one line under its first number. -}
wholeLists :: [(Int, Text)] -> [(Int, Text)]
wholeLists ((number, line) : rest)
  | opens = (number, Text.unwords (line : map snd (inside <> take 1 after))) : wholeLists (drop 1 after)
  | otherwise = (number, line) : wholeLists rest
 where
  opens = case splitAssignment line of
    Just (_, value) -> "[" `Text.isPrefixOf` value && not ("]" `Text.isSuffixOf` value)
    Nothing -> False
  (inside, after) = break (Text.isSuffixOf "]" . Text.strip . snd) rest
wholeLists [] = []

stringList :: Text -> [Text]
stringList value = case Text.stripPrefix "[" (Text.strip value) >>= Text.stripSuffix "]" of
  Just inner -> filter (not . Text.null) (map (unquote . Text.strip) (Text.splitOn "," inner))
  Nothing -> []

{-| The ways a dependency is written.

    A key naming a registry package, `"@alice/json" = "^1.4"`, takes a
    requirement. Any other key takes a path, written bare as it always has
    been, or a table: `{ path = "../other" }`, `{ git = "…", rev = "v1.2" }`
    (or `tag`, or `branch`), or `{ version = "^1.4" }` under a registry key. A
    repository may also give `dir`, where the package is in it. A key a table
    does not know is refused, since passing over it would install something
    else. -}
dependencySourceOf :: Text -> Text -> DependencySource
dependencySourceOf key value
  | Text.isPrefixOf "{" trimmed =
      let inner = Text.dropEnd 1 (Text.drop 1 trimmed)
          fields = map (\(k, v) -> (k, unquote v)) (mapMaybe splitAssignment (map Text.strip (Text.splitOn "," inner)))
          revision = firstOf ["rev", "tag", "branch"] fields
          unknown known = [k | (k, _) <- fields, k `notElem` known]
          only known source = case unknown known of
            [] -> source
            k : _ -> UnreadableSource ("a dependency table with " <> Text.intercalate ", " (take 1 known) <> " does not take " <> k)
       in case (lookup "path" fields, lookup "git" fields, lookup "version" fields) of
            (_, Just url, _) ->
              only ["git", "rev", "tag", "branch", "dir"] $
                either UnreadableSource (GitSource url revision) (maybe (Right "") insideRepository (lookup "dir" fields))
            (Just path, _, _) -> only ["path"] (PathSource (Text.unpack path))
            (_, _, Just requirement) | registered -> only ["version"] (RegistrySource requirement)
            _ -> UnreadableSource "a dependency table needs path, git, or (for @handle/name) version"
  | registered = RegistrySource (unquote trimmed)
  | otherwise = PathSource (Text.unpack (unquote trimmed))
 where
  trimmed = Text.strip value
  registered = either (const False) isRegistered (parsePackageId key)
  firstOf names fields = case mapMaybe (`lookup` fields) names of
    found : _ -> Just found
    [] -> Nothing

splitAssignment :: Text -> Maybe (Text, Text)
splitAssignment line = case Text.breakOn "=" line of
  (_, rest) | Text.null rest -> Nothing
  (key, rest) -> Just (Text.strip key, Text.strip (Text.drop 1 rest))

{-| A comment is dropped, unless the `#` is inside quotes — a path may hold one. -}
dropComment :: Text -> Text
dropComment line = Text.pack (walk (Text.unpack line) False)
 where
  walk [] _ = []
  walk ('"' : rest) quoted = '"' : walk rest (not quoted)
  walk ('#' : rest) False = if all isSpace rest then [] else []
  walk (c : rest) quoted = c : walk rest quoted

unquote :: Text -> Text
unquote value = case Text.stripPrefix "\"" value >>= Text.stripSuffix "\"" of
  Just inner -> inner
  Nothing -> case Text.stripPrefix "'" value >>= Text.stripSuffix "'" of
    Just inner -> inner
    Nothing -> value
