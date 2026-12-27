{-| @Package.GitHubIndex — registry packages answered by their GitHub repositories

    `@owner/repo` is the repository `<base>/owner/repo`, where `base` is
    `PUDU_GITHUB_URL` or `https://github.com`. Its releases are its tags that
    read as versions (`v1.2.0` or `1.2.0`); each release's dependencies and
    module root come from the `pudu.toml` at the tag, read from the cached bare
    clone in one `git cat-file --batch`. A tag whose manifest names another
    package, or another version, is not a release.

    Online, the tags offered are the ones the remote still lists, so a deleted
    tag is no longer chosen. A locked version keeps its locked commit even when
    its tag has moved or is gone: it is answered from the commit's own files,
    without asking for tags. With `offline`, only the cache is used.

    A release published within the minimum release age (by its tag's time) is
    marked recent. -}
module Pudu.Package.GitHubIndex
  ( Index (..)
  , githubBase
  , repositoryUrl
  , releaseSource
  , lockedPlace
  , githubRegistry
  , minimumAgeFor
  , tagPrefix
  , unpublishable
  ) where

import Control.Exception (IOException, try)
import qualified Data.ByteString.Char8 as Char8
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, listToMaybe, mapMaybe)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as TextEncoding
import qualified Data.Text.IO as TextIO
import Data.Time.Clock.POSIX (getPOSIXTime)
import Pudu.Compiler.Manifest (Dependency (..), DependencySource (..), Manifest (..), parseManifest)
import Pudu.Package.Git (GitCheckout (..), GitSession, bareRepository, checkoutGit, gitIn, gitWith)
import Pudu.Package.Identity (PackageId (..), defaultRoot, insideRepository, parsePackageId, renderPackageId)
import Pudu.Package.Solve (Registry (..), ReleaseInfo (..))
import Pudu.Package.Workspace (memberDirectories)
import Pudu.Package.Version (Version, parseVersion, renderVersion)
import System.Environment (lookupEnv)
import System.FilePath ((</>))
import Text.Read (readMaybe)

data Index = Index
  { indexBase :: !Text
  , indexSession :: !GitSession
  , indexMinimumAgeHours :: !Int
  , indexLocked :: !(Map.Map PackageId (Text, Text, FilePath))
  -- ^ Each locked package's version, commit, and directory.
  }

{-| `PUDU_GITHUB_URL`, or `https://github.com`, without a trailing `/`. -}
githubBase :: IO Text
githubBase = do
  configured <- lookupEnv "PUDU_GITHUB_URL"
  pure (Text.dropWhileEnd (== '/') (maybe "https://github.com" Text.pack (configured >>= \v -> if null v then Nothing else Just v)))

{-| Hours a release must have been tagged before a new resolution chooses
    it: `PUDU_MIN_RELEASE_AGE`, else `[install] min-release-age`, else 72. -}
minimumAgeFor :: Manifest -> IO Int
minimumAgeFor manifest = do
  configured <- lookupEnv "PUDU_MIN_RELEASE_AGE"
  let written = maybe (lookup "min-release-age" (manifestInstall manifest)) (Just . Text.pack) configured
  pure (fromMaybe 72 (written >>= readMaybe . Text.unpack . Text.dropWhileEnd (== 'h') . Text.strip))

repositoryUrl :: Text -> PackageId -> Text
repositoryUrl base package = case package of
  Registered owner name -> base <> "/" <> owner <> "/" <> name
  Member owner name _ -> base <> "/" <> owner <> "/" <> name
  LocalName name -> base <> "/" <> name

{-| A release's lock source, `github+<url>#<commit>`, with `?dir=` before the
    commit for a package in a directory. -}
releaseSource :: Text -> FilePath -> Text -> Text
releaseSource url directory commit =
  "github+" <> url <> (if null directory then "" else "?dir=" <> Text.pack directory) <> "#" <> commit

{-| The commit and the directory a release's lock source records. -}
lockedPlace :: Text -> Maybe (Text, FilePath)
lockedPlace source = do
  rest <- Text.stripPrefix "github+" source
  let (address, commit) = Text.breakOnEnd "#" rest
      written = Text.drop 5 (snd (Text.breakOn "?dir=" (Text.dropEnd 1 address)))
  directory <- if Text.null written then Just "" else either (const Nothing) Just (insideRepository written)
  if Text.null address || Text.null commit then Nothing else Just (commit, directory)

{-| What a package's release tags put before the version. -}
tagPrefix :: PackageId -> Text
tagPrefix package = case package of
  Member _ _ member -> member <> "/v"
  _ -> "v"

githubRegistry :: Index -> IO Registry
githubRegistry index =
  pure
    Registry
      { registryUrl = indexBase index
      , registryReleases = releasesOf index
      , registryLocked = lockedRelease index
      , registryFetch = \package commit directory -> do
          fetched <- checkoutGit (indexSession index) (repositoryUrl (indexBase index) package) directory commit
          pure (checkoutDirectory <$> fetched)
      }

data Tag = Tag {tagName :: !Text, tagCommit :: !Text, tagTime :: !Integer}

releasesOf :: Index -> PackageId -> IO (Either Text [ReleaseInfo])
releasesOf index package = case package of
  LocalName name -> pure (Left (name <> " is not @owner/repo, so it names no GitHub repository"))
  _ -> do
    let url = repositoryUrl (indexBase index) package
        locked = Map.lookup package (indexLocked index)
    prepared <- bareRepository (indexSession index) url
    case prepared of
      Left problem -> pure (Left (missing url problem))
      Right (bare, live) -> do
        listed <- gitIn bare ["for-each-ref", "refs/tags", "--format=%(refname:strip=2) %(objectname) %(*objectname) %(creatordate:unix)"]
        let tags = [t | t <- either (const []) (mapMaybe tagOf . Text.lines) listed, maybe True (Set.member (tagName t)) live]
            versioned = [(v, t) | t <- tags, Just v <- [versionOf (tagName t)]]
            pinned = [(v, maybe t (\(_, c) -> t{tagCommit = c}) (matching v)) | (v, t) <- versioned]
            matching v = case locked of
              Just (version, commit, _) | version == renderVersion v -> Just (version, commit)
              _ -> Nothing
        manifests <- packagesAt bare package (Set.toList (Set.fromList (map (tagCommit . snd) pinned)))
        now <- floor <$> getPOSIXTime
        let window = toInteger (indexMinimumAgeHours index) * 3600
        pure . Right $
          [ release
          | (version, tag) <- pinned
          , Just (directory, text) <- [Map.lookup (tagCommit tag) manifests]
          , Just release <- [describedBy package version (tagCommit tag) directory (window > 0 && now - tagTime tag < window) (parseManifest text)]
          ]
 where
  -- A repository of one package may leave out the `v`.
  versionOf name = case package of
    Member _ _ _ -> Text.stripPrefix (tagPrefix package) name >>= either (const Nothing) Just . parseVersion
    _ -> either (const Nothing) Just (parseVersion (Text.dropWhile (== 'v') name))
  tagOf line = case Text.words line of
    [name, object, peeled, time] -> Tag name (if Text.null peeled then object else peeled) <$> readInteger time
    [name, object, time] -> Tag name object <$> readInteger time
    _ -> Nothing
  readInteger text = if Text.all (`elem` ['0' .. '9']) text && not (Text.null text) then Just (read (Text.unpack text)) else Nothing

{-| The release a lock names, read from the files of its commit. Nothing when
    the lock names none, the commit cannot be had, or its manifest is not that
    release's. -}
lockedRelease :: Index -> PackageId -> IO (Maybe ReleaseInfo)
lockedRelease index package = case Map.lookup package (indexLocked index) of
  Just (written, commit, directory) | Right version <- parseVersion written -> do
    fetched <- checkoutGit (indexSession index) (repositoryUrl (indexBase index) package) directory commit
    case fetched of
      Left _ -> pure Nothing
      Right checkout -> do
        loaded <- try (TextIO.readFile (checkoutDirectory checkout </> "pudu.toml")) :: IO (Either IOException Text)
        pure (either (const Nothing) (describedBy package version commit directory False . parseManifest) loaded)
  _ -> pure Nothing

{-| A release as its own manifest describes it, or nothing when the manifest
    names another package or another version. -}
describedBy :: PackageId -> Version -> Text -> FilePath -> Bool -> Manifest -> Maybe ReleaseInfo
describedBy package version commit directory recent manifest
  | manifestName manifest /= Just (renderPackageId package) = Nothing
  | manifestVersion manifest /= Just (renderVersion version) = Nothing
  | otherwise =
      Just
        ReleaseInfo
          { releaseVersion = version
          , releaseChecksum = commit
          , releaseDependencies = [(dependencyName d, requirement) | d <- manifestDependencies manifest, RegistrySource requirement <- [dependencySource d]]
          , releaseRoot = fromMaybe (defaultRoot package) (manifestRoot manifest)
          , releaseDirectory = directory
          , releaseYanked = False
          , releaseRecent = recent
          , releaseProblem = listToMaybe (mapMaybe unpublishable (manifestDependencies manifest))
          }

{-| Why a published package may not have a dependency, or nothing when it may:
    a release names other packages by name, so that whoever installs it can
    find them and one version is chosen for the whole program. -}
unpublishable :: Dependency -> Maybe Text
unpublishable dependency = case (parsePackageId name, dependencySource dependency) of
  (Left problem, _) -> Just problem
  (_, RegistrySource _) -> Nothing
  (_, GitSource url _ _) -> Just (name <> " is named by its repository, " <> url)
  (_, PathSource path) -> Just (name <> " is a directory on its author's machine, " <> Text.pack path)
  (_, UnreadableSource reason) -> Just (name <> ": " <> reason)
 where
  name = dependencyName dependency

{-| A package's directory and `pudu.toml` at each commit that has it.

    The workspace at a commit says where its packages are, and a package's
    name is its directory's, so the places it can be are known without
    listing the repository. -}
packagesAt :: FilePath -> PackageId -> [Text] -> IO (Map.Map Text (FilePath, Text))
packagesAt bare package commits = do
  tops <- manifestsAt bare [(commit, "") | commit <- commits]
  case package of
    Member _ _ member -> do
      let places = [(commit, directory) | ((commit, _), text) <- Map.toList tops, directory <- memberDirectories (parseManifest text) member]
      found <- manifestsAt bare places
      pure (Map.fromListWith (\_ first -> first) [(commit, (directory, text)) | place@(commit, directory) <- places, Just text <- [Map.lookup place found], named text])
    _ -> pure (Map.fromList [(commit, ("", text)) | ((commit, _), text) <- Map.toList tops])
 where
  named text = manifestName (parseManifest text) == Just (renderPackageId package)

{-| The `pudu.toml` in each directory of a commit that has one, read in one batch. -}
manifestsAt :: FilePath -> [(Text, FilePath)] -> IO (Map.Map (Text, FilePath) Text)
manifestsAt _ [] = pure Map.empty
manifestsAt bare unique = do
  let request = concatMap (\(commit, directory) -> Text.unpack commit <> ":" <> (if null directory then "" else directory <> "/") <> "pudu.toml\n") unique
  answered <- gitWith ["--git-dir", bare, "cat-file", "--batch"] request
  pure (either (const Map.empty) (Map.fromList . parseBatch unique . TextEncoding.encodeUtf8) answered)
 where
  parseBatch [] _ = []
  parseBatch (place : rest) bytes =
    let (header, afterHeader) = Char8.break (== '\n') bytes
        body = Char8.drop 1 afterHeader
     in case Char8.words header of
          [_, "blob", size] | Just (count, _) <- Char8.readInt size ->
            (place, TextEncoding.decodeUtf8With (\_ _ -> Just '?') (Char8.take count body)) : parseBatch rest (Char8.drop (count + 1) body)
          _ -> parseBatch rest body

missing :: Text -> Text -> Text
missing url problem
  | any (`Text.isInfixOf` Text.toLower problem) ["not found", "does not exist", "could not read", "authentication", "not appear to be a git repository"] =
      url <> " is not a repository this machine can read; check the name, or sign in to git for a private one"
  | otherwise = problem
