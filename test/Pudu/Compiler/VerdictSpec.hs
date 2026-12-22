{-| @Test.Compiler.VerdictSpec — a clean file is answered from its verdict only while nothing it was judged from has changed. -}
module Pudu.Compiler.VerdictSpec (verdictProperties) where

import Data.List (isPrefixOf)
import Data.Text (Text)
import qualified Data.Text.IO as TextIO
import Pudu.Compiler.Cache (ProductCache, disabledCache, openProductCacheAt, pruneProducts)
import Pudu.Compiler.Program (compileProgramCached, programDiagnostics)
import Pudu.Compiler.Verdict (cleanBefore, openVerdictsWith, recordClean)
import System.Directory (createDirectoryIfMissing, listDirectory)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

verdictProperties :: [(String, IO Property)]
verdictProperties =
  [ ("a clean file is answered from its verdict until something it was judged from changes", testMisses)
  , ("removing old products keeps the verdicts", testPruned)
  , ("a file with a warning and a disabled cache record no verdict", testUnrecorded)
  ]

{-| A project whose entry is outside its source directory, so the entry's own
    directory is searched before the one that holds the modules it reaches. -}
inProject :: (FilePath -> FilePath -> IO a) -> IO a
inProject use = withSystemTempDirectory "pudu-verdict" $ \root -> do
  mapM_ (createDirectoryIfMissing True . (root </>)) ["app", "src"]
  mapM_ (\(path, contents) -> TextIO.writeFile (root </> path) contents) project
  use root (root </> "app" </> "Main.pudu")

project :: [(FilePath, Text)]
project =
  [ ("pudu.toml", "[package]\nname = \"sample\"\nversion = \"0.1.0\"\n")
  , ("app/Main.pudu", "module Main\nimport Near\nfn main() -> Int { Near.near() }\n")
  , ("src/Near.pudu", "module Near\nimport Far\nexport fn near() -> Int { Far.far() }\n")
  , ("src/Far.pudu", farText "1")
  ]

farText :: Text -> Text
farText value = "module Far\nexport fn far() -> Int { " <> value <> " }\n"

{-| Judge the file, then ask in a new session, as the next command would. -}
judge :: ProductCache -> FilePath -> IO Int
judge cache path = do
  program <- compileProgramCached cache path
  verdicts <- openVerdictsWith cache
  recordClean verdicts "check" path program
  pure (length (programDiagnostics program))

asked :: ProductCache -> Text -> FilePath -> IO Bool
asked cache purpose path = openVerdictsWith cache >>= \verdicts -> cleanBefore verdicts purpose path

testMisses :: IO Property
testMisses = do
  changes <- mapM missesAfter
    [ ("the file itself", "app/Main.pudu", "module Main\nimport Near\nfn main() -> Int { Near.near() + 1 }\n")
    , ("a module it reaches through another", "src/Far.pudu", farText "2")
    , ("a file that now shadows a module", "app/Far.pudu", farText "1 + 1")
    , ("the manifest", "pudu.toml", "[package]\nname = \"sample\"\nversion = \"0.2.0\"\n")
    ]
  inProject $ \root entry -> do
    cache <- openProductCacheAt (root </> "cache")
    before <- asked cache "check" entry
    problems <- judge cache entry
    again <- asked cache "check" entry
    other <- asked cache "lint" entry
    TextIO.writeFile (root </> "src/Unrelated.pudu") "module Unrelated\n"
    unrelated <- asked cache "check" entry
    pure $ conjoin $ changes <>
      [ counterexample "nothing is recorded yet" (before === False)
      , counterexample "the project is clean" (problems === 0)
      , counterexample "a clean file is answered" (again === True)
      , counterexample "another purpose is not" (other === False)
      , counterexample "a module it does not reach changes nothing" (unrelated === True)
      ]
 where
  missesAfter (what, path, contents) = inProject $ \root entry -> do
    cache <- openProductCacheAt (root </> "cache")
    _ <- judge cache entry
    held <- asked cache "check" entry
    TextIO.writeFile (root </> path) contents
    after <- asked cache "check" entry
    pure (counterexample what ((held, after) === (True, False)))

{-| Fill the directory past the bound on products, then remove the oldest. -}
testPruned :: IO Property
testPruned = inProject $ \root entry -> do
  cache <- openProductCacheAt (root </> "cache")
  _ <- judge cache entry
  [held] <- listDirectory (root </> "cache")
  let directory = root </> "cache" </> held
      filler = [directory </> ("filler" <> show number) | number <- [1 .. 5000 :: Int]]
  mapM_ (`TextIO.writeFile` "") filler
  pruneProducts cache
  left <- length . filter ("filler" `isPrefixOf`) <$> listDirectory directory
  after <- asked cache "check" entry
  pure $ conjoin
    [ counterexample "old products are removed" (left < length filler)
    , counterexample "the verdict still stands" (after === True)
    ]

testUnrecorded :: IO Property
testUnrecorded = inProject $ \root entry -> do
  cache <- openProductCacheAt (root </> "cache")
  TextIO.writeFile entry "module Main\nfn main() -> Int {\n  let unused = 1\n  return 0\n  print(\"never\")\n}\n"
  problems <- judge cache entry
  warned <- asked cache "check" entry
  mapM_ (\(path, contents) -> TextIO.writeFile (root </> path) contents) project
  _ <- judge disabledCache entry
  disabled <- asked disabledCache "check" entry
  pure $ conjoin
    [ counterexample "the program has a diagnostic" (problems > 0)
    , counterexample "a file with a diagnostic is judged again" (warned === False)
    , counterexample "a disabled cache answers nothing" (disabled === False)
    ]
