{-| @Package.Install — make `deps/` and `pudu.lock` say what `pudu.toml` asks

    One function does the work of every command that changes dependencies:
    read the manifest, turn each dependency into what it asks for, choose one
    version of every package, check that the chosen packages can share a
    program, write the lock, and bring `deps/` into line with it. The commands
    differ only in how they change the manifest first and which locked choices
    they let go of.

    Dependencies are expanded, fetched, and copied concurrently, and each
    step is reported to `optionProgress`.

    Nothing is written until everything is known to fit. A failure leaves the
    manifest's caller to restore its edit, the lock as it was, and `deps/`
    untouched. -}
module Pudu.Package.Install
  ( Options (..)
  , defaultOptions
  , Project (..)
  , openProject
  , Outcome (..)
  , Change (..)
  , synchronise
  , sourceDirectoryOf
  ) where

import Control.Exception (IOException, try)
import Control.Monad (filterM, forM, forM_, unless, when)
import Data.List (sortOn)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Compiler.Manifest
  ( Dependency (..)
  , DependencySource (..)
  , Manifest (..)
  , findManifestRoot
  , parseManifest
  , readManifest
  , sourceDirectoryIn
  )
import Pudu.Package.Concurrent (concurrentLimit, forConcurrently)
import Pudu.Package.Digest (cachedTreeDigest, copyTree, renderTreeProblem, treeDigest, treeFingerprint)
import Pudu.Package.Expand (Expansion (..), expandDependencies)
import Pudu.Package.Git (GitSession, newGitSession)
import Pudu.Package.GitHubIndex (releaseSource, repositoryUrl)
import Pudu.Package.Identity
  ( PackageId (..)
  , defaultRoot
  , installDirectory
  , parsePackageId
  , renderPackageId
  , reservedRoots
  )
import Pudu.Package.ProjectFile (readProjectFile)
import Pudu.Package.Lock (Lock (..), LockEntry (..), emptyLock, lockFileName, parseLock, renderLock)
import Pudu.Package.Progress (Event (..), Progress, emit, silentProgress)
import Pudu.Package.Solve
  ( Node (..)
  , NodeSource (..)
  , Preference (..)
  , Registry (..)
  , solve
  )
import Pudu.Package.Workspace (Workspace (..), WorkspacePackage (..), enclosingWorkspace, workspacePackagesOf)
import System.Directory
  ( canonicalizePath
  , createDirectoryIfMissing
  , doesDirectoryExist
  , doesFileExist
  , getCurrentDirectory
  , listDirectory
  , removeDirectoryRecursive
  , renameDirectory
  , renameFile
  )
import System.FilePath (takeDirectory, (</>))

data Options = Options
  { optionOffline :: !Bool
  , optionLocked :: !Bool
  , optionRefresh :: !(PackageId -> Bool)
  , optionProgress :: !Progress
  , optionGit :: !(Maybe GitSession)
  -- ^ Git session shared with the caller; a new one is opened when absent.
  }

defaultOptions :: Options
defaultOptions = Options False False (const False) silentProgress Nothing

data Project = Project
  { projectRoot :: !FilePath
  , projectManifestText :: !Text
  , projectManifest :: !Manifest
  , projectLock :: !Lock
  , projectWorkspace :: !(Maybe Workspace)
  -- ^ The workspace it belongs to, which holds the lock and `deps/`.
  }

{-| The project the current directory is in, with its lock. -}
openProject :: IO (Either Text Project)
openProject = do
  here <- getCurrentDirectory
  found <- findManifestRoot here
  case found of
    Nothing -> pure (Left "there is no pudu.toml here or above; run pudu init to start a project")
    Just root -> do
      loaded <- readProjectFile (root </> "pudu.toml")
      either (pure . Left) (openAt root) loaded
 where
  openAt root text = do
      let manifest = parseManifest text
      workspace <- enclosingWorkspace root manifest
      let lockPath = maybe root workspaceRoot workspace </> lockFileName
      present <- doesFileExist lockPath
      locked <-
        if present
          then (>>= parseLock) <$> readProjectFile lockPath
          else pure (Right emptyLock)
      pure $ case locked of
        Left problem -> Left (problem <> "; delete pudu.lock and run pudu install to write a new one")
        Right lock -> Right (Project root text manifest lock workspace)

data Change
  = Added !PackageId !Text
  | Removed !PackageId !Text
  | Moved !PackageId !Text !Text
  deriving stock (Eq, Show)

data Outcome = Outcome
  { outcomeChanges :: ![Change]
  , outcomeLock :: !Lock
  , outcomeLockWritten :: !Bool
  , outcomeInstalled :: !Int
  , outcomeRoots :: ![(PackageId, Text)]
  , outcomeVersions :: ![(PackageId, Text)]
  }

{-| Bring the lock and `deps/` into line with a manifest's text. For a package of
    a workspace they are the workspace's, and answer every package in it, with
    one version of each dependency among them all. -}
synchronise :: Registry -> Options -> FilePath -> Text -> Lock -> IO (Either Text Outcome)
synchronise registry given project manifestText oldLock = do
  let edited = parseManifest manifestText
  workspace <- enclosingWorkspace project edited
  members <- maybe (pure (Right [])) (editedPackages project edited) workspace
  case members of
    Left problem -> pure (Left problem)
    Right packages -> do
      keyed <- forM packages (\package -> (, package) <$> canonicalizePath (packageDirectory package))
      let named = [Dependency (renderPackageId (packageId package)) (PathSource place) 0 | (place, package) <- keyed]
          top = maybe edited workspaceManifest workspace
          unnamed = if any ((== maybe project workspaceRoot workspace) . packageDirectory) packages then [] else manifestDependencies top
          manifest = if null packages then edited else top{manifestName = Nothing, manifestRoot = Nothing}
      synchroniseAll registry given (maybe project workspaceRoot workspace) manifest (named <> unnamed) (Map.fromList keyed) oldLock

{-| A workspace's packages, the one being changed as its new text has it. -}
editedPackages :: FilePath -> Manifest -> Workspace -> IO (Either Text [WorkspacePackage])
editedPackages project edited workspace = do
  own <- canonicalizePath project
  listed <- workspacePackagesOf workspace
  case listed of
    Left problem -> pure (Left problem)
    Right packages -> Right <$> forM packages (\package -> do
      place <- canonicalizePath (packageDirectory package)
      pure (if place == own then package{packageManifest = edited} else package))

synchroniseAll :: Registry -> Options -> FilePath -> Manifest -> [Dependency] -> Map.Map FilePath WorkspacePackage -> Lock -> IO (Either Text Outcome)
synchroniseAll registry given root manifest dependencies packages oldLock = do
  session <- maybe (newGitSession (optionOffline given) (optionProgress given)) pure (optionGit given)
  let options = given{optionGit = Just session}
      preference = Preference (Map.fromList [(entryName e, entryVersion e) | e <- lockEntries oldLock]) (optionRefresh options)
  expanded <- expandDependencies (Expansion session oldLock (optionRefresh options) packages) root dependencies
  case expanded of
    Left problem -> pure (Left problem)
    Right wants -> do
      solved <- solve registry preference [("pudu.toml", package, want) | (package, want) <- wants]
      case solved of
        Left problem -> pure (Left problem)
        Right nodes -> do
          emit (optionProgress options) (Resolved (length nodes))
          contents <- forConcurrently concurrentLimit nodes (contentOf registry)
          case sequence contents of
            Left problem -> pure (Left problem)
            Right located -> do
              checked <- checkShared manifest located
              case checked of
                Left problem -> pure (Left problem)
                Right () -> do
                  entries <- forConcurrently concurrentLimit [(n, d) | (n, Just d) <- located] (entryFor registry)
                  case sequence entries >>= \new -> new <$ unchangedContent (optionRefresh options) oldLock new of
                    Left problem -> pure (Left problem)
                    Right lockEntriesNew -> finish options root oldLock (Lock (sortOn (renderPackageId . entryName) lockEntriesNew)) located

finish :: Options -> FilePath -> Lock -> Lock -> [(Node, Maybe FilePath)] -> IO (Either Text Outcome)
finish options root oldLock newLock located = do
  let changed = renderLock newLock /= renderLock oldLock
      changes = difference oldLock newLock
  if changed && optionLocked options
    then
      pure
        ( Left
            ( "--locked was given, and pudu.lock does not match pudu.toml:\n"
                <> Text.unlines (map (("  " <>) . describeChange) changes)
                <> "run pudu install without --locked to update it"
            )
        )
    else do
      let writeLock = when changed $ do
            let path = root </> lockFileName
            TextIO.writeFile (path <> ".partial") (renderLock newLock)
            renameFile (path <> ".partial") path
      installed <- materialise (optionProgress options) root newLock (Map.fromList [(nodeId n, d) | (n, Just d) <- located]) writeLock
      case installed of
        Left problem -> pure (Left problem)
        Right count ->
          pure
            ( Right
                Outcome
                  { outcomeChanges = changes
                  , outcomeLock = newLock
                  , outcomeLockWritten = changed
                  , outcomeInstalled = count
                  , outcomeVersions = [(nodeId n, nodeVersion n) | (n, _) <- located]
                  , outcomeRoots = [(nodeId n, nodeRoot n) | (n, _) <- located, not (Text.null (nodeRoot n))]
                  }
            )

describeChange :: Change -> Text
describeChange change = case change of
  Added package version -> "+ " <> renderPackageId package <> " " <> version
  Removed package version -> "- " <> renderPackageId package <> " " <> version
  Moved package old new -> "~ " <> renderPackageId package <> " " <> old <> " -> " <> new

difference :: Lock -> Lock -> [Change]
difference (Lock old) (Lock new) =
  [Added (entryName e) (entryVersion e) | e <- new, Map.notMember (entryName e) before]
    <> [Removed (entryName e) (entryVersion e) | e <- old, Map.notMember (entryName e) after]
    <> [ Moved (entryName e) (entryVersion o) (entryVersion e)
       | e <- new
       , Just o <- [Map.lookup (entryName e) before]
       , entryVersion o /= entryVersion e || entrySource o /= entrySource e
       ]
 where
  before = byName old
  after = byName new
  byName entries = Map.fromList [(entryName e, e) | e <- entries]

{-| Refuse files that are not the ones the lock recorded. An entry that still
    names the version and source it did holds the same files, so its checksum
    may not change; an entry that moved, or that `refresh` selects, is recorded
    anew. -}
unchangedContent :: (PackageId -> Bool) -> Lock -> [LockEntry] -> Either Text ()
unchangedContent refresh (Lock old) new = case differing of
  [] -> Right ()
  _ -> Left (Text.intercalate "\n" (map explain differing) <> "\nnothing was installed")
 where
  recorded = Map.fromList [(entryName e, e) | e <- old]
  differing =
    [ (was, now)
    | now <- new
    , not (refresh (entryName now))
    , Just was <- [Map.lookup (entryName now) recorded]
    , entryVersion was == entryVersion now
    , entrySource was == entrySource now
    , entryChecksum was /= entryChecksum now
    ]
  explain (was, now) =
    let name = renderPackageId (entryName now)
     in "the files of " <> name <> " have digest " <> entryChecksum now <> ", and pudu.lock records " <> entryChecksum was
          <> "; if the lock is wrong, run pudu update " <> name <> " to record it again"

{-| Where a chosen package's files are, or nothing for a directory used in place. -}
contentOf :: Registry -> Node -> IO (Either Text (Node, Maybe FilePath))
contentOf registry node = case nodeSource node of
  FromPath _ -> pure (Right (node, Nothing))
  FromGit _ _ directory -> pure (Right (node, Just directory))
  FromRegistry _ commit inside -> fmap (\d -> (node, Just d)) <$> registryFetch registry (nodeId node) commit inside

entryFor :: Registry -> (Node, FilePath) -> IO (Either Text LockEntry)
entryFor _ (node, directory) = do
  (source, checksum) <- case nodeSource node of
    FromRegistry base commit inside -> do
      digest <- cachedTreeDigest directory
      pure (Right (releaseSource (repositoryUrl base (nodeId node)) inside commit), either (Left . renderTreeProblem) Right digest)
    FromGit url commit _ -> do
      digest <- cachedTreeDigest directory
      pure (Right (url <> "#" <> commit), either (Left . renderTreeProblem) Right digest)
    FromPath path -> pure (Left ("a directory is not locked: " <> Text.pack path), Left "")
  pure $ do
    s <- source
    c <- checksum
    Right (LockEntry (nodeId node) (nodeVersion node) s c (nodeRoot node) (map renderPackageId (nodeDependencies node)))

{-| Whether the chosen packages can share one program.

    Each owns a module root, and no two — nor the project itself — may own the
    same one. None may ship a module under a root the compiler owns: that
    includes a directory named by path when it is a package with its own
    manifest, and not a plain directory of the project's own modules, which may
    shadow a standard module deliberately. -}
checkShared :: Manifest -> [(Node, Maybe FilePath)] -> IO (Either Text ())
checkShared manifest located = do
  let own = case manifestName manifest >>= either (const Nothing) Just . parsePackageId of
        Just identity -> [("the project itself", maybe (defaultRoot identity) id (manifestRoot manifest))]
        Nothing -> maybe [] (\r -> [("the project itself", r)]) (manifestRoot manifest)
      claims = own <> [(renderPackageId (nodeId n), nodeRoot n) | (n, _) <- located, not (Text.null (nodeRoot n))]
      owners = Map.fromListWith (<>) [(r, [who]) | (who, r) <- claims]
      clashes = [(r, whos) | (r, whos) <- Map.toList owners, length whos > 1]
  let packaged = [(n, d) | (n, Just d) <- located] <> [(n, d) | (n, Nothing) <- located, FromPath d <- [nodeSource n], not (Text.null (nodeRoot n))]
  shipped <- forM packaged $ \(node, directory) -> do
    source <- sourceDirectoryOf directory
    offending <- filterM (doesDirectoryExist . (source </>) . Text.unpack) reservedRoots
    pure [(renderPackageId (nodeId node), r) | r <- offending]
  pure $ case (clashes, concat shipped) of
    ((root, whos) : _, _) ->
      Left
        ( Text.intercalate " and " (reverse whos) <> " both own the module root " <> root
            <> "; a program can use only one package for each root"
        )
    ([], (who, root) : _) ->
      Left (who <> " ships modules under " <> root <> ", which belongs to the compiler; it cannot be installed")
    ([], []) -> Right ()

{-| Where the modules of the package in a directory are. -}
sourceDirectoryOf :: FilePath -> IO FilePath
sourceDirectoryOf directory = readManifest directory >>= sourceDirectoryIn directory

{-| Make `deps/` hold exactly the locked packages, and run `commit` (which
    writes the lock) once every package is known to install.

    Each installed package has a `.installed` marker holding the locked
    checksum, the tree digest, and the fingerprint. A package is kept when the
    checksum matches and either the fingerprint matches or the recomputed tree
    digest matches. Every other package is first copied into
    `<destination>.partial`; for a git package the digest of the copied files
    must equal the locked checksum. If any copy fails, every staged copy is
    removed and nothing else changes. Otherwise `commit` runs, each staged
    copy replaces its destination by rename, and entries in `deps/` the lock
    does not name are removed. -}
materialise :: Progress -> FilePath -> Lock -> Map.Map PackageId FilePath -> IO () -> IO (Either Text Int)
materialise progress root (Lock entries) contents commit = do
  staged <- forConcurrently concurrentLimit entries $ \entry -> do
    let destination = installDirectory root (entryName entry)
        marker = destination </> ".installed"
    fresh <- isFresh destination marker (entryChecksum entry)
    if fresh
      then do
        emit progress (UpToDate (entryName entry))
        pure (Right Nothing)
      else case Map.lookup (entryName entry) contents of
        Nothing -> pure (Left (renderPackageId (entryName entry) <> " is locked but its files are not available"))
        Just from -> do
          emit progress (CopyStarted (entryName entry) (entryVersion entry))
          let staging = destination <> ".partial"
          leftover <- doesDirectoryExist staging
          when leftover (removeDirectoryRecursive staging)
          createDirectoryIfMissing True (takeDirectory destination)
          copied <- copyTree from staging
          case copied of
            Left problem -> pure (Left (renderTreeProblem problem))
            Right digest
              | any (`Text.isPrefixOf` entrySource entry) ["git+", "github+"] && digest /= entryChecksum entry ->
                  pure
                    ( Left
                        ( "the files of " <> renderPackageId (entryName entry) <> " have digest " <> digest
                            <> ", and pudu.lock records " <> entryChecksum entry
                            <> "; nothing was installed"
                        )
                    )
              | otherwise -> do
                  writeMarker (staging </> ".installed") (entryChecksum entry) digest staging
                  pure (Right (Just (entryName entry, staging, destination)))
  case sequence staged of
    Left problem -> do
      forM_ entries $ \entry -> do
        let staging = installDirectory root (entryName entry) <> ".partial"
        leftover <- doesDirectoryExist staging
        when leftover (removeDirectoryRecursive staging)
      pure (Left problem)
    Right results -> do
      commit
      let swaps = [swap | Just swap <- results]
      forM_ swaps $ \(package, staging, destination) -> do
        replaceDirectory staging destination
        emit progress (CopyFinished package)
      pruned <- prune root [installDirectory root (entryName e) | e <- entries]
      pure (length swaps <$ pruned)

{-| Move a directory into place, replacing what was there: the old one is
    renamed aside first and removed after the new one has its name. -}
replaceDirectory :: FilePath -> FilePath -> IO ()
replaceDirectory staging destination = do
  exists <- doesDirectoryExist destination
  let aside = destination <> ".replaced"
  leftover <- doesDirectoryExist aside
  when leftover (removeDirectoryRecursive aside)
  when exists (renameDirectory destination aside)
  renameDirectory staging destination
  when exists (removeDirectoryRecursive aside)

isFresh :: FilePath -> FilePath -> Text -> IO Bool
isFresh destination marker checksum = do
  current <- readMarker marker
  case current of
    Just (recorded, digest, fingerprint) | recorded == checksum -> do
      now <- treeFingerprint destination
      if now == Right fingerprint
        then pure True
        else do
          hashed <- treeDigest destination
          if hashed == Right digest
            then True <$ writeMarker marker checksum digest destination
            else pure False
    _ -> pure False

writeMarker :: FilePath -> Text -> Text -> FilePath -> IO ()
writeMarker marker checksum digest destination = do
  fingerprint <- either (const "") id <$> treeFingerprint destination
  TextIO.writeFile marker (checksum <> "\n" <> digest <> "\n" <> fingerprint <> "\n")

readMarker :: FilePath -> IO (Maybe (Text, Text, Text))
readMarker path = do
  present <- doesFileExist path
  if not present
    then pure Nothing
    else do
      loaded <- try (TextIO.readFile path) :: IO (Either IOException Text)
      pure $ case fmap Text.lines loaded of
        Right [checksum, digest, fingerprint] -> Just (checksum, digest, fingerprint)
        Right [checksum, digest] -> Just (checksum, digest, "")
        _ -> Nothing

prune :: FilePath -> [FilePath] -> IO (Either Text ())
prune root kept = do
  let deps = root </> "deps"
  exists <- doesDirectoryExist deps
  if not exists
    then pure (Right ())
    else do
      top <- listDirectory deps
      forM_ top $ \name -> do
        let path = deps </> name
        isDirectory <- doesDirectoryExist path
        when isDirectory $
          if take 1 name == "@"
            then do
              inner <- listDirectory path
              forM_ inner $ \project -> do
                let full = path </> project
                unless (full `elem` kept) (removeDirectoryRecursive full)
              remaining <- listDirectory path
              when (null remaining) (removeDirectoryRecursive path)
            else unless (path `elem` kept) (removeDirectoryRecursive path)
      pure (Right ())
