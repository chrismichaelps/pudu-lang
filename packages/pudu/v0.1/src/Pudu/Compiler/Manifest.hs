{-| @Compiler.Manifest — what a project's own file says about where its code is

    A program is its own files plus the compiler it is built with. That answers
    where the standard library comes from and it answers nothing about the
    second and third programs written in the language, which cannot share a
    line of code except by copying it.

    A dependency named by path is the smallest thing that changes that. The
    code it names is on the machine already — checked out beside the project,
    vendored into it, or shared across a repository of several programs — so
    there is no fetching, no resolution, no lock file, and no registry. What
    there is, is a way for one project to say that another directory's modules
    are part of its program.

    Nothing here reaches the network. A path that leaves the project is
    allowed, because a checkout beside it is the ordinary case; a path that
    does not exist is reported where it is written rather than as a missing
    module later. -}
module Pudu.Compiler.Manifest
  ( Manifest (..)
  , AppConfig (..)
  , defaultAppConfig
  , WorkspaceTable (..)
  , NativePluginConfig (..)
  , emptyNativePluginConfig
  , collectNativePlugins
  , collectNativePluginsFor
  , Dependency (..)
  , DependencySource (..)
  , emptyManifest
  , manifestAppEntries
  , parseManifest
  , manifestSnapshotPackageRoots
  , manifestSnapshotRoot
  , ManifestMetrics (..)
  , ManifestSnapshot
  , readManifest
  , readManifestSnapshot
  , manifestSnapshotDiagnostics
  , manifestSnapshotMetrics
  , manifestSnapshotSearchRoots
  , manifestVersionDiagnostics
  , findManifestRoot
  , sourceDirectoryIn
  ) where

import Control.Exception (IOException, try)
import Data.List (isPrefixOf)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, isJust, mapMaybe, maybeToList)
import qualified Data.Set as Set
import Pudu.Version (acceptsLanguage, versionText)
import Pudu.Compiler.Manifest.Parse
import Pudu.Package.Identity (PackageId, installDirectory, parsePackageId, renderPackageId)
import Pudu.Package.Lock (Lock (..), LockEntry (..), emptyLock, lockFileName, parseLock)
import Pudu.Package.Workspace (Workspace (..), WorkspacePackage (..), enclosingWorkspace, packageNamed)
import Pudu.Diagnostic (Diagnostic, Severity (Error), diagnostic, mkDiagnosticCode)
import Pudu.Source (SourceName (..), emptySpan, newSource)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import System.Directory (canonicalizePath, doesDirectoryExist, doesFileExist, makeAbsolute)
import System.FilePath (dropTrailingPathSeparator, isAbsolute, normalise, splitDirectories, takeDirectory, (</>))

{-| Bounded filesystem work performed while taking one manifest snapshot. -}
data ManifestMetrics = ManifestMetrics
  { manifestAncestorChecks :: !Int
  , manifestReadCount :: !Int
  , manifestDependencyProbes :: !Int
  }
  deriving stock (Eq, Show)

{-| One invocation's coherent view of project configuration.

    Diagnostics and dependency roots derive from the same retained manifest
    bytes. The value is intentionally not stored beyond its compiler call. -}
data ManifestSnapshot = ManifestSnapshot
  !(Maybe FilePath)
  !Manifest
  !Text
  ![FilePath]
  ![Diagnostic]
  !ManifestMetrics
  ![FilePath]

{-| Read `pudu.toml` from a project root, answering an empty manifest when
    there is none.

    A missing manifest is not an error: a single file compiled on its own is a
    program, and asking every such program to carry a manifest first would make
    the language harder to try than it needs to be. -}
readManifest :: FilePath -> IO Manifest
readManifest root = do
  let path = root </> "pudu.toml"
  present <- doesFileExist path
  if not present
    then pure emptyManifest
    else do
      loaded <- try (TextIO.readFile path) :: IO (Either IOException Text)
      pure $ case loaded of
        Left _ -> emptyManifest
        Right contents -> parseManifest contents

{-| The directory whose `pudu.toml` governs a source root.

    Walked upwards, because a source root is where the modules are and a
    manifest is where the project is: `src/Main.pudu` compiles with a source
    root of `src`, and the manifest is beside it rather than in it. The walk
    stops after a few levels so a file compiled somewhere with no project at
    all does not read one belonging to a directory far above it. -}
findManifestRoot :: FilePath -> IO (Maybe FilePath)
findManifestRoot from = fst <$> findManifestRootCounted from

findManifestRootCounted :: FilePath -> IO (Maybe FilePath, Int)
findManifestRootCounted from = go (normalise from) (6 :: Int) 0
 where
  go _ 0 checks = pure (Nothing, checks)
  go directory remaining checks = do
    here <- doesFileExist (directory </> "pudu.toml")
    if here
      then pure (Just directory, checks + 1)
      else do
        let parent = takeDirectory directory
        if parent == directory
          then pure (Nothing, checks + 1)
          else go parent (remaining - 1) (checks + 1)

{-| Capture the governing manifest once for one compiler invocation. -}
readManifestSnapshot :: FilePath -> IO ManifestSnapshot
readManifestSnapshot sourceRoot = do
  (found, ancestorChecks) <- findManifestRootCounted sourceRoot
  case found of
    Nothing ->
      pure (ManifestSnapshot Nothing emptyManifest Text.empty [] []
        (ManifestMetrics ancestorChecks 0 0) [])
    Just root -> do
      let path = root </> "pudu.toml"
      loaded <- try (TextIO.readFile path) :: IO (Either IOException Text)
      case loaded of
        Left problem -> do
          diagnostics <- manifestReadFailure path problem
          pure (ManifestSnapshot (Just root) emptyManifest Text.empty [] diagnostics
            (ManifestMetrics ancestorChecks 1 0) [])
        Right contents -> do
          let manifest = parseManifest contents
          source <- sourceDirectoryIn root manifest
          workspace <- enclosingWorkspace root manifest
          let shared = maybe root workspaceRoot workspace
          (lock, lockText, lockProblems) <- readLock shared
          reached <- reachedFrom workspace lock root manifest
          let candidates = reachedSources reached
          roots <- existing =<< beyondSourceRoot sourceRoot (source : candidates)
          diagnostics <- versionDiagnostics path contents manifest
          (packages, packageProblems) <- installedPackageRoots shared lockText (lockedFor workspace reached lock)
          pure
            ( ManifestSnapshot (Just root) manifest contents roots (diagnostics <> lockProblems <> packageProblems)
                (ManifestMetrics ancestorChecks (1 + reachedReads reached) (length candidates)) packages
            )

manifestSnapshotSearchRoots :: ManifestSnapshot -> [FilePath]
manifestSnapshotSearchRoots (ManifestSnapshot _ _ _ roots _ _ _) = roots

{-| The source directories of the packages `pudu.lock` names, as installed in
    `deps/`. Kept apart from the project's own roots, because a package may
    never provide a standard module and the project may. -}
manifestSnapshotPackageRoots :: ManifestSnapshot -> [FilePath]
manifestSnapshotPackageRoots (ManifestSnapshot _ _ _ _ _ _ packages) = packages

manifestSnapshotRoot :: ManifestSnapshot -> Maybe FilePath
manifestSnapshotRoot (ManifestSnapshot root _ _ _ _ _ _) = root

manifestSnapshotDiagnostics :: ManifestSnapshot -> [Diagnostic]
manifestSnapshotDiagnostics (ManifestSnapshot _ _ _ _ diagnostics _ _) = diagnostics

manifestSnapshotMetrics :: ManifestSnapshot -> ManifestMetrics
manifestSnapshotMetrics (ManifestSnapshot _ _ _ _ _ metrics _) = metrics

{-| The lock beside a manifest, empty when there is none, with its text and why
    it could not be read. -}
readLock :: FilePath -> IO (Lock, Text, [Diagnostic])
readLock root = do
  let path = root </> lockFileName
  present <- doesFileExist path
  if not present
    then pure (emptyLock, Text.empty, [])
    else do
      loaded <- try (TextIO.readFile path) :: IO (Either IOException Text)
      case loaded of
        Left problem -> (,,) emptyLock Text.empty <$> reportCoded "E7201" path Text.empty ("cannot read pudu.lock: " <> Text.pack (show problem))
        Right contents -> case parseLock contents of
          Left problem -> (,,) emptyLock contents <$> reportCoded "E7201" path contents problem
          Right lock -> pure (lock, contents, [])

{-| Where each of these locked packages' modules are, and what is wrong when one
    is not where the lock says.

    Nothing is fetched and nothing is digested here: this runs before every
    compile, and a missing directory is a sentence telling the reader which
    command installs it, not a missing module three files later. -}
installedPackageRoots :: FilePath -> Text -> [LockEntry] -> IO ([FilePath], [Diagnostic])
installedPackageRoots root contents entries = do
  found <- traverse (packageRoot root) entries
  let missing = [renderPackageId (entryName e) | Left e <- found]
  problems <-
    if null missing
      then pure []
      else
        reportCoded "E7202" (root </> lockFileName) contents
          ( "pudu.lock names " <> Text.intercalate ", " missing
              <> " but deps/ does not hold " <> (if length missing == 1 then "it" else "them")
              <> "; run pudu install"
          )
  pure ([r | Right r <- found], problems)

packageRoot :: FilePath -> LockEntry -> IO (Either LockEntry FilePath)
packageRoot root entry = do
  let directory = installDirectory root (entryName entry)
  there <- doesDirectoryExist directory
  if not there
    then pure (Left entry)
    else do
      own <- readManifest directory
      Right <$> sourceDirectoryIn directory own

{-| Where a package's modules are: the `source` its manifest gives, or `src`,
    or the package's own directory when that is not there. -}
sourceDirectoryIn :: FilePath -> Manifest -> IO FilePath
sourceDirectoryIn directory manifest = do
  let source = dropTrailingPathSeparator (resolveAgainst directory (fromMaybe "src" (manifestSource manifest)))
  present <- doesDirectoryExist source
  pure (if present then source else directory)

{-| What a project's dependencies lead to on this machine. -}
data Reached = Reached
  { reachedDirectories :: ![FilePath]
  , reachedSources :: ![FilePath]
  -- ^ The source directory of each of them, in search order.
  , reachedNames :: !(Set.Set PackageId)
  -- ^ The packages named that are not on this machine but in the lock.
  , reachedReads :: !Int
  }

data Lead
  = At !FilePath
  | Named !PackageId

{-| Follow a project's dependencies through the directories they name.

    A directory with a manifest is a package and gives its source directory; the
    packages it depends on follow, after every one named before them. A
    directory without one holds modules itself, and so does the project's own
    directory when the project names it. In a workspace a name may be another
    of its packages, which is used where it is, and any other name leads to what
    the lock says it depends on. Each package is followed once, so packages
    that name one another end. -}
reachedFrom :: Maybe Workspace -> Lock -> FilePath -> Manifest -> IO Reached
reachedFrom workspace (Lock entries) root project = do
  own <- rootKey root
  go own Set.empty Set.empty (leads root project)
 where
  needs = Map.fromList [(entryName e, [p | Right p <- map parsePackageId (entryDependencies e)]) | e <- entries]
  go _ _ names [] = pure (Reached [] [] names 0)
  go own seen names (Named package : rest)
    | Set.member package names = go own seen names rest
    | otherwise = do
        here <- maybe (pure Nothing) (`packageNamed` package) workspace
        case here of
          Just found -> go own seen names (At (packageDirectory found) : rest)
          Nothing -> go own seen (Set.insert package names) (rest <> map Named (Map.findWithDefault [] package needs))
  go own seen names (At directory : rest) = do
    key <- rootKey directory
    described <- doesFileExist (directory </> "pudu.toml")
    if Set.member key seen
      then go own seen names rest
      else if described && key /= own
        then do
          manifest <- readManifest directory
          source <- sourceDirectoryIn directory manifest
          more <- go own (Set.insert key seen) names (rest <> leads directory manifest)
          pure (more{reachedDirectories = directory : reachedDirectories more, reachedSources = source : reachedSources more, reachedReads = reachedReads more + 1})
        else do
          more <- go own (Set.insert key seen) names rest
          pure (more{reachedSources = directory : reachedSources more})
  leads base manifest = mapMaybe (lead base) (manifestDependencies manifest)
  lead base dependency = case dependencyPath dependency of
    Just path -> Just (At (resolveAgainst base path))
    Nothing
      | isJust workspace -> either (const Nothing) (Just . Named) (parsePackageId (dependencyName dependency))
      | otherwise -> Nothing

{-| The locked packages a project may import: all of its own lock, and in a
    workspace those its own dependencies lead to, so that a package cannot come
    to need what only another one declares. -}
lockedFor :: Maybe Workspace -> Reached -> Lock -> [LockEntry]
lockedFor workspace reached (Lock entries) = case workspace of
  Nothing -> entries
  Just _ -> filter ((`Set.member` reachedNames reached) . entryName) entries

existing :: [FilePath] -> IO [FilePath]
existing [] = pure []
existing (path : rest) = do
  there <- doesDirectoryExist path
  remaining <- existing rest
  pure (if there then path : remaining else remaining)

{-| The roots a project adds after the compile's own source root, each directory
    once and in search order. Directories are compared by canonical path, so
    `src`, `src/`, an absolute spelling, and a self dependency such as
    `src = "src"` are one root, and the compile root is never searched twice. -}
beyondSourceRoot :: FilePath -> [FilePath] -> IO [FilePath]
beyondSourceRoot sourceRoot paths = do
  own <- rootKey sourceRoot
  keyed <- traverse (\path -> (,) path <$> rootKey path) paths
  pure (go (Set.singleton own) keyed)
 where
  go _ [] = []
  go seen ((path, key) : rest)
    | Set.member key seen = go seen rest
    | otherwise = path : go (Set.insert key seen) rest

rootKey :: FilePath -> IO FilePath
rootKey path = do
  resolved <- try (canonicalizePath path) :: IO (Either IOException FilePath)
  absolute <- either (const (makeAbsolute path)) pure resolved
  pure (dropTrailingPathSeparator (normalise absolute))

distinct :: [FilePath] -> [FilePath]
distinct = go Set.empty
 where
  go _ [] = []
  go seen (path : rest)
    | Set.member path seen = go seen rest
    | otherwise = path : go (Set.insert path seen) rest

resolveAgainst :: FilePath -> FilePath -> FilePath
resolveAgainst root path
  | isAbsolute path = normalise path
  | otherwise = normalise (root </> path)

manifestVersionDiagnostics :: FilePath -> IO [Diagnostic]
manifestVersionDiagnostics sourceRoot =
  manifestSnapshotDiagnostics <$> readManifestSnapshot sourceRoot

manifestReadFailure :: FilePath -> IOException -> IO [Diagnostic]
manifestReadFailure path problem =
  reportManifest path Text.empty ("cannot read project manifest: " <> Text.pack (show problem))

versionDiagnostics :: FilePath -> Text -> Manifest -> IO [Diagnostic]
versionDiagnostics path contents manifest = case manifestLanguage manifest of
  Nothing -> pure []
  Just constraint -> case acceptsLanguage constraint of
    Left problem -> reportManifest path contents ("invalid package.language: " <> problem)
    Right True -> pure []
    Right False -> reportManifest path contents
      ("package.language requires " <> constraint <> "; this compiler is " <> versionText)

reportManifest :: FilePath -> Text -> Text -> IO [Diagnostic]
reportManifest = reportCoded "E2090"

reportCoded :: Text -> FilePath -> Text -> Text -> IO [Diagnostic]
reportCoded code path contents message = do
  source <- newSource (SourceName (Text.pack path)) contents
  pure (maybeToList $ do
    known <- mkDiagnosticCode code
    diagnostic known Error (emptySpan source) message)

{-| Recursively discovers and merges `[native.ios]` and `[native.android]`
    declarations from the project root, all path dependencies, and all locked
    packages in `deps/`. Relative file paths are resolved against each
    declaring package root and rejected if they escape that package. -}
collectNativePlugins :: FilePath -> IO NativePluginConfig
collectNativePlugins projectRoot = collectNativePluginsFor projectRoot []

{-| Like `collectNativePlugins`, but when `usedSourceFiles` is non-empty,
    prunes dependency packages whose directories contain none of the compiled
    program's reachable source files (the root project is always included). -}
collectNativePluginsFor :: FilePath -> [FilePath] -> IO NativePluginConfig
collectNativePluginsFor projectRoot usedSourceFiles = do
  usedKeys <- traverse rootKey usedSourceFiles
  (_, configs) <- walk usedKeys True Set.empty projectRoot
  pure (mergeNativeConfigs configs)
 where
  packageReachable _ True _ = True
  packageReachable [] _ _ = True
  packageReachable usedKeys False pkgKey =
    let prefix = pkgKey <> "/"
     in any (\u -> u == pkgKey || prefix `isPrefixOf` u) usedKeys

  hasNativeContent cfg =
    not (null (nativeIosSources cfg)) || not (null (nativeIosSwift cfg))
      || not (null (nativeIosFrameworks cfg)) || not (null (nativeIosXcframeworks cfg))
      || not (null (nativeIosLibs cfg)) || not (null (nativeIosSymbols cfg))
      || not (null (nativeIosPlistFragments cfg)) || not (null (nativeIosEntitlementsFragments cfg))
      || not (null (nativeAndroidCSources cfg)) || not (null (nativeAndroidJavaSources cfg))
      || not (null (nativeAndroidJars cfg)) || not (null (nativeAndroidAars cfg))
      || not (null (nativeAndroidLibs cfg)) || not (null (nativeAndroidSymbols cfg))
      || not (null (nativeAndroidPermissions cfg)) || not (null (nativeAndroidManifestFragments cfg))

  walk usedKeys isRoot seen dir = do
    key <- rootKey dir
    if Set.member key seen || not (packageReachable usedKeys isRoot key)
      then pure (seen, [])
      else do
        let seen' = Set.insert key seen
        manifest <- readManifest dir
        let resolved = resolveNativeConfig dir (manifestNative manifest)
            pkgLabel = maybe (Text.pack (lastSegment key)) id (manifestName manifest)
            own = if hasNativeContent resolved then resolved{nativePluginNames = [pkgLabel]} else resolved
        pathDeps <- traverse (findDepPackageRoot dir) (mapMaybe dependencyPath (manifestDependencies manifest))
        lockDeps <- if isRoot then rootPackages dir manifest else pure []
        let children = mapMaybe id pathDeps <> lockDeps
        (seenFinal, childConfigs) <- foldWalk usedKeys seen' children
        pure (seenFinal, own : childConfigs)

  lastSegment p = case reverse (splitDirectories p) of
    x : _ -> x
    [] -> p

  foldWalk _ seen [] = pure (seen, [])
  foldWalk usedKeys seen (d : ds) = do
    (seen1, c1) <- walk usedKeys False seen d
    (seen2, c2) <- foldWalk usedKeys seen1 ds
    pure (seen2, c1 <> c2)

  findDepPackageRoot base rel = do
    let candidate = resolveAgainst base rel
    hasHere <- doesFileExist (candidate </> "pudu.toml")
    if hasHere
      then pure (Just candidate)
      else do
        let parent = takeDirectory candidate
        hasParent <- doesFileExist (parent </> "pudu.toml")
        pure (if hasParent && parent /= candidate then Just parent else Nothing)

  -- What the project depends on by name: installed, or beside it in its workspace.
  rootPackages base manifest = do
    workspace <- enclosingWorkspace base manifest
    let shared = maybe base workspaceRoot workspace
    (lock, _, _) <- readLock shared
    reached <- reachedFrom workspace lock base manifest
    installed <- existing [installDirectory shared (entryName e) | e <- lockedFor workspace reached lock]
    pure (reachedDirectories reached <> installed)

  resolveNativeConfig pkgRoot cfg = NativePluginConfig
    { nativePluginNames = []
    , nativeIosSources = mapMaybe (safePackageFile pkgRoot) (nativeIosSources cfg)
    , nativeIosSwift = mapMaybe (safePackageFile pkgRoot) (nativeIosSwift cfg)
    , nativeIosFrameworks = nativeIosFrameworks cfg
    , nativeIosXcframeworks = mapMaybe (safePackageFile pkgRoot) (nativeIosXcframeworks cfg)
    , nativeIosLibs = mapMaybe (safePackageFile pkgRoot) (nativeIosLibs cfg)
    , nativeIosSymbols = nativeIosSymbols cfg
    , nativeIosPlistFragments = mapMaybe (safePackageFile pkgRoot) (nativeIosPlistFragments cfg)
    , nativeIosEntitlementsFragments = mapMaybe (safePackageFile pkgRoot) (nativeIosEntitlementsFragments cfg)
    , nativeAndroidCSources = mapMaybe (safePackageFile pkgRoot) (nativeAndroidCSources cfg)
    , nativeAndroidJavaSources = mapMaybe (safePackageFile pkgRoot) (nativeAndroidJavaSources cfg)
    , nativeAndroidJars = mapMaybe (safePackageFile pkgRoot) (nativeAndroidJars cfg)
    , nativeAndroidAars = mapMaybe (safePackageFile pkgRoot) (nativeAndroidAars cfg)
    , nativeAndroidLibs = mapMaybe (safePackageFile pkgRoot) (nativeAndroidLibs cfg)
    , nativeAndroidSymbols = nativeAndroidSymbols cfg
    , nativeAndroidPermissions = nativeAndroidPermissions cfg
    , nativeAndroidManifestFragments = mapMaybe (safePackageFile pkgRoot) (nativeAndroidManifestFragments cfg)
    }

  safePackageFile pkgRoot rel
    | null rel || isAbsolute rel || ".." `elem` splitDirectories (normalise rel) = Nothing
    | otherwise = Just (normalise (pkgRoot </> rel))

  mergeNativeConfigs cfgs = NativePluginConfig
    { nativePluginNames = distinctText (concatMap nativePluginNames cfgs)
    , nativeIosSources = distinct (concatMap nativeIosSources cfgs)
    , nativeIosSwift = distinct (concatMap nativeIosSwift cfgs)
    , nativeIosFrameworks = distinctText (concatMap nativeIosFrameworks cfgs)
    , nativeIosXcframeworks = distinct (concatMap nativeIosXcframeworks cfgs)
    , nativeIosLibs = distinct (concatMap nativeIosLibs cfgs)
    , nativeIosSymbols = distinctText (concatMap nativeIosSymbols cfgs)
    , nativeIosPlistFragments = distinct (concatMap nativeIosPlistFragments cfgs)
    , nativeIosEntitlementsFragments = distinct (concatMap nativeIosEntitlementsFragments cfgs)
    , nativeAndroidCSources = distinct (concatMap nativeAndroidCSources cfgs)
    , nativeAndroidJavaSources = distinct (concatMap nativeAndroidJavaSources cfgs)
    , nativeAndroidJars = distinct (concatMap nativeAndroidJars cfgs)
    , nativeAndroidAars = distinct (concatMap nativeAndroidAars cfgs)
    , nativeAndroidLibs = distinct (concatMap nativeAndroidLibs cfgs)
    , nativeAndroidSymbols = distinctText (concatMap nativeAndroidSymbols cfgs)
    , nativeAndroidPermissions = distinctText (concatMap nativeAndroidPermissions cfgs)
    , nativeAndroidManifestFragments = distinct (concatMap nativeAndroidManifestFragments cfgs)
    }

  distinctText = go Set.empty
   where
    go _ [] = []
    go s (t : ts)
      | Set.member t s = go s ts
      | otherwise = t : go (Set.insert t s) ts
