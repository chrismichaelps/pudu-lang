{-| @Program.Cli.Watch.Stamps — which files a watch sees, and what it last saw of them -}
module Pudu.Cli.Watch.Stamps (Stamps, changedNames, watchedRoot, watchedStamps) where

import Control.Exception (IOException, try)
import Data.List (isSuffixOf, sort)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe)
import qualified Data.Set as Set
import Data.Time.Clock (UTCTime)
import System.Directory
import System.FilePath (takeDirectory, takeExtension, takeFileName, (</>))

{-| Every file watched, in name order, with when it was last written and its
    size. -}
type Stamps = [(FilePath, (UTCTime, Integer))]

{-| The sources under `root` and every file under each `--also` path. -}
watchedStamps :: FilePath -> [FilePath] -> IO Stamps
watchedStamps root also = do
  sources <- sourceStamps root
  others <- mapM (fileStamps (const True)) also
  pure (Map.toAscList (Map.fromList (sources <> concat others)))

{-| The files added, removed or written between two looks. -}
changedNames :: Stamps -> Stamps -> [FilePath]
changedNames before after =
  Map.keys (Map.differenceWith unchanged (Map.fromList after) (Map.fromList before))
    <> Map.keys (Map.difference (Map.fromList before) (Map.fromList after))
 where
  unchanged current previous = if current == previous then Nothing else Just current

{-| The directory whose sources are watched.

    The project root when the program sits in one, so that a service in `src`
    still notices a change to a module in `test` or to a sibling directory the
    manifest names. The program's own directory otherwise. -}
watchedRoot :: FilePath -> IO FilePath
watchedRoot path = do
  full <- canonicalizePath path
  let here = takeDirectory full
  found <- nearestManifest here
  pure (fromMaybe here found)

{-| The nearest directory at or above this one holding a manifest. -}
nearestManifest :: FilePath -> IO (Maybe FilePath)
nearestManifest directory = do
  present <- doesFileExist (directory </> "pudu.toml")
  if present
    then pure (Just directory)
    else do
      let above = takeDirectory directory
      if above == directory then pure Nothing else nearestManifest above

{-| Every source under a directory, with when it was last written.

    Sorted, so that two readings can be compared directly. Directories whose
    contents are written by tools rather than by people are skipped: watching
    `.pudu` files a build produced would restart the program in response to its
    own output. -}
sourceStamps :: FilePath -> IO Stamps
sourceStamps = fileStamps (\full -> takeExtension full == ".pudu" || takeFileName full == "pudu.toml")

{-| Every file under a path that `wanted` admits, with when it was last written
    and its size; a path that is a file is that file alone. -}
fileStamps :: (FilePath -> Bool) -> FilePath -> IO Stamps
fileStamps wanted top = do
  isFile <- doesFileExist top
  if isFile then stampOf top else sort <$> walk Set.empty top
 where
  walk ancestors directory = do
    resolved <- try (canonicalizePath directory) :: IO (Either IOException FilePath)
    case resolved of
      Left _ -> pure []
      Right canonical
        | Set.member canonical ancestors -> pure []
        | otherwise -> do
            entries <- try (listDirectory directory) :: IO (Either IOException [FilePath])
            case entries of
              Left _ -> pure []
              Right names -> concat <$> mapM (one (Set.insert canonical ancestors) directory) names
  one ancestors directory name
    | ignored name = pure []
    | otherwise = do
        let full = directory </> name
        isDirectory <- doesDirectoryExist full
        if isDirectory
          then walk ancestors full
          else if wanted full then stampOf full else pure []
  stampOf full = do
    stamp <- try ((,) <$> getModificationTime full <*> getFileSize full)
      :: IO (Either IOException (UTCTime, Integer))
    pure (either (const []) (\at -> [(full, at)]) stamp)
  -- Directories whose contents tools write, and an editor's own files: a
  -- restart in answer to the program's output, or to a swap file, is noise.
  ignored name =
    name `elem` [".git", ".pudu", "dist-newstyle", "node_modules", "target", ".vercel", ".DS_Store"]
      || "~" `isSuffixOf` name
      || ".swp" `isSuffixOf` name
