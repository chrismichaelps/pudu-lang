{-| @Test.Compiler.VerdictSpec — a clean file is answered from its verdict only while nothing it was judged from has changed. -}
module Pudu.Compiler.VerdictSpec (verdictProperties) where

import Data.List (isPrefixOf)
import Data.Text (Text)
import qualified Data.Text.IO as TextIO
import Pudu.Compiler.Cache (ProductCache, disabledCache, openProductCacheAt, pruneProducts)
import Pudu.Compiler.Program (compileProgramCached, programDiagnostics)
import Pudu.Compiler.Verdict (answerBefore, cleanBefore, openVerdictsWith, recordAnswer, recordClean)
import System.Directory (createDirectoryIfMissing, listDirectory)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

verdictProperties :: [(String, IO Property)]
verdictProperties =
  [ ("a clean file is answered from its verdict until something it was judged from changes", testMisses)
  , ("a clean file is judged again when a project file above its source root changes", testProjectFiles)
  , ("a file is answered from its own text whatever its name", testNamedFile)
  , ("a project file that changes during the work leaves no verdict", testChangedDuring)
  , ("what a judge answered is given back while the verdict stands", testAnswered)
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

{-| The entry is nested below a manifest of its own, so the project's files
    govern its modules' directory and not the entry. -}
testProjectFiles :: IO Property
testProjectFiles = conjoin <$> mapM missesAfter
  [ ("a lock file that names a missing package", "pudu.lock", "[[package]]\nname = \"@a/b\"\nversion = \"1.0.0\"\n")
  , ("a lock file that cannot be read", "pudu.lock", "<<<<<<< HEAD\n")
  , ("the outer manifest", "pudu.toml", "[package]\nname = \"outer\"\nversion = \"0.1.0\"\nlanguage = \">=9.0\"\n")
  ]
 where
  missesAfter (what, path, contents) = withSystemTempDirectory "pudu-verdict" $ \root -> do
    let entry = root </> "src" </> "App" </> "Main.pudu"
    createDirectoryIfMissing True (root </> "src" </> "App")
    TextIO.writeFile (root </> "pudu.toml") "[package]\nname = \"outer\"\nversion = \"0.1.0\"\n"
    TextIO.writeFile (root </> "src/App/pudu.toml") "[package]\nname = \"inner\"\nversion = \"0.1.0\"\n"
    TextIO.writeFile entry "module App.Main\nfn main() -> Int { 0 }\n"
    cache <- openProductCacheAt (root </> "cache")
    _ <- judge cache entry
    held <- asked cache "check" entry
    TextIO.writeFile (root </> path) contents
    after <- asked cache "check" entry
    pure (counterexample what ((held, after) === (True, False)))

testNamedFile :: IO Property
testNamedFile = inProject $ \root entry -> do
  cache <- openProductCacheAt (root </> "cache")
  let copy = root </> "app" </> "Main.txt"
  TextIO.readFile entry >>= TextIO.writeFile copy
  _ <- judge cache copy
  TextIO.writeFile copy "module Main\nfn main() -> Int { missing }\n"
  after <- asked cache "check" copy
  pure (counterexample "the copy changed and the module of its name did not" (after === False))

testChangedDuring :: IO Property
testChangedDuring = inProject $ \root entry -> do
  cache <- openProductCacheAt (root </> "cache")
  verdicts <- openVerdictsWith cache
  _ <- cleanBefore verdicts "check" entry
  program <- compileProgramCached cache entry
  TextIO.writeFile (root </> "pudu.toml") "[package]\nname = \"sample\"\nversion = \"0.3.0\"\n"
  recordClean verdicts "check" entry program
  after <- asked cache "check" entry
  pure (counterexample "the program may have been judged from either text" (after === False))

testAnswered :: IO Property
testAnswered = inProject $ \root entry -> do
  cache <- openProductCacheAt (root </> "cache")
  verdicts <- openVerdictsWith cache
  program <- compileProgramCached cache entry
  recordAnswer verdicts "test" entry 42 program
  held <- answered cache entry
  TextIO.writeFile (root </> "src/Far.pudu") (farText "2")
  after <- answered cache entry
  pure ((held, after) === (Just 42, Nothing))
 where
  answered cache entry = openVerdictsWith cache >>= \verdicts -> answerBefore verdicts "test" entry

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
