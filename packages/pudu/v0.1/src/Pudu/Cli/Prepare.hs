{-| @Cli.Prepare.Module — `pudu prepare`: check the library ahead of the programs that use it -}
module Pudu.Cli.Prepare (prepareLibrary) where

import Control.Exception (IOException, try)
import Control.Monad (forM_, unless, when)
import Data.List (isSuffixOf, sort)
import qualified Data.Map.Strict as Map
import Pudu.Cache.Pack (writePack)
import Pudu.Compiler.Cache (collectedEntries, libraryPack, openCollectingCache)
import Pudu.Compiler.Image (startProgram)
import Pudu.Compiler.Library (libraryRoots)
import Pudu.Compiler.Program (ProgramResult (..), compileProgramCached)
import Pudu.Diagnostic (hasErrors)
import Pudu.Version (identityText)
import System.Directory (doesDirectoryExist, doesFileExist, listDirectory)
import System.Exit (exitFailure)
import System.FilePath ((</>))
import System.IO (hPutStrLn, stderr)

{-| Compile every module of the library, and the programs named, and keep what
    that produced beside the library.

    The programs are ones known to be run there. Their own products are kept
    with the library's, and so is the image a start reads, so running one of
    them compiles nothing and stores nothing. -}
prepareLibrary :: [FilePath] -> IO ()
prepareLibrary programs = do
  roots <- libraryRoots
  case roots of
    [] -> refuse "the standard library was not found"
    root : _ -> do
      missing <- filterMissing programs
      unless (null missing) $ refuse ("cannot read " <> unwords missing)
      modules <- sourcesUnder root
      cache <- openCollectingCache Map.empty
      forM_ (map (compileProgramCached,) modules <> map (startProgram,) programs) $ \(settle, path) -> do
        compiled <- settle cache path
        when (hasErrors (programDiagnostics compiled)) $
          hPutStrLn stderr ("pudu prepare: " <> path <> " does not compile and is left out")
      entries <- collectedEntries cache
      let target = libraryPack root
      written <- try (writePack identityText target entries) :: IO (Either IOException Int)
      case written of
        Left problem -> refuse ("cannot write " <> target <> ": " <> show problem)
        Right count -> putStrLn (target <> ": " <> show count <> " products of " <> show (length modules + length programs) <> " files")
 where
  refuse problem = hPutStrLn stderr ("pudu prepare: " <> problem) >> exitFailure
  filterMissing paths = map fst . filter (not . snd) . zip paths <$> mapM doesFileExist paths

sourcesUnder :: FilePath -> IO [FilePath]
sourcesUnder directory = do
  names <- sort <$> listDirectory directory
  concat <$> mapM one names
 where
  one name = do
    let path = directory </> name
    nested <- doesDirectoryExist path
    if nested then sourcesUnder path else pure [path | ".pudu" `isSuffixOf` name]
