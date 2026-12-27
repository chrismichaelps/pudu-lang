{-| @Compiler.Verdict — answers files that were clean before while nothing they were judged from has changed. -}
module Pudu.Compiler.Verdict
  ( Place
  , Verdicts (verdictCache)
  , answerBefore
  , cleanBefore
  , openVerdicts
  , openVerdictsWith
  , placeOf
  , placedPaths
  , projectBefore
  , projectNow
  , pruneVerdicts
  , recordAnswer
  , recordClean
  , surroundingsOf
  , verdictKey
  ) where

import Control.Exception (IOException, try)
import Control.Monad (when)
import Crypto.Hash (Blake2b_256, Digest, hash)
import qualified Data.ByteArray as ByteArray
import Data.ByteString (ByteString)
import qualified Data.ByteString as ByteString
import Data.IORef (IORef, atomicModifyIORef', newIORef, readIORef)
import qualified Data.List.NonEmpty as NonEmpty
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (isJust)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding
import Pudu.Compiler.Cache (ProductCache, lookupVerdict, openProductCache, pruneProducts, sourceFingerprint, storeVerdict)
import Pudu.Compiler.Library (ResolutionContext, newResolutionContext, resolutionDiagnostics, resolutionSearchRoots)
import Pudu.Compiler.Program (ProgramResult (..), modulePath, sourceRootFor)
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText)
import System.Directory (getCurrentDirectory, makeAbsolute)
import System.FilePath (takeDirectory, (</>))

{-| One command's verdicts, with what it has read so far: a module many files
    reach is resolved and digested once. -}
data Verdicts = Verdicts
  { verdictCache :: !ProductCache
  , verdictDirectory :: !ByteString
  , verdictPlaces :: !(IORef (Map FilePath Place))
  , verdictProjects :: !(IORef (Map FilePath ByteString))
  }

{-| A source root as it stands now: where its modules are searched for, and the
    digest of each module looked up from it. -}
data Place = Place
  { placeContext :: !ResolutionContext
  , placeModules :: !(IORef (Map Text (Maybe ByteString)))
  }

openVerdicts :: IO Verdicts
openVerdicts = openProductCache >>= openVerdictsWith

openVerdictsWith :: ProductCache -> IO Verdicts
openVerdictsWith cache = do
  directory <- getCurrentDirectory
  Verdicts cache (encoded directory) <$> newIORef Map.empty <*> newIORef Map.empty

{-| Whether the file was clean for this purpose and would be judged from the
    same text again. Asking also notes the project files above it as they are
    before any work on it. -}
cleanBefore :: Verdicts -> Text -> FilePath -> IO Bool
cleanBefore verdicts purpose path = isJust <$> answerBefore verdicts purpose path

{-| What was recorded with the verdict, when it still stands. -}
answerBefore :: Verdicts -> Text -> FilePath -> IO (Maybe Int)
answerBefore verdicts purpose path = do
  project <- projectBefore verdicts path
  stored <- lookupVerdict (verdictCache verdicts) (verdictKey verdicts purpose path)
  case stored of
    Just ((surroundings, answer), (root, own) : others) -> do
      place <- placeOf verdicts (fst (sourceRootFor path (nameOf root)))
      held <- fmap digested <$> readBytes path
      if held == Just own && surroundingsOf place project == surroundings
           && null (resolutionDiagnostics (placeContext place))
        then (\same -> if same then Just answer else Nothing) <$> allM (unchanged place) others
        else pure Nothing
    _ -> pure Nothing
 where
  unchanged place (name, digest) = (== Just digest) <$> moduleDigest place name

{-| Record a program that produced no diagnostic. Its root module comes first,
    because the source root is read from its name. A project file that changed
    since the file was asked about leaves no verdict, because the program may
    have been judged from either text. -}
recordClean :: Verdicts -> Text -> FilePath -> ProgramResult -> IO ()
recordClean verdicts purpose path = recordAnswer verdicts purpose path 0

{-| The same, keeping a number that `answerBefore` gives back. -}
recordAnswer :: Verdicts -> Text -> FilePath -> Int -> ProgramResult -> IO ()
recordAnswer verdicts purpose path answer program = case programRoot program of
  Just root | null (programDiagnostics program), Just own <- Map.lookup root sources -> do
    let (sourceRoot, mismatch) = sourceRootFor path root
        others = Map.toList (Map.delete root sources)
        judged = [(moduleNameText name, sourceFingerprint source) | (name, source) <- (root, own) : others]
    when (not mismatch) $ do
      place <- placeOf verdicts sourceRoot
      before <- projectBefore verdicts path
      after <- projectNow path
      when (before == after) $
        storeVerdict (verdictCache verdicts) (verdictKey verdicts purpose path) ((surroundingsOf place before, answer), judged)
  _ -> pure ()
 where
  sources = programNamedSources program

verdictKey :: Verdicts -> Text -> FilePath -> [ByteString]
verdictKey verdicts purpose path = [Encoding.encodeUtf8 purpose, verdictDirectory verdicts, encoded path]

placeOf :: Verdicts -> FilePath -> IO Place
placeOf verdicts sourceRoot = remembered (verdictPlaces verdicts) sourceRoot $
  Place <$> newResolutionContext sourceRoot <*> newIORef Map.empty

{-| Everything besides module text a program is judged from: the roots its
    modules are searched in and the project files above its file. -}
surroundingsOf :: Place -> ByteString -> ByteString
surroundingsOf place project = digested $ ByteString.intercalate "\0" $
  project : map encoded (roots standardProbe) <> ("" : map encoded (roots programProbe))
 where
  roots = resolutionSearchRoots (placeContext place)

{-| Remove the oldest verdicts when this session stored some and there are too
    many. -}
pruneVerdicts :: Verdicts -> IO ()
pruneVerdicts = pruneProducts . verdictCache

{-| A name in the standard namespace and one outside it, which are the two
    kinds of name searched in different roots. -}
standardProbe, programProbe :: ModuleName
standardProbe = ModuleName ("Std" NonEmpty.:| ["Verdict"])
programProbe = ModuleName ("Verdict" NonEmpty.:| [])

{-| The project files above a file as they were when it was first asked about. -}
projectBefore :: Verdicts -> FilePath -> IO ByteString
projectBefore verdicts = projectDigest (\directory -> remembered (verdictProjects verdicts) directory (readProject directory))

{-| The same files as they are now. -}
projectNow :: FilePath -> IO ByteString
projectNow = projectDigest readProject

{-| The project files of every directory above a file. The manifest that governs
    the file and the one that governs its source root are both among them, and
    they need not be the same one. -}
projectDigest :: (FilePath -> IO ByteString) -> FilePath -> IO ByteString
projectDigest readOne path = do
  located <- makeAbsolute path
  digested . ByteString.concat <$> mapM readOne (directoriesAbove located)

directoriesAbove :: FilePath -> [FilePath]
directoriesAbove path
  | parent == path = []
  | otherwise = parent : directoriesAbove parent
 where
  parent = takeDirectory path

readProject :: FilePath -> IO ByteString
readProject directory = digested . ByteString.concat <$> mapM digestOf projectFiles
 where
  digestOf name = maybe (digested "absent") (digested . ("present" <>)) <$> readBytes (directory </> name)

{-| The files that decide where a program's packages come from and what it may
    use. -}
projectFiles :: [FilePath]
projectFiles = ["pudu.toml", "pudu.lock"]

{-| The digest of the text a name resolves to now, read the way a program reads
    it: the first root that has the module answers. -}
moduleDigest :: Place -> Text -> IO (Maybe ByteString)
moduleDigest place name = remembered (placeModules place) name $
  firstOf (placedPaths place (nameOf name))
 where
  firstOf paths = case paths of
    [] -> pure Nothing
    path : rest -> readBytes path >>= maybe (firstOf rest) (pure . Just . digested)

{-| Where a module is looked for, in the order it is looked for. -}
placedPaths :: Place -> ModuleName -> [FilePath]
placedPaths place name = [modulePath root name | root <- resolutionSearchRoots (placeContext place) name]

nameOf :: Text -> ModuleName
nameOf name = case Text.splitOn "." name of
  first : rest -> ModuleName (first NonEmpty.:| rest)
  [] -> ModuleName (name NonEmpty.:| [])

remembered :: Ord key => IORef (Map key value) -> key -> IO value -> IO value
remembered table key compute = do
  known <- Map.lookup key <$> readIORef table
  case known of
    Just value -> pure value
    Nothing -> do
      value <- compute
      atomicModifyIORef' table (\known' -> (Map.insert key value known', ()))
      pure value

allM :: (a -> IO Bool) -> [a] -> IO Bool
allM test values = case values of
  [] -> pure True
  value : rest -> test value >>= \held -> if held then allM test rest else pure False

readBytes :: FilePath -> IO (Maybe ByteString)
readBytes path = either (const Nothing) Just <$> (try (ByteString.readFile path) :: IO (Either IOException ByteString))

digested :: ByteString -> ByteString
digested bytes = ByteArray.convert (hash bytes :: Digest Blake2b_256)

encoded :: FilePath -> ByteString
encoded = Encoding.encodeUtf8 . Text.pack
