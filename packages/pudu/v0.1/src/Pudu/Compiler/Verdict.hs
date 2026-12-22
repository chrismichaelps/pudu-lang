{-| @Compiler.Verdict — answers files that were clean before while nothing they were judged from has changed. -}
module Pudu.Compiler.Verdict
  ( Verdicts
  , cleanBefore
  , openVerdicts
  , openVerdictsWith
  , recordClean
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
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding
import Pudu.Compiler.Cache (ProductCache, lookupVerdict, openProductCache, sourceFingerprint, storeVerdict)
import Pudu.Compiler.Library (ResolutionContext, newResolutionContext, resolutionSearchRoots)
import Pudu.Compiler.Manifest (findManifestRoot)
import Pudu.Compiler.Program (ProgramResult (..), modulePath, sourceRootFor)
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText)
import System.Directory (getCurrentDirectory)
import System.FilePath (takeDirectory, (</>))

{-| One command's verdicts, with what it has read so far: a module many files
    reach is resolved and digested once. -}
data Verdicts = Verdicts
  { verdictCache :: !ProductCache
  , verdictDirectory :: !ByteString
  , verdictPlaces :: !(IORef (Map FilePath Place))
  , verdictManifests :: !(IORef (Map FilePath ByteString))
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
    same text again. -}
cleanBefore :: Verdicts -> Text -> FilePath -> IO Bool
cleanBefore verdicts purpose path = do
  stored <- lookupVerdict (verdictCache verdicts) (verdictKey verdicts purpose path)
  case stored of
    Just (surroundings, modules@((root, _) : _)) -> do
      place <- placeOf verdicts (fst (sourceRootFor path (nameOf root)))
      now <- surroundingsOf verdicts place path
      if now == surroundings then allM (unchanged place) modules else pure False
    _ -> pure False
 where
  unchanged place (name, digest) = (== Just digest) <$> moduleDigest place name

{-| Record a program that produced no diagnostic. Its root module comes first,
    because the source root is read from its name. -}
recordClean :: Verdicts -> Text -> FilePath -> ProgramResult -> IO ()
recordClean verdicts purpose path program = case programRoot program of
  Just root | null (programDiagnostics program), Just own <- Map.lookup root sources -> do
    let (sourceRoot, mismatch) = sourceRootFor path root
        others = Map.toList (Map.delete root sources)
        judged = [(moduleNameText name, sourceFingerprint source) | (name, source) <- (root, own) : others]
    when (not mismatch) $ do
      place <- placeOf verdicts sourceRoot
      surroundings <- surroundingsOf verdicts place path
      storeVerdict (verdictCache verdicts) (verdictKey verdicts purpose path) (surroundings, judged)
  _ -> pure ()
 where
  sources = programNamedSources program

verdictKey :: Verdicts -> Text -> FilePath -> [ByteString]
verdictKey verdicts purpose path = [Encoding.encodeUtf8 purpose, verdictDirectory verdicts, encoded path]

placeOf :: Verdicts -> FilePath -> IO Place
placeOf verdicts sourceRoot = remembered (verdictPlaces verdicts) sourceRoot $
  Place <$> newResolutionContext sourceRoot <*> newIORef Map.empty

{-| Everything besides module text a program is judged from: the roots its
    modules are searched in and the manifest that governs its file. The roots
    already reflect the manifest of the source root and its lock file. -}
surroundingsOf :: Verdicts -> Place -> FilePath -> IO ByteString
surroundingsOf verdicts place path = do
  manifest <- remembered (verdictManifests verdicts) (takeDirectory path) (manifestDigest (takeDirectory path))
  pure $ digested $ ByteString.intercalate "\0" $
    manifest : map encoded (roots standardProbe) <> ("" : map encoded (roots programProbe))
 where
  roots = resolutionSearchRoots (placeContext place)

{-| A name in the standard namespace and one outside it, which are the two
    kinds of name searched in different roots. -}
standardProbe, programProbe :: ModuleName
standardProbe = ModuleName ("Std" NonEmpty.:| ["Verdict"])
programProbe = ModuleName ("Verdict" NonEmpty.:| [])

manifestDigest :: FilePath -> IO ByteString
manifestDigest directory = do
  found <- findManifestRoot directory
  case found of
    Nothing -> pure ""
    Just root -> do
      contents <- readBytes (root </> "pudu.toml")
      pure (digested (encoded root <> "\0" <> maybe "" digested contents))

{-| The digest of the text a name resolves to now, read the way a program reads
    it: the first root that has the module answers. -}
moduleDigest :: Place -> Text -> IO (Maybe ByteString)
moduleDigest place name = remembered (placeModules place) name $
  firstOf [modulePath root requested | root <- resolutionSearchRoots (placeContext place) requested]
 where
  requested = nameOf name
  firstOf paths = case paths of
    [] -> pure Nothing
    path : rest -> readBytes path >>= maybe (firstOf rest) (pure . Just . digested)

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
