{-| @Test.Backend.DesktopTargetSpec — desktop triples, the compilers looked for
    on each host, the guard against a compiler for something else, and
    constants settled without the loader. -}
module Pudu.Backend.DesktopTargetSpec (desktopTargetProperties) where

import Control.Exception (bracket)
import Data.Foldable (for_)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Backend.Emit (EmittedUnit (..), EntryForm (..), emitUnit)
import Pudu.Backend.Runtime.Host.Foreign (foreignLoaderMarker)
import Pudu.Backend.Target.Desktop
import Pudu.Backend.Toolchain (ToolchainFailure (..), ToolchainRequest (..), compileNative)
import Pudu.Compiler.Frame (lowerFrames)
import Pudu.Compiler.Lower (LowerResult (..), lowerProgram, programNativeModules)
import Pudu.Compiler.Program (compileProgram, programDiagnostics, programSources)
import Pudu.Version (versionText)
import System.Directory (createFileLink, doesFileExist, findExecutable)
import System.Environment (lookupEnv, setEnv, unsetEnv)
import System.FilePath ((</>))
import System.Info (os)
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, once, property, (===))

desktopTargetProperties :: [(String, IO Property)]
desktopTargetProperties =
  [ ("desktop targets answer to their triples and aliases only", pure (once triples))
  , ("desktop targets look for their own compilers in order", pure (once candidates))
  , ("desktop builds name every compiler they looked for", once <$> missingCompiler)
  , ("desktop builds refuse a compiler for another target", once <$> wrongCompiler)
  , ("desktop builds pass over a compiler for another target", once <$> passedOver)
  , ("systems constants settle without the foreign loader", once <$> settledWithoutLoader)
  ]

triples :: Property
triples = conjoin
  [ desktopTargetNames ===
      [ "aarch64-apple-darwin", "aarch64-linux-gnu", "aarch64-linux-musl", "aarch64-w64-mingw32"
      , "x86_64-apple-darwin", "x86_64-linux-gnu", "x86_64-linux-musl", "x86_64-w64-mingw32" ]
  , conjoin [fmap desktopTriple (desktopTargetNamed name) === Just name | name <- desktopTargetNames]
  , named "arm64-apple-macos" === Just "aarch64-apple-darwin"
  , named "x86_64-unknown-linux-musl" === Just "x86_64-linux-musl"
  , named "x86_64-pc-windows-gnu" === Just "x86_64-w64-mingw32"
  , conjoin [counterexample (Text.unpack name) (named name === Nothing) | name <- ["", "linux", "x86_64", "x86_64-linux-gnu ", "ios-arm64", "linux-musl-x86_64"]]
  , fmap (platformSuffix . desktopPlatform) (desktopTargetNamed "aarch64-w64-mingw32") === Just ".exe"
  , platformLinkFlags (hostPlatform "freebsd") === ["-lm", "-pthread"]
  ]
 where
  named = fmap desktopTriple . desktopTargetNamed

candidates :: Property
candidates = conjoin
  [ looked "linux" "x86_64" "aarch64-linux-gnu" === Just (prefixed "aarch64-linux-gnu")
  , looked "linux" "x86_64" "x86_64-linux-gnu" === Just (prefixed "x86_64-linux-gnu" <> [hostCompiler])
  , looked "darwin" "aarch64" "x86_64-apple-darwin"
      === Just (prefixed "x86_64-apple-darwin" <> [CompilerCandidate "cc" ["-target", "x86_64-apple-macos11.0"] "x86_64-apple-darwin-pkg-config"])
  , looked "darwin" "aarch64" "aarch64-apple-darwin"
      === Just (prefixed "aarch64-apple-darwin" <> [hostCompiler{candidateSelection = ["-target", "aarch64-apple-macos11.0"]}])
  , looked "darwin" "aarch64" "x86_64-w64-mingw32" === Just (prefixed "x86_64-w64-mingw32")
  ]
 where
  looked system machine name = compilerCandidates system machine <$> desktopTargetNamed name
  prefixed triple = [CompilerCandidate (triple <> "-" <> tool) [] (triple <> "-pkg-config") | tool <- ["gcc", "clang", "cc"]]

-- A host never carries a compiler for this one under an empty search path.
missingCompiler :: IO Property
missingCompiler = withSystemTempDirectory "pudu-desktop-missing" $ \root ->
  withEnvironment [("PUDU_CC", Nothing), ("PATH", Just root)] $ do
    built <- buildFor foreignTriple (root </> "out")
    published <- doesFileExist (root </> "out")
    pure $ conjoin
      [ built === Left (ToolchainNotFound (Text.intercalate ", " [foreignTriple <> "-" <> tool | tool <- ["gcc", "clang", "cc"]]))
      , published === False
      ]

wrongCompiler :: IO Property
wrongCompiler = do
  compiler <- findExecutable "cc"
  case compiler of
    Nothing -> pure (property True)
    Just executable -> withSystemTempDirectory "pudu-desktop-guard" $ \root ->
      withEnvironment [("PUDU_CC", Just executable)] $ do
        built <- buildFor foreignTriple (root </> "out")
        published <- doesFileExist (root </> "out")
        let said = case built of
              Left (ToolchainWrongTarget named triple output) ->
                named == Text.pack executable && triple == foreignTriple && not (Text.null output)
              _ -> False
        pure (conjoin [counterexample (show built) said, published === False])

-- The machine's own compiler under the target's name is not the target's.
passedOver :: IO Property
passedOver = do
  compiler <- findExecutable "cc"
  case compiler of
    Nothing -> pure (property True)
    Just executable -> withSystemTempDirectory "pudu-desktop-passed" $ \root -> do
      createFileLink executable (root </> (Text.unpack foreignTriple <> "-gcc"))
      withEnvironment [("PUDU_CC", Nothing), ("PATH", Just root)] $ do
        built <- buildFor foreignTriple (root </> "out")
        pure $ counterexample (show built) $ case built of
          Left (ToolchainNotFound _) -> True
          _ -> False

-- A triple whose system this host is not.
foreignTriple :: Text
foreignTriple = if os == "linux" then "aarch64-w64-mingw32" else "aarch64-linux-gnu"

buildFor :: Text -> FilePath -> IO (Either ToolchainFailure Text)
buildFor triple output = compileNative ToolchainRequest
  { toolchainSource = "#include <stdlib.h>\nint main(void) { return 0; }\n"
  , toolchainOutput = output
  , toolchainTarget = desktopTargetNamed triple
  }

settledWithoutLoader :: IO Property
settledWithoutLoader = do
  constants <- emitted
    [ "import Std.C.Errno as Errno", "import Std.C.Types as CTypes", "import Std.Posix.Mman as Mman"
    , "fn main() -> Int { Errno.eagain() + CTypes.sizeofLong() + Mman.mapAnonymous() }" ]
  mixed <- emitted
    [ "import Std.C.Errno as Errno"
    , "fn main() -> Int { Errno.clear()", "  Errno.get() + Errno.eperm() }" ]
  pure $ conjoin
    [ with constants $ \unit -> conjoin
        [ counterexample "constants call the settled tables" (property (all (`Text.isInfixOf` emittedSource unit) ["pudu_sys_errno_const", "pudu_sys_c_sizeof", "pudu_sys_posix_const"]))
        , counterexample "constants need no loader" (foreignLoaderMarker `Text.isInfixOf` emittedSource unit === False)
        , counterexample "constants need no shim" (Set.member "host_foreign_sys" (emittedParts unit) === False)
        ]
    , with mixed $ \unit -> conjoin
        [ counterexample "a shim call keeps the loader" (foreignLoaderMarker `Text.isInfixOf` emittedSource unit === True)
        , counterexample "a shim call keeps the shim" (Set.member "host_foreign_sys" (emittedParts unit) === True)
        ]
    ]
 where
  with (Left problem) _ = counterexample problem (property False)
  with (Right unit) test = test unit

emitted :: [Text] -> IO (Either String EmittedUnit)
emitted body = withSystemTempDirectory "pudu-settled" $ \root -> do
  let path = root </> "Main.pudu"
  TextIO.writeFile path (Text.unlines ("module Main" : body))
  program <- compileProgram path
  pure $ case lowerProgram "main" <$> programNativeModules program of
    Nothing -> Left (show (programDiagnostics program))
    Just (LowerRefused refusals) -> Left (show refusals)
    Just (Lowered core) ->
      either (Left . show) Right (lowerFrames core >>= emitUnit ExecutableEntry versionText (programSources program))

withEnvironment :: [(String, Maybe String)] -> IO a -> IO a
withEnvironment changes action = bracket
  (traverse (\(name, value) -> (,) name <$> lookupEnv name <* put name value) changes)
  (\saved -> for_ saved (uncurry put))
  (const action)
 where
  put name = maybe (unsetEnv name) (setEnv name)
