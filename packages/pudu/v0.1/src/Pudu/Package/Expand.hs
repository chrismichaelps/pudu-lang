{-| @Package.Expand — what a manifest's dependencies ask the solver for

    A registry dependency stays a requirement. A repository or a directory is
    read before solving, because what it contains does not depend on anything
    else chosen. Reading goes in rounds: every source a round names is read
    side by side, and what they depend on is the next round. A source is read
    once however many packages name it.

    A directory is known by its canonical path, so the spellings of one
    directory are one package. A package from a repository may name only a
    directory of that repository, which is read at the same revision: any
    other would be on the machine of whoever published it. -}
module Pudu.Package.Expand
  ( Expansion (..)
  , expandDependencies
  ) where

import Control.Monad (foldM)
import Data.Graph (SCC (..), stronglyConnComp)
import qualified Data.Map.Lazy as Lazy
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler.Manifest
  ( Dependency (..)
  , DependencySource (..)
  , Manifest (..)
  , parseManifest
  )
import Pudu.Package.Concurrent (concurrentLimit, forConcurrently)
import Pudu.Package.Git (GitCheckout (..), GitSession, checkoutGit)
import Pudu.Package.Identity (PackageId, defaultRoot, parsePackageId, renderPackageId, validRoot)
import Pudu.Package.Lock (Lock, LockEntry (..), findEntry)
import Pudu.Package.Solve (NodeSource (..), Want (..))
import Pudu.Package.ProjectFile (readProjectFile)
import Pudu.Package.Workspace (WorkspacePackage (..))
import System.Directory (canonicalizePath, doesDirectoryExist, doesFileExist)
import System.FilePath (dropTrailingPathSeparator, isAbsolute, joinPath, normalise, splitDirectories, (</>))

{-| What reading a project's dependencies needs to know. -}
data Expansion = Expansion
  { expansionSession :: !GitSession
  , expansionLock :: !Lock
  , expansionRefresh :: !(PackageId -> Bool)
  -- ^ Whether a repository's revision is resolved again rather than taken
  -- from the lock.
  , expansionWorkspace :: !(Map.Map FilePath WorkspacePackage)
  -- ^ The packages of the project's workspace, by canonical directory.
  }

{-| Where a fixed dependency comes from. -}
data Origin
  = Directory !FilePath
  | Repository !Text !(Maybe Text) !FilePath
  deriving stock (Eq, Ord)

{-| One source to read, under the name its dependent gives it. -}
data Key = Key !PackageId !Origin
  deriving stock (Eq, Ord)

data Reference
  = Required !Text
  | Fixed !Named

{-| A source as one dependent names it: the key, the prefix a message about
    reading it carries, and the packages that lead to it. -}
data Named = Named
  { namedKey :: !Key
  , namedAt :: !Text
  , namedChain :: !Text
  }

{-| A manifest whose dependencies are being read. -}
data Reader = Reader
  { readerDirectory :: !FilePath
  , readerRepository :: !(Maybe (Text, Maybe Text, FilePath))
  -- ^ The repository, revision and directory in it a manifest came from, for
  -- one that is not on this machine.
  , readerChain :: !Text
  -- ^ The packages that lead here, as a message prefix.
  }

{-| A source that was read, with what it depends on. -}
data Loaded = Loaded
  { loadedSource :: !NodeSource
  , loadedVersion :: !Text
  , loadedRoot :: !Text
  , loadedReferences :: ![(PackageId, Reference)]
  }

{-| Each dependency of the project in a directory as what it asks for. -}
expandDependencies :: Expansion -> FilePath -> [Dependency] -> IO (Either Text [(PackageId, Want)])
expandDependencies expansion root dependencies = do
  classified <- classifyAll expansion (Reader root Nothing "") dependencies
  followed <- either (pure . Left) (follow expansion Map.empty . sourcesOf) classified
  pure $ do
    top <- classified
    known <- followed
    acyclic known
    let wants = Lazy.map wantOf known
        wantOf loaded =
          WantFixed (loadedSource loaded) (loadedVersion loaded) (loadedRoot loaded)
            [(renderPackageId package, want) | (package, want) <- asked (loadedReferences loaded)]
        asked references = concatMap one references
        one (package, reference) = case reference of
          Required requirement -> [(package, WantRelease requirement)]
          Fixed named -> [(package, want) | Just want <- [Lazy.lookup (namedKey named) wants]]
    Right (asked top)

sourcesOf :: [(PackageId, Reference)] -> [Named]
sourcesOf references = [named | (_, Fixed named) <- references]

{-| Read every source reachable from the ones named, a round at a time. -}
follow :: Expansion -> Map.Map Key Loaded -> [Named] -> IO (Either Text (Map.Map Key Loaded))
follow expansion known names
  | Map.null fresh = pure (Right known)
  | otherwise = do
      results <- forConcurrently concurrentLimit (Map.elems fresh) $ \named ->
        fmap ((,) (namedKey named)) <$> load expansion named
      case sequence results of
        Left problem -> pure (Left problem)
        Right loaded -> follow expansion (Map.union known (Map.fromList loaded)) (concatMap (sourcesOf . loadedReferences . snd) loaded)
 where
  fresh = Map.fromListWith (\_ first -> first) [(namedKey named, named) | named <- names] `Map.difference` known

classifyAll :: Expansion -> Reader -> [Dependency] -> IO (Either Text [(PackageId, Reference)])
classifyAll expansion reader dependencies = sequence <$> mapM (classify expansion reader) dependencies

classify :: Expansion -> Reader -> Dependency -> IO (Either Text (PackageId, Reference))
classify expansion reader dependency = case parsePackageId key of
  Left problem -> pure (Left (at <> problem))
  Right package ->
    let fixed origin = settled package origin
        settled known origin = Right (known, Fixed (Named (Key known origin) at (readerChain reader <> renderPackageId known <> arrow)))
        -- A package of the workspace is known by the name it gives itself.
        directoryOf place = settled (maybe package packageId (Map.lookup place (expansionWorkspace expansion))) (Directory place)
     in case dependencySource dependency of
          UnreadableSource reason -> pure (Left (at <> key <> ": " <> reason))
          RegistrySource requirement -> pure (Right (package, Required requirement))
          GitSource url revision inside -> pure (fixed (Repository url revision inside))
          PathSource path
            | Just (url, revision, inside) <- readerRepository reader -> pure $ case besides inside path of
                Just directory -> fixed (Repository url revision directory)
                Nothing -> Left (readerChain reader <> key <> " names " <> Text.pack path <> ", which is outside the repository it came from")
            | otherwise -> do
                let directory = normalise (if isAbsolute path then path else readerDirectory reader </> path)
                exists <- doesDirectoryExist directory
                if exists
                  then directoryOf <$> canonicalizePath directory
                  else pure (Left (at <> key <> " names " <> Text.pack directory <> ", which does not exist"))
 where
  key = dependencyName dependency
  at = readerChain reader <> "pudu.toml:" <> Text.pack (show (dependencyLine dependency)) <> ": "

{-| A directory of a repository named by path from another, or nothing when the
    path leaves the repository. -}
besides :: FilePath -> FilePath -> Maybe FilePath
besides from path
  | isAbsolute path = Nothing
  | otherwise = joinPath . reverse <$> foldM step (reverse (segments from)) (segments path)
 where
  segments = filter (/= ".") . map dropTrailingPathSeparator . splitDirectories
  step above ".." = case above of
    _ : rest -> Just rest
    [] -> Nothing
  step above segment = Just (segment : above)

{-| Between the packages of a chain. -}
arrow :: Text
arrow = " → "

load :: Expansion -> Named -> IO (Either Text Loaded)
load expansion named = case origin of
  Directory directory -> do
    described <- doesFileExist (directory </> manifestFile)
    if described
      then readFrom (FromPath directory) directory Nothing
      else pure (Right (Loaded (FromPath directory) unversioned "" []))
  Repository url revision inside -> do
    let locked = if expansionRefresh expansion package then Nothing else findEntry package (expansionLock expansion) >>= lockedGitCommit (gitSourceText url revision inside) . entrySource
    fetched <- checkoutGit (expansionSession expansion) url inside (fromMaybe (fromMaybe "HEAD" revision) locked)
    case fetched of
      Left problem -> pure (Left (namedAt named <> renderPackageId package <> ": " <> problem))
      Right checkout -> do
        let directory = checkoutDirectory checkout
        described <- doesFileExist (directory </> manifestFile)
        if described
          then readFrom (FromGit (gitSourceText url revision inside) (checkoutCommit checkout) directory) directory (Just (url, revision, inside))
          else pure (Left (namedAt named <> renderPackageId package <> " has no pudu.toml " <> (if null inside then "" else "in " <> Text.pack inside <> " ") <> "at the revision asked for, so it is not a Pudu package" <> (if null inside then "; for a package in a directory of the repository, give dir" else "")))
 where
  Key package origin = namedKey named
  readFrom source directory repository = do
    loaded <- maybe (fmap parseManifest <$> readProjectFile (directory </> manifestFile)) (pure . Right . packageManifest)
      (Map.lookup directory (expansionWorkspace expansion))
    either (\problem -> pure (Left (namedAt named <> renderPackageId package <> ": " <> problem))) (describedBy source directory repository) loaded
  describedBy source directory repository own = do
    let identity = fromMaybe package (manifestName own >>= either (const Nothing) Just . parsePackageId)
        root = fromMaybe (defaultRoot identity) (manifestRoot own)
    case validRoot root of
      Left problem -> pure (Left (namedAt named <> renderPackageId package <> ": " <> problem))
      Right _ -> do
        inner <- classifyAll expansion (Reader directory repository (namedChain named)) (manifestDependencies own)
        pure (Loaded source (fromMaybe unversioned (manifestVersion own)) root <$> inner)

manifestFile :: FilePath
manifestFile = "pudu.toml"

{-| The version of a fixed package whose manifest gives none. -}
unversioned :: Text
unversioned = "0.0.0"

gitSourceText :: Text -> Maybe Text -> FilePath -> Text
gitSourceText url revision inside = "git+" <> url <> (if null asked then "" else "?" <> Text.intercalate "&" asked)
 where
  asked = ["rev=" <> r | Just r <- [revision]] <> ["dir=" <> Text.pack inside | not (null inside)]

{-| The commit a lock's source line records for what was asked. -}
lockedGitCommit :: Text -> Text -> Maybe Text
lockedGitCommit asked source = do
  rest <- Text.stripPrefix (asked <> "#") source
  if Text.null rest then Nothing else Just rest

{-| Refuse sources that depend on one another. -}
acyclic :: Map.Map Key Loaded -> Either Text ()
acyclic known = case [members | CyclicSCC members <- components] of
  members : _ -> Left (Text.intercalate ", " (map renderPackageId members) <> " depend on one another; a path or git dependency may not lead back to itself")
  [] -> Right ()
 where
  components = stronglyConnComp [(package, key, map namedKey (sourcesOf (loadedReferences loaded))) | (key@(Key package _), loaded) <- Map.toList known]
