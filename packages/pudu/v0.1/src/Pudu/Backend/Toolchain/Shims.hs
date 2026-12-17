{-| @Pudu.Backend.Toolchain.Shims — the portable C the packaged foreign
    libraries need, compiled as objects beside a mobile unit.

    A unit's markers name the shims it reaches. Each becomes one object of the
    target's own compiler, reused by content across builds.
-}
module Pudu.Backend.Toolchain.Shims
  ( compileShims
  ) where

import Data.Bifunctor (second)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Backend.Toolchain.Cache (nativeKey, restoreNative, storeNative)
import Pudu.Backend.Toolchain.HostSources (sqliteSourceMarker, sqliteSources, stageSources, sysSourceMarker, sysSources)
import Pudu.Backend.Toolchain.Process (ToolchainFailure (..), invoke, problemText, tryIO)
import System.FilePath (replaceExtension, (</>))

{-| @Backend.Toolchain.Shim — the marker a unit carries to select the shim,
    its translation unit, and every packaged file that unit reads. -}
data Shim = Shim
  { shimMarker :: !Text
  , shimUnit :: !FilePath
  , shimSources :: ![(FilePath, String)]
  }

shims :: [Shim]
shims =
  [ Shim{shimMarker = sqliteSourceMarker, shimUnit = "pudu_sqlite.c", shimSources = sqliteSources}
  , Shim{shimMarker = sysSourceMarker, shimUnit = "pudu_sys.c", shimSources = sysSources}
  ]

{-| The objects of the shims `source` selects, staged under `directory`, and
    what their compiles printed. -}
compileShims :: FilePath -> [String] -> FilePath -> Text -> Int -> IO (Either ToolchainFailure ([FilePath], Text))
compileShims compiler flags directory source seconds =
  go [] [shim | shim <- shims, shimMarker shim `Text.isInfixOf` source]
 where
  go built [] = pure (Right (second Text.concat (unzip (reverse built))))
  go built (shim : rest) = do
    compiled <- compileShim compiler flags directory seconds shim
    either (pure . Left) (\object -> go (object : built) rest) compiled

compileShim :: FilePath -> [String] -> FilePath -> Int -> Shim -> IO (Either ToolchainFailure (FilePath, Text))
compileShim compiler flags directory seconds shim = do
  key <- nativeKey compiler (shimUnit shim : flags) content
  cached <- maybe (pure Nothing) (`restoreNative` object) key
  case cached of
    Just warnings -> pure (Right (object, warnings))
    Nothing -> do
      staged <- tryIO (stageSources directory (shimSources shim))
      compiled <- case staged of
        Left problem -> pure (Left (ToolchainPublishFailed (problemText problem)))
        Right () -> invoke compiler (flags <> ["-I", directory, "-c", directory </> shimUnit shim, "-o", object]) seconds
      case compiled of
        Left failure -> pure (Left failure)
        Right warnings -> do
          mapM_ (\entry -> storeNative entry object warnings) key
          pure (Right (object, warnings))
 where
  object = directory </> replaceExtension (shimUnit shim) "o"
  content = Text.intercalate "\0" [Text.pack file <> "\n" <> Text.pack text | (file, text) <- shimSources shim]
