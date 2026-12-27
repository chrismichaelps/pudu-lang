{-| @Cli.WorkspaceTests — which packages of a workspace `pudu test` runs -}
module Pudu.Cli.WorkspaceTests
  ( testDirectories
  ) where

import Data.List (nub)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler.Manifest (findManifestRoot, readManifest)
import Pudu.Package.Workspace (Workspace (..), WorkspacePackage (..), dependentsOf, enclosingWorkspace, workspacePackagesOf)
import System.Directory (getCurrentDirectory)
import System.Exit (ExitCode (..))
import System.FilePath (equalFilePath, (</>))
import System.Process (readProcessWithExitCode)

{-| The directories whose tests a run without paths covers.

    At the top of a workspace they are its own and each package's; anywhere
    else, the current one. With a revision they are, from anywhere in the
    workspace, those of the packages changed since it and of every package
    that depends on one. -}
testDirectories :: Maybe Text -> IO (Either Text [FilePath])
testDirectories since = do
  here <- getCurrentDirectory
  found <- findManifestRoot here
  workspace <- case found of
    Nothing -> pure Nothing
    Just root -> enclosingWorkspace root =<< readManifest root
  case (workspace, since) of
    (Nothing, Nothing) -> pure (Right ["."])
    (Nothing, Just _) -> pure (Left "--since chooses among the packages of a workspace, and this project is not in one")
    (Just known, Nothing)
      | equalFilePath (workspaceRoot known) here -> fmap (every known) <$> workspacePackagesOf known
      | otherwise -> pure (Right ["."])
    (Just known, Just revision) -> do
      listed <- workspacePackagesOf known
      changed <- changedSince (workspaceRoot known) revision
      case (,) <$> listed <*> changed of
        Left problem -> pure (Left problem)
        Right (packages, files) -> Right . map packageDirectory <$> dependentsOf known packages files
 where
  every known packages = nub (workspaceRoot known : map packageDirectory packages)

{-| The files that differ from where this branch left a revision, committed or
    not, and those git does not know yet. -}
changedSince :: FilePath -> Text -> IO (Either Text [FilePath])
changedSince root revision
  | "-" `Text.isPrefixOf` revision || Text.null revision = pure (Left "--since needs a revision, such as --since main")
  | otherwise = do
      top <- git root ["rev-parse", "--show-toplevel"]
      case top of
        Left problem -> pure (Left problem)
        Right shown -> do
          let repository = Text.unpack (Text.strip shown)
          differing <- git repository ["diff", "--name-only", "--no-renames", "-z", "--merge-base", Text.unpack revision, "--"]
          unknown <- git repository ["ls-files", "--others", "--exclude-standard", "-z"]
          pure (map (repository </>) <$> ((<>) <$> (names <$> differing) <*> (names <$> unknown)))
 where
  names = map Text.unpack . filter (not . Text.null) . Text.splitOn "\0"

git :: FilePath -> [String] -> IO (Either Text Text)
git directory arguments = do
  (code, out, err) <- readProcessWithExitCode "git" (["-C", directory] <> arguments) ""
  pure (if code == ExitSuccess then Right (Text.pack out) else Left (Text.strip (Text.pack err)))
