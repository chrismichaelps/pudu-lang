{-| @Package.Workspace — several packages in one repository

    A `pudu.toml` with a `[workspace]` table names the directories its packages
    are in. The packages share one `pudu.lock` and one `deps/`, both beside that
    file, and name each other as they name any package, `"@owner/repo/json" =
    "^1.2"`, so a manifest means the same here and once released.

    A package named that way is in a directory of its own name. Its place
    follows from the table, so finding one reads one manifest however many
    packages there are; only an install reads them all. -}
module Pudu.Package.Workspace
  ( Workspace (..)
  , WorkspacePackage (..)
  , enclosingWorkspace
  , workspacePackagesOf
  , packageNamed
  , memberDirectories
  , holdsDirectory
  , dependentsOf
  ) where

import Control.Monad (filterM)
import Data.List (sort)
import qualified Data.Map.Strict as Map
import Data.Maybe (isJust)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler.Manifest.Parse
  ( Dependency (..)
  , Manifest (..)
  , WorkspaceTable (..)
  , dependencyPath
  , emptyManifest
  , parseManifest
  )
import Pudu.Package.Identity (PackageId (..), parsePackageId, renderPackageId)
import Pudu.Package.ProjectFile (readProjectFile)
import System.Directory
  ( canonicalizePath
  , doesDirectoryExist
  , doesFileExist
  , listDirectory
  , makeAbsolute
  , makeRelativeToCurrentDirectory
  )
import System.FilePath (makeRelative, normalise, splitDirectories, takeDirectory, takeFileName, (</>))

data Workspace = Workspace
  { workspaceRoot :: !FilePath
  , workspaceManifest :: !Manifest
  }

data WorkspacePackage = WorkspacePackage
  { packageId :: !PackageId
  , packageDirectory :: !FilePath
  , packageManifest :: !Manifest
  }

{-| The directories above a package searched for its workspace. -}
workspaceReach :: Int
workspaceReach = 6

{-| The manifest of a directory, empty when it cannot be read. -}
manifestAt :: FilePath -> IO Manifest
manifestAt directory = either (const emptyManifest) parseManifest <$> readProjectFile (manifestIn directory)

manifestIn :: FilePath -> FilePath
manifestIn directory = directory </> "pudu.toml"

{-| The workspace a project belongs to: its own, or the nearest one above that
    lists its directory. One above that does not list it is not its own, so a
    project kept inside another's tree stays apart. -}
enclosingWorkspace :: FilePath -> Manifest -> IO (Maybe Workspace)
enclosingWorkspace root manifest
  | isJust (manifestWorkspace manifest) = pure (Just (Workspace root manifest))
  | otherwise = do
      start <- makeAbsolute root
      climb start (takeDirectory start) workspaceReach
 where
  climb start directory remaining
    | remaining == 0 = pure Nothing
    | otherwise = do
        present <- doesFileExist (manifestIn directory)
        above <- if present then manifestAt directory else pure emptyManifest
        let parent = takeDirectory directory
        if holdsDirectory above (makeRelative directory start)
          then do
            shown <- makeRelativeToCurrentDirectory directory
            pure (Just (Workspace shown above))
          else if parent == directory then pure Nothing else climb start parent (remaining - 1)

{-| Whether a manifest's workspace lists a directory, written from its own. -}
holdsDirectory :: Manifest -> FilePath -> Bool
holdsDirectory manifest directory = case manifestWorkspace manifest of
  Nothing -> False
  Just table -> any matches (workspacePackages table) && not (any matches (workspaceExclude table))
 where
  segments = splitDirectories (normalise directory)
  matches written = case reverse (segmentsOf written) of
    "*" : above -> length segments == length above + 1 && take (length above) segments == reverse above
    _ -> segments == segmentsOf written

segmentsOf :: Text -> [FilePath]
segmentsOf = filter (`notElem` ["", "."]) . map Text.unpack . Text.splitOn "/"

{-| The directories a package of a name can be in, from the top of the
    repository. -}
memberDirectories :: Manifest -> Text -> [FilePath]
memberDirectories manifest member =
  [ place
  | Just table <- [manifestWorkspace manifest]
  , written <- workspacePackages table
  , Just place <- [placeIn (segmentsOf written)]
  , holdsDirectory manifest place
  ]
 where
  name = Text.unpack member
  placeIn segments = case reverse segments of
    "*" : above -> Just (joined (reverse (name : above)))
    final : _ | final == name -> Just (joined segments)
    _ -> Nothing

{-| A directory of a repository is written with `/` on every system. -}
joined :: [FilePath] -> FilePath
joined segments = case segments of
  [] -> ""
  first : rest -> foldl (\path segment -> path <> "/" <> segment) first rest

{-| The package a dependency names, when it is one of the workspace's. -}
packageNamed :: Workspace -> PackageId -> IO (Maybe WorkspacePackage)
packageNamed workspace package = case package of
  Member _ _ member -> firstNamed (memberDirectories (workspaceManifest workspace) member)
  _ | manifestName (workspaceManifest workspace) == Just (renderPackageId package) ->
        pure (Just (WorkspacePackage package (workspaceRoot workspace) (workspaceManifest workspace)))
    | otherwise -> pure Nothing
 where
  firstNamed [] = pure Nothing
  firstNamed (place : rest) = do
    let directory = workspaceRoot workspace </> place
    present <- doesFileExist (manifestIn directory)
    own <- if present then manifestAt directory else pure emptyManifest
    if manifestName own == Just (renderPackageId package)
      then pure (Just (WorkspacePackage package directory own))
      else firstNamed rest

{-| Every package of a workspace, its own first when it has a name, or what
    stops them being one workspace. -}
workspacePackagesOf :: Workspace -> IO (Either Text [WorkspacePackage])
workspacePackagesOf workspace = do
  listed <- mapM expand written
  case sequence listed of
    Left problem -> pure (Left problem)
    Right found -> do
      let places = Set.toList (Set.fromList (filter (holdsDirectory manifest) (concat found)))
      members <- mapM member places
      pure (sequence members >>= agreeing . (own <>))
 where
  manifest = workspaceManifest workspace
  written = maybe [] workspacePackages (manifestWorkspace manifest)
  own =
    [ WorkspacePackage package (workspaceRoot workspace) manifest
    | Just (Right package) <- [parsePackageId <$> manifestName manifest]
    ]
  expand pattern' = case reverse (segmentsOf pattern') of
    segments
      | ".." `elem` segments || "*" `elem` drop 1 segments || null segments ->
          pure (Left ("[workspace] packages: \"" <> pattern' <> "\" is not a directory inside this one, or one ending in /*"))
    "*" : above -> do
      let parent = joined (reverse above)
          directory = workspaceRoot workspace </> parent
      present <- doesDirectoryExist directory
      names <- if present then listDirectory directory else pure []
      let candidates = [if null parent then name else parent <> "/" <> name | name <- sort names, take 1 name /= ".", name /= "deps"]
      Right <$> filterM (doesFileExist . manifestIn . (workspaceRoot workspace </>)) candidates
    segments -> do
      let place = joined (reverse segments)
      present <- doesFileExist (manifestIn (workspaceRoot workspace </> place))
      pure (if present then Right [place] else Left ("[workspace] packages: " <> Text.pack place <> " has no pudu.toml"))
  member place = do
    let directory = workspaceRoot workspace </> place
        shown = Text.pack (manifestIn place)
    own' <- manifestAt directory
    pure $ case parsePackageId <$> manifestName own' of
      _ | isJust (manifestWorkspace own') -> Left (shown <> " has a [workspace] of its own; a workspace may not hold another")
      Nothing -> Left (shown <> " gives no name; a package of a workspace needs one")
      Just (Left problem) -> Left (shown <> ": " <> problem)
      Just (Right package@(Member _ _ name))
        | Text.unpack name /= takeFileName place ->
            Left (shown <> " names " <> renderPackageId package <> ", so its directory must be called " <> name)
      Just (Right package@(Registered _ _)) ->
        Left (shown <> " names " <> renderPackageId package <> ", the package at the top of a repository; one in a directory is " <> renderPackageId package <> "/" <> Text.pack (takeFileName place))
      Just (Right package) -> Right (WorkspacePackage package directory own')

{-| Packages with one owner and repository, and a name each. -}
agreeing :: [WorkspacePackage] -> Either Text [WorkspacePackage]
agreeing packages
  | (package, first, second) : _ <- repeated =
      Left (renderPackageId package <> " is the name of two packages, in " <> Text.pack first <> " and " <> Text.pack second)
  | first : second : _ <- Set.toList repositories =
      Left ("the packages of one workspace are in one repository, and these name @" <> first <> " and @" <> second)
  | otherwise = Right packages
 where
  repeated = duplicates Map.empty packages
  duplicates _ [] = []
  duplicates seen (WorkspacePackage package directory _ : rest) = case Map.lookup package seen of
    Just earlier -> (package, earlier, directory) : duplicates seen rest
    Nothing -> duplicates (Map.insert package directory seen) rest
  repositories = Set.fromList (concatMap (repositoryOf . packageId) packages)
  repositoryOf package = case package of
    Registered owner name -> [owner <> "/" <> name]
    Member owner name _ -> [owner <> "/" <> name]
    LocalName _ -> []

{-| The packages that hold a changed directory's files, and every package that
    depends on one of them, in the order given. A file in no package counts for
    all of them, as do the workspace's own manifest and lock. -}
dependentsOf :: Workspace -> [WorkspacePackage] -> [FilePath] -> IO [WorkspacePackage]
dependentsOf workspace packages files = do
  top <- canonicalizePath (workspaceRoot workspace)
  keys <- mapM (canonicalizePath . packageDirectory) packages
  let byDirectory = Map.fromList (zip keys (map packageId packages))
      byName = Set.fromList (map packageId packages)
      holder file
        | file `elem` [manifestIn top, top </> "pudu.lock"] = Nothing
        | otherwise = firstHeld (takeDirectory file)
      firstHeld directory = case Map.lookup directory byDirectory of
        Just package -> Just package
        Nothing | takeDirectory directory == directory -> Nothing
        Nothing -> firstHeld (takeDirectory directory)
  edges <- concat <$> mapM (uses byDirectory byName) (zip keys packages)
  holders <- mapM (fmap holder . canonicalizePath) files
  let dependents = Map.fromListWith (<>) edges
      reach seen [] = seen
      reach seen (package : rest)
        | Set.member package seen = reach seen rest
        | otherwise = reach (Set.insert package seen) (Map.findWithDefault [] package dependents <> rest)
      affected = if any (== Nothing) holders then byName else reach Set.empty [package | Just package <- holders]
  pure [package | package <- packages, Set.member (packageId package) affected]
 where
  uses byDirectory byName (directory, package) = concat <$> mapM (used byDirectory byName directory package) (manifestDependencies (packageManifest package))
  used byDirectory byName directory package dependency = case dependencyPath dependency of
    Just path -> do
      key <- canonicalizePath (directory </> path)
      pure [(on, [packageId package]) | Just on <- [Map.lookup key byDirectory]]
    Nothing -> pure [(on, [packageId package]) | Right on <- [parsePackageId (dependencyName dependency)], Set.member on byName]
