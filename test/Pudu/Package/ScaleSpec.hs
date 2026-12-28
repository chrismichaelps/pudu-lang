{-| @Test.Pudu.Package.ScaleSpec — large graphs, shared caches, and locks that hold -}
module Pudu.Package.ScaleSpec
  ( packageScaleProperties
  ) where

import Control.Monad (forM, forM_)
import Data.IORef (atomicModifyIORef', newIORef, readIORef)
import Data.List (sortOn)
import qualified Data.Map.Strict as Map
import Data.Maybe (listToMaybe, mapMaybe)
import Data.Ord (Down (..))
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Package.Concurrent (forConcurrently)
import Pudu.Package.Git (cacheRoot)
import Pudu.Package.Identity (PackageId (..), parsePackageId, renderPackageId)
import Pudu.Package.Install (Options (..), Outcome (..), defaultOptions, synchronise)
import Pudu.Package.Lock (Lock (..), LockEntry (..), emptyLock)
import Pudu.Package.Solve
  ( Node (..)
  , NodeSource (..)
  , Preference (..)
  , Registry (..)
  , ReleaseInfo (..)
  , Want (..)
  , noRegistry
  , solve
  )
import Pudu.Package.Version (parseRequirement, parseVersion, satisfies)
import System.Directory (createDirectoryIfMissing, listDirectory, removeDirectoryRecursive)
import System.Environment (setEnv, unsetEnv)
import System.Exit (ExitCode (..))
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import System.Process (readProcessWithExitCode)
import System.Timeout (timeout)
import Test.QuickCheck (Gen, Property, choose, conjoin, counterexample, elements, generate, property, sublistOf, vectorOf, (===))

packageScaleProperties :: [(String, IO Property)]
packageScaleProperties =
  [ ("the package solver answers what an exhaustive search answers", testSameAnswer)
  , ("packages unrelated to a conflict add no work to the package solver", testUnrelated)
  , ("a locked release that fits is used without listing its package", testLockedFirst)
  , ("a package release that cannot be followed is refused by name", testUnusable)
  , ("only the project may name a recent package release", testRecentByProject)
  , ("a package held by a repository answers release requirements in any order", testFixedAnyOrder)
  , ("a package lock checksum that differs stops the install", testChecksumHolds)
  , ("path packages that share a third are one package", testSharedPath)
  , ("a cycle of path packages names its members", testPathCycle)
  , ("a machine's line endings do not change a package digest", testLineEndings)
  , ("a damaged package clone is replaced", testDamagedClone)
  , ("package installs sharing an empty cache all succeed", testSharedCache)
  ]

{-| Packages by name, with each release's version and requirements. -}
type Table = [(Text, [(Text, [(Text, Text)])])]

registryOf :: Table -> Registry
registryOf table = noRegistry{registryReleases = \package -> pure (maybe (Left "unknown") (Right . releasesIn) (lookup (renderPackageId package) table))}

releasesIn :: [(Text, [(Text, Text)])] -> [ReleaseInfo]
releasesIn releases = [ReleaseInfo v version dependencies "" "" False False Nothing | (version, dependencies) <- releases, Right v <- [parseVersion version]]

fresh :: Preference
fresh = Preference Map.empty (const False)

rootWants :: [(Text, Text)] -> [(Text, PackageId, Want)]
rootWants wants = [("pudu.toml", package, WantRelease requirement) | (name, requirement) <- wants, Right package <- [parsePackageId name]]

chosenIn :: Either Text [Node] -> Maybe (Map.Map Text Text)
chosenIn = either (const Nothing) (Just . Map.fromList . map (\n -> (renderPackageId (nodeId n), nodeVersion n)))

{-| Every combination in the solver's order, skipping nothing. -}
exhaustive :: Table -> [(Text, Text)] -> Maybe (Map.Map Text Text)
exhaustive table = go Map.empty Map.empty
 where
  go chosen _ [] = Just chosen
  go chosen asked ((name, requirement) : rest) =
    let everyone = requirement : Map.findWithDefault [] name asked
        asked' = Map.insert name everyone asked
        accepted version = all (`accepts` version) everyone
        newestFirst = sortOn (Down . either (const Nothing) Just . parseVersion . fst)
     in case Map.lookup name chosen of
          Just version -> if accepted version then go chosen asked' rest else Nothing
          Nothing ->
            listToMaybe
              ( mapMaybe
                  (\(version, dependencies) -> go (Map.insert name version chosen) asked' (rest <> dependencies))
                  (newestFirst (filter (accepted . fst) (maybe [] id (lookup name table))))
              )
  accepts requirement version = case (parseRequirement requirement, parseVersion version) of
    (Right r, Right v) -> satisfies r v
    _ -> False

names :: [Text]
names = ["@g/a", "@g/b", "@g/c", "@g/d", "@g/e"]

versions :: [Text]
versions = ["1.0.0", "1.1.0", "2.0.0"]

graph :: Gen (Table, [(Text, Text)])
graph = do
  table <- forM names $ \name -> do
    held <- sublistOf versions
    releases <- forM held $ \version -> do
      count <- choose (0, 2 :: Int)
      dependencies <- vectorOf count ((,) <$> elements (filter (/= name) names) <*> requirement)
      pure (version, Map.toList (Map.fromList dependencies))
    pure (name, releases)
  count <- choose (1, 3 :: Int)
  wants <- vectorOf count ((,) <$> elements names <*> requirement)
  pure (table, Map.toList (Map.fromList wants))
 where
  requirement = elements ["*", "^1.0", "^2.0", "=1.0.0", "=1.1.0", "<1.1", ">=1.1"]

testSameAnswer :: IO Property
testSameAnswer = do
  graphs <- generate (vectorOf sampledGraphs graph)
  results <- forM graphs $ \(table, wants) -> do
    answer <- solve (registryOf table) fresh (rootWants wants)
    pure (counterexample (show (table, wants)) (chosenIn answer === exhaustive table wants))
  pure (conjoin results)

sampledGraphs :: Int
sampledGraphs = 3000

testUnrelated :: IO Property
testUnrelated = do
  let bystanders = [("@u/p" <> Text.pack (show n), [("1." <> Text.pack (show v) <> ".0", []) | v <- [0 .. 19 :: Int]]) | n <- [0 .. 39 :: Int]]
      disputed = ("@u/z", [("1.0.0", []), ("2.0.0", [])])
      wants = [(name, "^1.0") | (name, _) <- bystanders] <> [("@u/x", "^1.0"), ("@u/y", "^1.0")]
      needing requirement = [("1.0.0", [("@u/z", requirement)])]
      hopeless = registryOf (disputed : ("@u/x", needing "^1.0") : ("@u/y", needing "^2.0") : bystanders)
      older = registryOf (disputed : ("@u/x", ("1.1.0", [("@u/z", "^2.0")]) : needing "^1.0") : ("@u/y", needing "^1.0") : bystanders)
  refused <- timeout tenSeconds (solve hopeless fresh (rootWants wants))
  settled <- timeout tenSeconds (solve older fresh (rootWants wants))
  let answer = settled >>= chosenIn
  pure $ conjoin
    [ counterexample "the conflict is reported in time" (maybe False (leftWith "^1.0 asked by @u/x 1.0.0") refused)
    , counterexample "only the package in the conflict moves" (fmap (Map.lookup "@u/x") answer === Just (Just "1.0.0"))
    , counterexample "a bystander keeps its newest release" (fmap (Map.lookup "@u/p39") answer === Just (Just "1.19.0"))
    ]
 where
  tenSeconds = 10000000

testLockedFirst :: IO Property
testLockedFirst = do
  listed <- newIORef []
  let kit = Registered "a" "kit"
      registry =
        noRegistry
          { registryReleases = \package -> do
              atomicModifyIORef' listed (\seen -> (package : seen, ()))
              pure (Right (releasesIn [("1.0.0", []), ("2.0.0", [])]))
          , registryLocked = \_ -> pure (listToMaybe (releasesIn [("1.0.0", [])]))
          }
      locked = Preference (Map.fromList [(kit, "1.0.0")]) (const False)
  kept <- solve registry locked (rootWants [("@a/kit", "^1.0")])
  before <- readIORef listed
  raised <- solve registry locked (rootWants [("@a/kit", "^2.0")])
  after <- readIORef listed
  updated <- solve registry locked{refreshed = const True} (rootWants [("@a/kit", "*")])
  pure $ conjoin
    [ fmap Map.elems (chosenIn kept) === Just ["1.0.0"]
    , counterexample "nothing was listed" (before === [])
    , fmap Map.elems (chosenIn raised) === Just ["2.0.0"]
    , after === [kit]
    , fmap Map.elems (chosenIn updated) === Just ["2.0.0"]
    ]

testUnusable :: IO Property
testUnusable = do
  let broken release = release{releaseProblem = Just "other is named by its repository"}
      registry good = noRegistry{registryReleases = \_ -> pure (Right (map broken (releasesIn [("1.1.0", [])]) <> releasesIn good))}
  refused <- solve (registry []) fresh (rootWants [("@a/kit", "^1.0")])
  older <- solve (registry [("1.0.0", [])]) fresh (rootWants [("@a/kit", "^1.0")])
  pure $ conjoin
    [ counterexample (show refused) (leftWith "@a/kit 1.1.0 cannot be installed: its dependency other is named by its repository" refused)
    , fmap Map.elems (chosenIn older) === Just ["1.0.0"]
    ]

testRecentByProject :: IO Property
testRecentByProject = do
  let recently release = release{releaseRecent = releaseVersion release `notElem` settled}
      settled = map releaseVersion (releasesIn [("1.0.0", [])])
      held = [("@a/kit", [("1.0.0", []), ("2.0.0", [])]), ("@a/user", [("1.0.0", [("@a/kit", "=2.0.0")])])]
      registry = noRegistry{registryReleases = \package -> pure (Right (map recently (maybe [] releasesIn (lookup (renderPackageId package) held))))}
  byPackage <- forM [["@a/user"], ["@a/kit", "@a/user"], ["@a/user", "@a/kit"]] $ \order -> solve registry fresh (rootWants [(name, "*") | name <- order])
  byProject <- solve registry fresh (rootWants [("@a/kit", "=2.0.0"), ("@a/user", "*")])
  pure $ conjoin
    [ conjoin [counterexample (show refused) (leftWith "@a/kit@2.0.0" refused) | refused <- byPackage]
    , fmap (Map.lookup "@a/kit") (chosenIn byProject) === Just (Just "2.0.0")
    ]

testFixedAnyOrder :: IO Property
testFixedAnyOrder = do
  let registry = registryOf [("@a/kit", [("1.5.0", [])]), ("@a/user", [("1.0.0", [("@a/kit", "^1.0")])])]
      kit = Registered "a" "kit"
      source = FromPath "/kit"
      near = ("pudu.toml", LocalName "near", WantFixed (FromPath "/near") "0.1.0" "Near" [("@a/kit", WantFixed source "1.2.0" "Kit" [])])
      registered = rootWants [("@a/user", "*"), ("@a/kit", "^1.0")]
  answers <- forM [near : registered, registered <> [near]] (solve registry fresh)
  pure (conjoin [counterexample (show answer) (either (const []) (\nodes -> [nodeSource n | n <- nodes, nodeId n == kit]) answer === [source]) | answer <- answers])

leftWith :: Text -> Either Text a -> Bool
leftWith needle = either (needle `Text.isInfixOf`) (const False)

{-| A repository holding one tagged library, and a directory for projects. -}
withLibrary :: (FilePath -> FilePath -> IO Property) -> IO Property
withLibrary body = withSystemTempDirectory "pudu-scale" $ \root -> do
  setEnv "PUDU_HOME" (root </> "home")
  let library = root </> "kit"
  createDirectoryIfMissing True (library </> "src")
  TextIO.writeFile (library </> "pudu.toml") "[package]\nname = \"@ada/kit\"\nversion = \"0.1.0\"\n"
  TextIO.writeFile (library </> "src" </> "Kit.pudu") "module Kit\n\nexport fn one() -> Int { 1 }\n"
  ran <- forM [["init", "-q"], ["add", "."], ["-c", "user.email=t@t", "-c", "user.name=t", "commit", "-qm", "one"], ["tag", "v0.1.0"]] $ \arguments -> do
    (code, _, _) <- readProcessWithExitCode "git" (["-C", library] <> arguments) ""
    pure code
  if all (== ExitSuccess) ran
    then body library root
    else pure (counterexample "git could not build the fixture repository" (property False))

manifestFor :: FilePath -> Text
manifestFor library = "[package]\nname = \"app\"\n\n[dependencies]\nkit = { git = \"file://" <> Text.pack library <> "\", rev = \"v0.1.0\" }\n"

installIn :: Options -> FilePath -> Text -> Lock -> IO (Either Text Outcome)
installIn options project manifest lock = do
  createDirectoryIfMissing True project
  TextIO.writeFile (project </> "pudu.toml") manifest
  synchronise noRegistry options project manifest lock

checksums :: Outcome -> [Text]
checksums = map entryChecksum . lockEntries . outcomeLock

withOutcome :: Either Text Outcome -> (Outcome -> IO Property) -> IO Property
withOutcome result body = either (\problem -> pure (counterexample (Text.unpack problem) (property False))) body result

testChecksumHolds :: IO Property
testChecksumHolds = withLibrary $ \library root -> do
  let project = root </> "app"
      manifest = manifestFor library
  first <- installIn defaultOptions project manifest emptyLock
  withOutcome first $ \outcome -> do
    let altered = Lock [entry{entryChecksum = "sha256:0000"} | entry <- lockEntries (outcomeLock outcome)]
    TextIO.writeFile (project </> "pudu.lock") "unchanged"
    refused <- installIn defaultOptions project manifest altered
    kept <- TextIO.readFile (project </> "pudu.lock")
    updated <- installIn defaultOptions{optionRefresh = const True} project manifest altered
    pure $ conjoin
      [ counterexample "both digests are named" (leftWith "pudu.lock records sha256:0000" (() <$ refused))
      , counterexample "the way out is named" (leftWith "pudu update kit" (() <$ refused))
      , kept === "unchanged"
      , fmap checksums updated === Right (checksums outcome)
      ]

{-| Directories named by one another, by name and dependency names. -}
writePackages :: FilePath -> [(Text, [Text])] -> IO ()
writePackages root packages = forM_ packages $ \(name, dependencies) -> do
  createDirectoryIfMissing True (root </> Text.unpack name </> "src")
  TextIO.writeFile (root </> Text.unpack name </> "pudu.toml") ("[package]\nname = \"" <> name <> "\"\nversion = \"1.0.0\"\n\n" <> pathsTo dependencies)

pathsTo :: [Text] -> Text
pathsTo dependencies = "[dependencies]\n" <> Text.concat [d <> " = { path = \"../" <> d <> "\" }\n" | d <- dependencies]

testSharedPath :: IO Property
testSharedPath = withSystemTempDirectory "pudu-paths" $ \root -> do
  let layer :: Int -> Text
      layer n = "layer" <> Text.pack (show n)
      depth = 24
  writePackages root [(layer n, [layer m | m <- [n + 1, n + 2], m <= depth]) | n <- [0 .. depth]]
  outcome <- timeout 10000000 (installIn defaultOptions (root </> "app") ("[package]\nname = \"app\"\n\n" <> pathsTo [layer 0, layer 1]) emptyLock)
  pure $ case outcome of
    Nothing -> counterexample "a shared directory was read again for each path to it" (property False)
    Just result -> fmap (length . outcomeRoots) result === Right (depth + 1)

testPathCycle :: IO Property
testPathCycle = withSystemTempDirectory "pudu-cycle" $ \root -> do
  writePackages root [("left", ["right"]), ("right", ["left"])]
  outcome <- installIn defaultOptions (root </> "app") ("[package]\nname = \"app\"\n\n" <> pathsTo ["left"]) emptyLock
  pure (counterexample (show (() <$ outcome)) (leftWith "depend on one another" (() <$ outcome) && leftWith "left" (() <$ outcome) && leftWith "right" (() <$ outcome)))

testLineEndings :: IO Property
testLineEndings = withLibrary $ \library root -> do
  plain <- installIn defaultOptions (root </> "plain") (manifestFor library) emptyLock
  setEnv "PUDU_HOME" (root </> "elsewhere")
  forM_ converting (uncurry setEnv)
  converted <- installIn defaultOptions (root </> "converted") (manifestFor library) emptyLock
  forM_ converting (unsetEnv . fst)
  pure (counterexample (show (() <$ converted)) (fmap checksums converted === fmap checksums plain))
 where
  converting = [("GIT_CONFIG_COUNT", "1"), ("GIT_CONFIG_KEY_0", "core.autocrlf"), ("GIT_CONFIG_VALUE_0", "true")]

testDamagedClone :: IO Property
testDamagedClone = withLibrary $ \library root -> do
  first <- installIn defaultOptions (root </> "one") (manifestFor library) emptyLock
  cache <- cacheRoot
  clones <- filter (notElem '.') <$> listDirectory (cache </> "git")
  forM_ clones $ \clone -> removeDirectoryRecursive (cache </> "git" </> clone </> "objects")
  removeDirectoryRecursive (cache </> "trees")
  second <- installIn defaultOptions (root </> "two") (manifestFor library) emptyLock
  pure $ conjoin
    [ counterexample "a clone was damaged" (length clones === 1)
    , counterexample (show (() <$ second)) (fmap checksums second === fmap checksums first)
    ]

testSharedCache :: IO Property
testSharedCache = withLibrary $ \library root -> do
  outcomes <- forConcurrently installers [1 .. installers] $ \n ->
    installIn defaultOptions (root </> ("app" <> show n)) (manifestFor library) emptyLock
  pure (conjoin [counterexample (show (() <$ outcome)) (fmap outcomeInstalled outcome === Right 1) | outcome <- outcomes])
 where
  installers = 8 :: Int
