{-| @Package.Git — a repository, fetched once and checked out by commit

    A git dependency is locked to a commit. The repository is kept as a bare
    clone in the machine's cache, named by a digest of its URL, and each commit
    a project uses is checked out once into its own directory beside it, so a
    second project on the same commit copies files and runs nothing.

    A full commit whose checkout exists in the cache is returned without
    running git, and one that is absent is fetched alone, without history. A
    `GitSession` records the repositories fetched during one install, so each
    is fetched at most once.

    Work on a repository holds a lock file beside its clone, which processes
    sharing the cache wait for. Clones and checkouts are made under a temporary
    name and renamed when complete, so a name in the cache is a complete one.

    `git` is run as a program with prompts disabled: a repository that needs a
    password fails with the reason rather than waiting on a terminal nobody is
    watching. -}
module Pudu.Package.Git
  ( GitCheckout (..)
  , GitSession
  , newGitSession
  , checkoutGit
  , cachedCheckout
  , bareRepository
  , gitIn
  , gitWith
  , cacheRoot
  ) where

import Control.Concurrent.MVar (MVar, modifyMVar, newMVar, withMVar)
import Control.Exception (IOException, finally, try)
import Control.Monad (when)
import qualified Data.ByteString.Char8 as Char8
import Data.IORef (IORef, atomicModifyIORef', newIORef, readIORef)
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import GHC.IO.Handle.Lock (LockMode (ExclusiveLock), hLock)
import Pudu.Package.Digest (cachedTreeDigest, sha256Hex)
import Pudu.Package.Progress (Event (..), Progress, emit)
import System.Directory
  ( createDirectoryIfMissing
  , doesDirectoryExist
  , getHomeDirectory
  , pathIsSymbolicLink
  , removeDirectoryRecursive
  , removeFile
  , renameDirectory
  )
import System.Environment (getEnvironment, lookupEnv)
import System.Exit (ExitCode (..))
import System.FilePath (splitDirectories, (<.>), (</>))
import System.IO (IOMode (ReadWriteMode), withFile)
import System.IO.Unsafe (unsafePerformIO)
import System.Process (CreateProcess (..), proc, readCreateProcessWithExitCode)

data GitCheckout = GitCheckout
  { checkoutCommit :: !Text
  , checkoutDirectory :: !FilePath
  }
  deriving stock (Eq, Show)

{-| One lock per repository lock file held by this process. A process may open
    a file for writing only once at a time, so its threads take turns here
    before they wait for other processes. -}
repositoryTurns :: MVar (Map.Map FilePath (MVar ()))
repositoryTurns = unsafePerformIO (newMVar Map.empty)
{-# NOINLINE repositoryTurns #-}

{-| Per-install git state: the offline flag, the progress sink, the URLs
    already fetched, and the tags each remote listed. -}
data GitSession = GitSession
  { sessionOffline :: !Bool
  , sessionProgress :: !Progress
  , sessionFetched :: !(IORef (Set.Set Text))
  , sessionTags :: !(IORef (Map.Map Text (Set.Set Text)))
  }

newGitSession :: Bool -> Progress -> IO GitSession
newGitSession offline progress =
  GitSession offline progress <$> newIORef Set.empty <*> newIORef Map.empty

{-| `$PUDU_HOME`, or `~/.pudu`: where downloads are kept for every project. -}
cacheRoot :: IO FilePath
cacheRoot = do
  configured <- lookupEnv "PUDU_HOME"
  base <- maybe ((</> ".pudu") <$> getHomeDirectory) pure configured
  pure (base </> "cache")

{-| The places a repository has in the cache. -}
data Place = Place
  { placeBare :: !FilePath
  , placeLock :: !FilePath
  , placeTrees :: !FilePath
  }

placeOf :: Text -> IO Place
placeOf url = do
  cache <- cacheRoot
  let key = Text.unpack (Text.take 24 (sha256Hex (Char8.pack (Text.unpack url))))
      bare = cache </> "git" </> key
  pure (Place bare (bare <.> "lock") (cache </> "trees" </> key))

{-| Where a commit's files, or those of one directory of it, are kept. -}
treeOf :: Place -> FilePath -> Text -> FilePath
treeOf place directory commit
  | null directory = placeTrees place </> Text.unpack commit
  | otherwise = placeTrees place </> Text.unpack (commit <> "+" <> Text.take 16 (sha256Hex (Char8.pack directory)))

{-| The checkout of a package written at `treeOf`. -}
checkoutIn :: FilePath -> FilePath -> Text -> GitCheckout
checkoutIn tree directory commit = GitCheckout commit (if null directory then tree else tree </> directory)

{-| The checkout of a commit the cache already holds. -}
cachedCheckout :: GitSession -> Text -> FilePath -> Text -> IO (Maybe GitCheckout)
cachedCheckout session url directory commit
  | not (isCommit commit) = pure Nothing
  | otherwise = do
      place <- placeOf url
      let tree = treeOf place directory commit
      present <- doesDirectoryExist tree
      if present
        then Just (checkoutIn tree directory commit) <$ emit (sessionProgress session) (CacheHit url)
        else pure Nothing

{-| The files of a repository at a revision, and the commit it named. With a
    directory, only the files of that directory are fetched and kept.

    A revision the cache does not know is an error saying so when offline. A
    revision already locked to a commit is asked for by that commit, so a
    moved tag changes nothing. -}
checkoutGit :: GitSession -> Text -> FilePath -> Text -> IO (Either Text GitCheckout)
checkoutGit session url directory revision = do
  ready <- cachedCheckout session url directory revision
  case ready of
    Just checkout -> pure (Right checkout)
    Nothing -> withRepository url $ \place -> do
      -- Another process may have written it while this one waited.
      written <- if isCommit revision then doesDirectoryExist (treeOf place directory revision) else pure False
      if written then pure (Right (checkoutIn (treeOf place directory revision) directory revision)) else obtain place
 where
  offline = sessionOffline session
  progress = sessionProgress session
  obtain place = do
    let bare = placeBare place
    present <- doesDirectoryExist bare
    fetched <- Set.member url <$> readIORef (sessionFetched session)
    known <- if present && isCommit revision then holds bare revision else pure False
    if known || (present && (offline || fetched))
      then emit progress (CacheHit url) >> resolve place
      else
        if offline
          then pure (Left (url <> " is not in the cache and --offline was given"))
          else do
            single <- if isCommit revision then fetchCommit session place url directory revision else pure Nothing
            case single of
              Just checkout -> pure (Right checkout)
              Nothing -> do
                ran <- refreshRepository session place url
                either (pure . Left) (const (resolve place)) ran
  resolve place = do
    resolved <- gitIn (placeBare place) ["rev-parse", "--verify", "--quiet", Text.unpack revision <> "^{commit}"]
    case resolved of
      Left _ ->
        pure
          ( Left
              ( url <> " has no revision " <> quoted revision
                  <> (if offline then " in the cache (--offline was given)" else "")
              )
          )
      Right output -> writeOut session place url (placeBare place) directory (Text.strip output)

holds :: FilePath -> Text -> IO Bool
holds bare commit = either (const False) (const True) <$> gitIn bare ["cat-file", "-e", Text.unpack commit <> "^{commit}"]

{-| One commit without its history, or nothing when the remote does not give
    commits by name. The repository it arrives in is not kept. For a directory
    the file contents are left on the remote until the checkout asks for those
    it writes, so a package costs what it holds and not what its repository
    does; a remote that cannot leave them out sends them all. -}
fetchCommit :: GitSession -> Place -> Text -> FilePath -> Text -> IO (Maybe GitCheckout)
fetchCommit session place url directory commit = do
  let staging = placeBare place <.> "commit"
  clear staging
  emit (sessionProgress session) (FetchStarted url)
  begun <- gitWith ["init", "--bare", "--quiet", staging] ""
  fetched <- case begun of
    Left problem -> pure (Left problem)
    Right _
      | null directory -> gitIn staging ["fetch", "--quiet", "--depth", "1", "--no-tags", "--", Text.unpack url, Text.unpack commit]
      | otherwise -> do
          named <- gitIn staging ["config", "remote.origin.url", Text.unpack url]
          either (pure . Left) (const (gitIn staging ["fetch", "--quiet", "--depth", "1", "--no-tags", "--filter=blob:none", "origin", Text.unpack commit])) named
  emit (sessionProgress session) (FetchFinished url)
  written <- case fetched of
    Left problem -> pure (Left problem)
    Right _ -> writeOut session place url staging directory commit
  clear staging
  pure (either (const Nothing) Just written)

{-| Write a commit's files into the cache. The bytes are the ones the commit
    holds: conversions a machine or a package configures are turned off, since
    they would give one commit several digests. -}
writeOut :: GitSession -> Place -> Text -> FilePath -> FilePath -> Text -> IO (Either Text GitCheckout)
writeOut session place url bare directory commit = do
  let tree = treeOf place directory commit
      staging = tree <.> "partial"
      index = tree <.> "index"
  done <- doesDirectoryExist tree
  if done
    then pure (Right (checkoutIn tree directory commit))
    else do
      emit (sessionProgress session) (CheckoutStarted url commit)
      clear staging
      createDirectoryIfMissing True staging
      createDirectoryIfMissing True (bare </> "info")
      writeFile (bare </> "info" </> "attributes") exactBytes
      written <-
        runGit [("GIT_INDEX_FILE", index)]
          ["-c", "core.autocrlf=false", "--literal-pathspecs", "--git-dir", bare, "--work-tree", staging, "checkout", "--force", "--quiet", Text.unpack commit, "--", if null directory then "." else directory]
          ""
          `finally` (try (removeFile index) :: IO (Either IOException ()))
      case written of
        Left problem -> pure (Left ("cannot check out " <> url <> " at " <> commit <> ": " <> firstLine problem))
        Right _ -> do
          linked <- or <$> mapM (pathIsSymbolicLink . (staging </>)) (drop 1 (scanl (</>) "" (splitDirectories directory)))
          held <- doesDirectoryExist (staging </> directory)
          if linked || not held
            then pure (Left (Text.pack directory <> " is not a directory of " <> url <> " at " <> Text.take 12 commit))
            else do
              renameDirectory staging tree
              let checkout = checkoutIn tree directory commit
              _ <- cachedTreeDigest (checkoutDirectory checkout)
              pure (Right checkout)
 where
  exactBytes = "* -text !eol !ident !filter !working-tree-encoding\n"

{-| Bring a repository's clone up to date, cloning it when there is none or
    when the one there is damaged. -}
refreshRepository :: GitSession -> Place -> Text -> IO (Either Text ())
refreshRepository session place url = do
  let bare = placeBare place
      staging = bare <.> "partial"
  emit (sessionProgress session) (FetchStarted url)
  present <- doesDirectoryExist bare
  updated <-
    if present
      then gitIn bare ["fetch", "--quiet", "--tags", "--force", "--", Text.unpack url, "+refs/heads/*:refs/heads/*"]
      else pure (Left "")
  usable <- case updated of
    Right _ -> pure True
    Left _ | present -> complete bare
    Left _ -> pure False
  result <-
    if usable
      then pure (() <$ updated)
      else do
        clear staging
        cloned <- gitWith ["clone", "--bare", "--quiet", "--", Text.unpack url, staging] ""
        case cloned of
          Left problem -> Left problem <$ clear staging
          Right _ -> do
            clear bare
            Right <$> renameDirectory staging bare
  emit (sessionProgress session) (FetchFinished url)
  case result of
    Left problem -> pure (Left ("cannot fetch " <> url <> ": " <> firstLine problem))
    Right () -> do
      atomicModifyIORef' (sessionFetched session) (\set -> (Set.insert url set, ()))
      pure (Right ())
 where
  complete bare = either (const False) (const True) <$> gitIn bare ["rev-list", "--objects", "--all", "--quiet"]

{-| The cached bare clone of a repository and the tags its remote lists.

    Offline, the clone is used as it is and its own tags are the answer.
    Otherwise the remote is asked for its tags once per session, and the
    repository is fetched only when one of them is new or has moved. -}
bareRepository :: GitSession -> Text -> IO (Either Text (FilePath, Maybe (Set.Set Text)))
bareRepository session url = withRepository url $ \place -> do
  let bare = placeBare place
  present <- doesDirectoryExist bare
  listed <- Map.lookup url <$> readIORef (sessionTags session)
  case listed of
    Just tags | present -> Right (bare, Just tags) <$ emit (sessionProgress session) (CacheHit url)
    _
      | sessionOffline session ->
          if present
            then Right (bare, Nothing) <$ emit (sessionProgress session) (CacheHit url)
            else pure (Left (url <> " is not in the cache and --offline was given"))
      | present -> do
          remote <- tagsIn <$> gitWith ["ls-remote", "--tags", "--refs", "--", Text.unpack url] ""
          held <- tagsIn <$> gitIn bare ["for-each-ref", "refs/tags", "--format=%(objectname) %(refname)"]
          case (remote, held) of
            (Just wanted, Just have) | Map.isSubmapOf wanted have -> do
              emit (sessionProgress session) (CacheHit url)
              remember bare (Map.keysSet wanted)
            _ -> do
              ran <- refreshRepository session place url
              case (ran, remote) of
                (Left problem, _) -> pure (Left problem)
                (Right (), Just wanted) -> remember bare (Map.keysSet wanted)
                (Right (), Nothing) -> pure (Right (bare, Nothing))
      | otherwise -> do
          ran <- refreshRepository session place url
          own <- tagsIn <$> gitIn bare ["for-each-ref", "refs/tags", "--format=%(objectname) %(refname)"]
          either (pure . Left) (const (remember bare (maybe Set.empty Map.keysSet own))) ran
 where
  remember bare tags = do
    atomicModifyIORef' (sessionTags session) (\known -> (Map.insert url tags known, ()))
    pure (Right (bare, Just tags))
  tagsIn = either (const Nothing) (Just . Map.fromList . concatMap tagLine . Text.lines)
  tagLine line = case Text.words line of
    [object, ref] | Just name <- Text.stripPrefix "refs/tags/" ref -> [(name, object)]
    _ -> []

clear :: FilePath -> IO ()
clear directory = do
  present <- doesDirectoryExist directory
  when present (removeDirectoryRecursive directory)

{-| Run git with prompts disabled, giving it `input` on standard input. -}
gitWith :: [String] -> String -> IO (Either Text Text)
gitWith = runGit []

{-| Run git against a bare clone. -}
gitIn :: FilePath -> [String] -> IO (Either Text Text)
gitIn bare arguments = gitWith (["--git-dir", bare] <> arguments) ""

runGit :: [(String, String)] -> [String] -> String -> IO (Either Text Text)
runGit settings arguments input = do
  inherited <- getEnvironment
  let given = [("GIT_TERMINAL_PROMPT", "0"), ("GIT_ASKPASS", "echo")] <> settings
      dropped = ["GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE"] <> map fst given
      environment = given <> filter ((`notElem` dropped) . fst) inherited
  ran <- try (readCreateProcessWithExitCode (proc "git" arguments){env = Just environment} input) :: IO (Either IOException (ExitCode, String, String))
  pure $ case ran of
    Left problem -> Left ("git could not be run: " <> Text.pack (show problem))
    Right (ExitSuccess, out, _) -> Right (Text.pack out)
    Right (ExitFailure _, _, err) -> Left (Text.strip (Text.pack err))

firstLine :: Text -> Text
firstLine text = case filter (not . Text.null) (map Text.strip (Text.lines text)) of
  line : _ -> line
  [] -> "git failed"

{-| Run an action holding one repository, against the other threads of this
    process and the other processes sharing the cache. -}
withRepository :: Text -> (Place -> IO a) -> IO a
withRepository url action = do
  place <- placeOf url
  cache <- cacheRoot
  turn <- modifyMVar repositoryTurns $ \turns -> case Map.lookup (placeLock place) turns of
    Just existing -> pure (turns, existing)
    Nothing -> do
      fresh <- newMVar ()
      pure (Map.insert (placeLock place) fresh turns, fresh)
  withMVar turn $ \() -> do
    createDirectoryIfMissing True (cache </> "git")
    withFile (placeLock place) ReadWriteMode $ \handle -> do
      hLock handle ExclusiveLock
      action place

{-| Whether a revision is a full object name: 40 lowercase hexadecimal
    digits, or 64 for SHA-256 repositories. -}
isCommit :: Text -> Bool
isCommit revision = Text.length revision `elem` [40, 64] && Text.all (`elem` ("0123456789abcdef" :: String)) revision

quoted :: Text -> Text
quoted t = "\"" <> t <> "\""
