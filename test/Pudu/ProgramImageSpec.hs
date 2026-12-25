{-| @Test.ProgramImageSpec — a program starts from its stored image only while everything it was made from is as it was. -}
module Pudu.ProgramImageSpec (programImageProperties) where

import Control.Monad (forM_, unless)
import Data.List (isPrefixOf)
import qualified Data.Map.Strict as Map
import Data.Maybe (isJust)
import Data.Text (Text)
import qualified Data.Text.IO as TextIO
import Pudu.Compiler (CompileContext (..), CompileResult (..))
import Pudu.Compiler.Cache (ProductCache, openCollectingCache, openProductCacheAt)
import Pudu.Compiler.Image (recordBundled, startBundled, startProgram)
import Pudu.Compiler.Program (ProgramResult (..), compileProgramCached)
import Pudu.Diagnostic (diagnosticMessage)
import Pudu.Type.Interface.Graph (emptyInterfaceGraph)
import System.Directory (createDirectoryIfMissing, doesDirectoryExist, listDirectory, removeFile)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

programImageProperties :: [(String, IO Property)]
programImageProperties =
  [ ("a second start answers the same program from its image", testSecondStart)
  , ("a program is compiled again when anything it was made from changes", testChanges)
  , ("a program with a diagnostic leaves no image", testReported)
  , ("programs deriving with one strategy keep an image each", testStrategies)
  , ("a bundle starts from the image kept with it", testBundled)
  ]

inProject :: (FilePath -> FilePath -> IO a) -> IO a
inProject use = withSystemTempDirectory "pudu-image" $ \root -> do
  mapM_ (createDirectoryIfMissing True . (root </>)) ["app", "src"]
  forM_ project $ \(path, contents) -> TextIO.writeFile (root </> path) contents
  use root (root </> "app" </> "Main.pudu")

project :: [(FilePath, Text)]
project =
  [ ("pudu.toml", "[package]\nname = \"sample\"\nversion = \"0.1.0\"\n")
  , ("app/Main.pudu", "module Main\nimport Near\nfn main() -> Int { Near.near() }\n")
  , ("src/Near.pudu", "module Near\nexport fn near() -> Int { 1 }\n")
  , ("src/Label.pudu", "module Label\nexport trait Label {fn label(self: &Self) -> Str}\nexport derive Label for T: Record {fn label(self: &T) -> Str = \"one\"}\n")
  , ("app/First.pudu", derivesWith "First")
  , ("app/Second.pudu", derivesWith "Second")
  ]

derivesWith :: Text -> Text
derivesWith name = "module " <> name <> "\nimport Label {Label}\ntype Held = {" <> "held: Int} derives Label\nfn main() -> Str { Held{held: 1}.label() }\n"

{-| An image is enough to run a program and carries no interfaces, so a program
    without them was not compiled. -}
fromImage :: ProgramResult -> Bool
fromImage program = contextTypes (programContext program) == emptyInterfaceGraph

settled :: ProgramResult -> (Int, Int, Bool)
settled program =
  ( length (programDiagnostics program)
  , Map.size (programModules program)
  , all (isJust . compileModule) (Map.elems (programModules program)) )

{-| What each module's literals became, in order. Positions of two starts are
    in two readings of one text, and so are not compared. -}
literalKinds :: ProgramResult -> [[Text]]
literalKinds = map (Map.elems . compileIntegerKinds) . Map.elems . programModules

start :: FilePath -> FilePath -> IO ProgramResult
start root entry = opened root >>= \cache -> startProgram cache entry

opened :: FilePath -> IO ProductCache
opened root = openProductCacheAt (root </> "cache")

testSecondStart :: IO Property
testSecondStart = inProject $ \root entry -> do
  first <- start root entry
  second <- start root entry
  pure $ conjoin
    [ counterexample "the first start compiles" (fromImage first === False)
    , counterexample "the second does not" (fromImage second === True)
    , settled second === settled first
    , programRoot second === programRoot first
    , literalKinds second === literalKinds first
    ]

testChanges :: IO Property
testChanges = conjoin <$> mapM changed
  [ ("the entry", \root -> TextIO.writeFile (root </> "app/Main.pudu") "module Main\nimport Near\nfn main() -> Int { Near.near() + 1 }\n")
  , ("a module it imports", \root -> TextIO.writeFile (root </> "src/Near.pudu") "module Near\nexport fn near() -> Int { 2 }\n")
  , ("a module now found earlier", \root -> TextIO.writeFile (root </> "app/Near.pudu") "module Near\nexport fn near() -> Int { 3 }\n")
  , ("the manifest", \root -> TextIO.writeFile (root </> "pudu.toml") "[package]\nname = \"sample\"\nversion = \"0.2.0\"\n")
  , ("a missing product", \root -> removeChecked (root </> "cache"))
  ]
 where
  changed :: (String, FilePath -> IO ()) -> IO Property
  changed (label, change) = inProject $ \root entry -> do
    _ <- start root entry
    change root
    after <- start root entry
    again <- start root entry
    pure $ conjoin
      [ counterexample (label <> " compiles again") (fromImage after === False)
      , counterexample (label <> " then settles") (fromImage again === True)
      , settled after === (0, 2, True)
      ]

{-| Remove every stored product and leave the images, which are the entries
    named as verdicts are. -}
removeChecked :: FilePath -> IO ()
removeChecked directory = do
  names <- listDirectory directory
  forM_ names $ \name -> do
    let path = directory </> name
    nested <- doesDirectoryExist path
    if nested then removeChecked path else unless ("verdict-" `isPrefixOf` name) (removeFile path)

testReported :: IO Property
testReported = inProject $ \root entry -> do
  TextIO.writeFile entry "module Main\nimport Near\nfn main() -> Str { Near.near() }\n"
  first <- start root entry
  second <- start root entry
  pure $ conjoin
    [ counterexample "the program is refused" (null (programDiagnostics first) === False)
    , fromImage second === False
    , map diagnosticMessage (programDiagnostics second) === map diagnosticMessage (programDiagnostics first)
    ]

testStrategies :: IO Property
testStrategies = inProject $ \root _ -> do
  let entries = [root </> "app" </> name | name <- ["First.pudu", "Second.pudu"]]
  first <- mapM (start root) entries
  second <- mapM (start root) entries
  pure $ conjoin
    [ map (length . programDiagnostics) first === [0, 0]
    , map fromImage second === [True, True]
    , map settled second === map settled first
    , map literalKinds second === map literalKinds first
    ]

testBundled :: IO Property
testBundled = inProject $ \_ entry -> do
  cache <- openCollectingCache Map.empty
  program <- compileProgramCached cache entry
  recordBundled cache program
  {-| A bundle's modules all stand beside its entry. -}
  withSystemTempDirectory "pudu-bundle" $ \bundle -> do
    forM_ [("app/Main.pudu", "Main.pudu"), ("src/Near.pudu", "Near.pudu")] $ \(held, name) ->
      mapM_ (TextIO.writeFile (bundle </> name)) (lookup held project)
    started <- startBundled cache (bundle </> "Main.pudu")
    pure $ conjoin [fromImage started === True, settled started === (0, 2, True)]
