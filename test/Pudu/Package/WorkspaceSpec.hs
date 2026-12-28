{-| @Test.Pudu.Package.WorkspaceSpec — several packages in one repository -}
module Pudu.Package.WorkspaceSpec
  ( packageWorkspaceProperties
  ) where

import Control.Monad (forM_)
import qualified Data.ByteString as ByteString
import Data.List (sort)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Compiler.Manifest (Dependency (..), DependencySource (..), Manifest (..), NativePluginConfig (..), WorkspaceTable (..), collectNativePlugins, parseManifest)
import Pudu.Package.GitHubIndex (lockedPlace, releaseSource)
import Pudu.Package.Identity (InstallSpec (..), PackageId (..), defaultRoot, installDirectory, parseInstallSpec, parsePackageId, renderPackageId)
import Pudu.Package.Install (Outcome (..), defaultOptions, synchronise)
import Pudu.Package.Lock (emptyLock)
import Pudu.Package.ProjectFile (readProjectFile)
import Pudu.Package.Solve (noRegistry)
import Pudu.Package.Workspace (Workspace (..), WorkspacePackage (..), holdsDirectory, memberDirectories, workspacePackagesOf)
import System.Directory (createDirectoryIfMissing)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import System.Timeout (timeout)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

packageWorkspaceProperties :: [(String, IO Property)]
packageWorkspaceProperties =
  [ ("a package in a directory of a repository has its own name and place", pure testNames)
  , ("a package manifest lists a workspace and names directories of repositories", pure testManifest)
  , ("a manifest that is not UTF-8 is refused by name", testEncoding)
  , ("a package's directory follows from its name", pure testDirectories)
  , ("a package workspace that is not well formed is refused by name", testRefusals)
  , ("a package brings the native parts of what it depends on and no others", testNative)
  , ("a package workspace of many packages is installed at once", testMany)
  ]

testEncoding :: IO Property
testEncoding = withSystemTempDirectory "pudu-manifest" $ \root -> do
  let path = root </> "pudu.toml"
  ByteString.writeFile path (ByteString.pack [0x6E, 0x61, 0xFF, 0x0A])
  wrong <- readProjectFile path
  ByteString.writeFile path (ByteString.pack [0x23, 0x20, 0xC3, 0xA9, 0x0A])
  right <- readProjectFile path
  missing <- readProjectFile (root </> "none.toml")
  pure $ conjoin
    [ wrong === Left (Text.pack path <> " is not UTF-8 text")
    , right === Right "# \233\n"
    , counterexample "a missing file is an answer" (either (const True) (const False) missing)
    ]

testNames :: Property
testNames = conjoin
  [ parsePackageId "@alice/kit/money" === Right money
  , renderPackageId money === "@alice/kit/money"
  , defaultRoot money === "Money"
  , installDirectory "app" money === "app" </> "deps" </> "@alice" </> "kit+money"
  , refused (parsePackageId "@alice/kit/money/more")
  , refused (parsePackageId "@std/kit/money")
  , refused (parsePackageId "@alice/kit/Money")
  , parseInstallSpec "@alice/kit/money@^1.2" === Right (SpecRegistry money (Just "^1.2"))
  , parseInstallSpec "https://example.org/kit.git#v1:packages/money" === Right (SpecGit "https://example.org/kit.git" (Just "v1") "packages/money")
  , parseInstallSpec "https://example.org/kit.git#:packages/money" === Right (SpecGit "https://example.org/kit.git" Nothing "packages/money")
  , refused (parseInstallSpec "https://example.org/kit.git#v1:../money")
  , lockedPlace (releaseSource "https://example.org/kit" "packages/money" "3b1e") === Just ("3b1e", "packages/money")
  , lockedPlace (releaseSource "https://example.org/kit" "" "3b1e") === Just ("3b1e", "")
  , lockedPlace "github+https://example.org/kit?dir=../up#3b1e" === Nothing
  ]
 where
  money = Member "alice" "kit" "money"
  refused :: Either Text a -> Property
  refused = property . either (const True) (const False)

testManifest :: Property
testManifest = conjoin
  [ manifestWorkspace (parseManifest "[workspace]\npackages = [\n  \"libs/*\", # all\n  \"tool\",\n]\nexclude = [\"libs/old\"]\n[package]\nname = \"top\"\n")
      === Just (WorkspaceTable ["libs/*", "tool"] ["libs/old"])
  , manifestName (parseManifest "[workspace]\npackages = [\n  \"libs/*\"\n]\n[package]\nname = \"top\"\n") === Just "top"
  , manifestWorkspace (parseManifest "[package]\nname = \"a\"\n") === Nothing
  , source "{ git = \"u\", rev = \"v1\", dir = \"packages/money\" }" === [GitSource "u" (Just "v1") "packages/money"]
  , source "{ git = \"u\" }" === [GitSource "u" Nothing ""]
  , counterexample "a key that is not known" (unreadable "{ git = \"u\", subdir = \"x\" }")
  , counterexample "a directory outside" (unreadable "{ git = \"u\", dir = \"../x\" }")
  , counterexample "a path and a repository" (unreadable "{ git = \"u\", path = \"../x\" }")
  ]
 where
  source written = map dependencySource (manifestDependencies (parseManifest ("[dependencies]\nmoney = " <> written <> "\n")))
  unreadable written = case source written of
    [UnreadableSource _] -> True
    _ -> False

testDirectories :: Property
testDirectories = conjoin
  [ memberDirectories top "money" === ["packages/money"]
  , memberDirectories top "seed" === ["packages/seed", "tools/seed"]
  , memberDirectories top "old" === []
  , holdsDirectory top "packages/money" === True
  , holdsDirectory top "packages/money/inner" === False
  , holdsDirectory top "packages" === False
  , holdsDirectory top "packages/old" === False
  ]
 where
  top = parseManifest "[workspace]\npackages = [\"packages/*\", \"./tools/seed/\"]\nexclude = [\"packages/old\"]\n"

testRefusals :: IO Property
testRefusals = conjoin <$> mapM refusal
  [ ("no name", ["packages/*"], [("packages/a", "[package]\n")], "gives no name")
  , ("a name that is not the directory's", ["packages/*"], [("packages/a", named "@o/r/b")], "must be called b")
  , ("the name of the top", ["packages/*"], [("packages/a", named "@o/r")], "@o/r/a")
  , ("a workspace inside", ["packages/*"], [("packages/a", named "a" <> "[workspace]\n")], "may not hold another")
  , ("one name twice", ["x/*", "y/*"], [("x/a", named "a"), ("y/a", named "a")], "two packages")
  , ("two repositories", ["packages/*"], [("packages/a", named "@o/r/a"), ("packages/b", named "@o/s/b")], "one repository")
  , ("a directory outside", ["../a"], [], "not a directory inside")
  , ("a star before the end", ["*/a"], [], "not a directory inside")
  , ("a directory that is not there", ["a"], [], "has no pudu.toml")
  ]
 where
  named name = "[package]\nname = \"" <> name <> "\"\n"
  refusal :: (String, [Text], [(FilePath, Text)], Text) -> IO Property
  refusal (label, entries, packages, said) = withSystemTempDirectory "pudu-workspace" $ \root -> do
    forM_ packages (\(place, text) -> put (root </> place) text)
    let top = parseManifest ("[workspace]\npackages = [" <> Text.intercalate ", " ["\"" <> e <> "\"" | e <- entries] <> "]\n")
    answered <- workspacePackagesOf (Workspace root top)
    pure . counterexample label $ case answered of
      Left problem -> counterexample (Text.unpack problem) (said `Text.isInfixOf` problem)
      Right found -> counterexample (show (map (renderPackageId . packageId) found)) False

testNative :: IO Property
testNative = withSystemTempDirectory "pudu-native" $ \root -> do
  let package name rest = put (root </> "p" </> Text.unpack name) ("[package]\nname = \"@o/r/" <> name <> "\"\nversion = \"1.0.0\"\n\n" <> rest)
      framework name = "[native.ios]\nframeworks = [\"" <> name <> "\"]\n"
  put root "[workspace]\npackages = [\"p/*\"]\n"
  package "app" "[dependencies]\n\"@o/r/near\" = \"^1.0\"\n"
  package "near" ("[dependencies]\nfar = { path = \"../far\" }\n\n" <> framework "Near")
  package "far" (framework "Far")
  package "other" (framework "Other")
  found <- collectNativePlugins (root </> "p" </> "app")
  pure (sort (nativeIosFrameworks found) === ["Far", "Near"])

{-| Each package needs the four before it, so the paths through the graph far
    outnumber its packages. -}
testMany :: IO Property
testMany = withSystemTempDirectory "pudu-many" $ \root -> do
  put root "[workspace]\npackages = [\"p/*\"]\n"
  forM_ [0 .. many - 1] $ \index -> do
    let needs = Text.concat ["\"@o/r/p" <> shown near <> "\" = \"^1.0\"\n" | near <- [max 0 (index - 4) .. index - 1]]
    put (root </> "p" </> ("p" <> show index)) ("[package]\nname = \"@o/r/p" <> shown index <> "\"\nversion = \"1.0.0\"\n\n[dependencies]\n" <> needs)
  let last' = root </> "p" </> ("p" <> show (many - 1))
  text <- TextIO.readFile (last' </> "pudu.toml")
  answered <- timeout 30000000 (synchronise noRegistry defaultOptions last' text emptyLock)
  pure $ case answered of
    Nothing -> counterexample "the install did not finish" False
    Just (Left problem) -> counterexample (Text.unpack problem) False
    Just (Right outcome) -> length (outcomeVersions outcome) === many
 where
  many = 300 :: Int
  shown = Text.pack . show

put :: FilePath -> Text -> IO ()
put directory text = do
  createDirectoryIfMissing True directory
  TextIO.writeFile (directory </> "pudu.toml") text
