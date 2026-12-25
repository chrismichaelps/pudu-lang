{-| @Compiler.Image.Module — starts a program none of whose files changed from what its last run settled on

    A stored image names, in link order, every module of the program, the
    digest of its text and the checked product it was settled as. When every
    text and everything the search for them depends on is the same, the
    products are the program: nothing is parsed, elaborated or keyed. -}
module Pudu.Compiler.Image
  ( recordBundled
  , startBundled
  , startProgram
  ) where

import Control.Monad (when)
import Data.ByteString (ByteString)
import qualified Data.Map.Strict as Map
import qualified Data.Text as Text
import Pudu.Cache.Persist (Sources (..))
import Pudu.Compiler (CompileContext (..))
import Pudu.Compiler.Cache
  ( ProductCache, StoredModule (..), lookupChecked, lookupImage, sourceFingerprint, storeImage )
import Pudu.Compiler.Library (isolatedResolutionContext, resolutionSearchRoots)
import Pudu.Compiler.Product (reusedResult)
import Pudu.Compiler.Program
  ( ProgramResult (..), compileBundledProgram, compileProgramCached, modulePath, readSource, sourceRootFor )
import Pudu.Compiler.Verdict
  ( openVerdictsWith, placeOf, placedPaths, projectBefore, projectNow, surroundingsOf, verdictCache, verdictKey )
import Pudu.Frontend.Syntax.Name (ModuleName)
import Pudu.Lifecycle.Settings (noSettings)
import Pudu.Semantic.Interface (exportIndex)
import Pudu.Source (Source)
import Pudu.Type.Interface.Graph (emptyInterfaceGraph)

{-| The program at a path, ready to run: from its image when that still
    stands, and otherwise compiled, leaving an image for the next start. -}
startProgram :: ProductCache -> FilePath -> IO ProgramResult
startProgram cache path = do
  verdicts <- openVerdictsWith cache
  before <- projectBefore verdicts path
  let key = verdictKey verdicts "run" path
      placed root = placeOf verdicts (fst (sourceRootFor path root))
  stored <- lookupImage (verdictCache verdicts) key
  restored <- case stored of
    Just (surroundings, image) | Just root <- storedName <$> lastOf image -> do
      place <- placed root
      if surroundingsOf place before == surroundings
        then restore cache (\name -> if name == root then [path] else placedPaths place name) image
        else pure Nothing
    _ -> pure Nothing
  case restored of
    Just program -> pure program
    Nothing -> do
      program <- compileProgramCached cache path
      case (programRoot program, imageOf program) of
        (Just root, Just image) -> do
          after <- projectNow path
          {-| A project file edited meanwhile leaves no image, because the
              program may have been made from either text. -}
          when (before == after) $ do
            place <- placed root
            storeImage cache key (surroundingsOf place before, image)
        _ -> pure ()
      pure program

{-| Keep the image of a program a bundle is made of among its products. A
    bundle holds its modules' own text and looks nowhere else, so it has no
    surroundings to compare. -}
recordBundled :: ProductCache -> ProgramResult -> IO ()
recordBundled cache program = mapM_ (\image -> storeImage cache bundleKey ("", image)) (imageOf program)

{-| The program a bundle carries, whose entry has been written at a path. -}
startBundled :: ProductCache -> FilePath -> IO ProgramResult
startBundled cache path = do
  stored <- lookupImage cache bundleKey
  restored <- case stored of
    Just (_, image) | Just root <- storedName <$> lastOf image ->
      let context = isolatedResolutionContext (fst (sourceRootFor path root))
       in restore cache (\name -> [modulePath held name | held <- resolutionSearchRoots context name]) image
    _ -> pure Nothing
  maybe (compileBundledProgram cache path) pure restored

bundleKey :: [ByteString]
bundleKey = ["bundle"]

{-| What a program settled as, when all of it is stored and it had nothing to
    report. The root is put last: modules that import each other are ordered
    by name among themselves, and the root may be one of them. -}
imageOf :: ProgramResult -> Maybe [StoredModule]
imageOf program = case programRoot program of
  Just root | null (programDiagnostics program) -> mapM entry (filter (/= root) (programOrder program) <> [root])
  _ -> Nothing
 where
  entry name = do
    source <- Map.lookup name (programNamedSources program)
    (product', guests) <- Map.lookup name (programStored program)
    pure (StoredModule name (sourceFingerprint source) product' guests)

{-| The program an image describes, when every module still reads as it did
    and every product is still there. -}
restore :: ProductCache -> (ModuleName -> [FilePath]) -> [StoredModule] -> IO (Maybe ProgramResult)
restore cache pathsOf image = do
  read' <- allOf [fmap ((,) (storedName held)) <$> reread (pathsOf (storedName held)) (storedDigest held) | held <- image]
  case (Map.fromList <$> read', storedName <$> lastOf image) of
    (Just sources, Just root) -> do
      loaded <- allOf [fmap ((,) (storedName held)) <$> load sources held | held <- image]
      pure (programFrom root sources . Map.fromList <$> loaded)
    _ -> pure Nothing
 where
  load sources held = case (Map.lookup (storedName held) sources, mapM (`Map.lookup` sources) (storedGuests held)) of
    (Just own, Just guests) ->
      fmap reusedResult <$> lookupChecked cache (Text.unpack (storedProduct held)) (Sources own guests)
    _ -> pure Nothing
  programFrom root sources modules = ProgramResult
    { programRoot = Just root
    , programModules = modules
    , programSources = Map.elems sources
    , programNamedSources = sources
    , programOrder = map storedName image
    , programStored = Map.fromList [(storedName held, (storedProduct held, storedGuests held)) | held <- image]
    , programDiagnostics = []
    , programContext = CompileContext (exportIndex Map.empty) emptyInterfaceGraph True noSettings Nothing
    }

{-| The text the first of these paths holds, when it is the expected one. A
    module placed earlier in the search than the one the program was made of
    is the one read, and so is not. -}
reread :: [FilePath] -> ByteString -> IO (Maybe Source)
reread paths expected = case paths of
  [] -> pure Nothing
  path : rest -> readSource path >>= \found -> case found of
    Right source | sourceFingerprint source == expected -> pure (Just source)
                 | otherwise -> pure Nothing
    Left _ -> reread rest expected

allOf :: [IO (Maybe a)] -> IO (Maybe [a])
allOf steps = case steps of
  [] -> pure (Just [])
  step : rest -> step >>= maybe (pure Nothing) (\value -> fmap (value :) <$> allOf rest)

lastOf :: [a] -> Maybe a
lastOf values = if null values then Nothing else Just (last values)
