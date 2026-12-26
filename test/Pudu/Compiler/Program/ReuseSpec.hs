{-| @Test.Compiler.Program.ReuseSpec — which stored checks a different program reuses -}
module Pudu.Compiler.Program.ReuseSpec (reuseProperties) where

import Control.Monad (forM_)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Compiler.Cache (openProductCacheAt)
import Pudu.Compiler.Program (ProgramResult (..), compileProgram, compileProgramCached)
import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText)
import System.Directory (createDirectoryIfMissing, listDirectory)
import System.FilePath (takeDirectory, (</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

reuseProperties :: [(String, IO Property)]
reuseProperties =
  [ ("a different program reuses the checks of the modules it shares", sharedModules)
  , ("a module that names what another mentions is seen by its check", mentionedNames)
  , ("an edited module is checked again only where it is seen", editedModule)
  , ("changed lifecycle settings check a program again", changedSettings)
  ]

type Files = [(FilePath, Text)]

{-| Compile each version of a project in turn through one cache, and answer how
    many products each stored and whether it said what an uncached compile
    says. -}
versions :: [Files] -> IO [(Int, [Text], [Text])]
versions projects = withSystemTempDirectory "pudu-reuse" $ \root -> do
  let project = root </> "project"
      stored = do
        found <- listDirectory (root </> "cache")
        sum <$> mapM (fmap length . listDirectory . ((root </> "cache") </>)) found
      one files = do
        forM_ files $ \(path, text) -> do
          createDirectoryIfMissing True (takeDirectory (project </> path))
          TextIO.writeFile (project </> path) text
        cache <- openProductCacheAt (root </> "cache")
        before <- stored
        reused <- compileProgramCached cache (project </> "Main.pudu")
        after <- stored
        fresh <- compileProgram (project </> "Main.pudu")
        pure (after - before, codes reused, codes fresh)
  mapM one projects
 where
  codes = map (diagnosticCodeText . diagnosticCode) . programDiagnostics

shape, area :: (FilePath, Text)
shape = ("Shape.pudu", "module Shape\n\nexport type Shape = Circle(Int) | Square(Int)\n\nexport fn unit() -> Shape { Circle(1) }\n")
area = ("Area.pudu", "module Area\n\nimport Shape {Shape}\nimport Shape as S\n\nexport fn area(value: &Shape) -> Int {\n  match value {\n    case S.Circle(radius) => 3 * radius * radius\n    case S.Square(side) => side * side\n  }\n}\n")

mainWith :: Text -> (FilePath, Text)
mainWith body = ("Main.pudu", "module Main\n\nimport Area\nimport Shape as S\n" <> body)

clean :: [(Int, [Text], [Text])] -> Property
clean runs = conjoin [counterexample (show reported) (reported === fresh) | (_, reported, fresh) <- runs]

counts :: [(Int, [Text], [Text])] -> [Int]
counts = map (\(stored, _, _) -> stored)

{-| Each version stores a parse and a check for `Main` and nothing for the two
    modules it shares with the version before. -}
sharedModules :: IO Property
sharedModules = do
  runs <- versions
    [ [shape, area, mainWith "\nfn main() -> Int { Area.area(&S.unit()) }\n"]
    , [mainWith "\nexport type Point = { x: Int }\n\nfn main() -> Int { Area.area(&S.unit()) + Point{x: 2}.x }\n"]
    , [mainWith "\nexport trait Named { fn named(self: &Self) -> Str }\n\nexport type Tag = { of: Int }\n\nimpl Named for Tag { fn named(self: &Self) -> Str { \"tag\" } }\n\nfn main() -> Int { Area.area(&S.unit()) }\n"]
    ]
  pure (conjoin [clean runs, counts runs === [6, 2, 2]])

{-| `Main` introduces a variant `Area` spells, so what the bare name means is
    decided by both and `Area` is checked again. `Shape` spells it as well. -}
mentionedNames :: IO Property
mentionedNames = do
  runs <- versions
    [ [shape, area, mainWith "\nfn main() -> Int { Area.area(&S.unit()) }\n"]
    , [mainWith "\nexport type Ring = Circle(Str) | Open\n\nfn main() -> Int { Area.area(&S.unit()) }\n"]
    ]
  pure (conjoin [clean runs, counts runs === [6, 4]])

{-| A new exported signature re-checks its importer; a module beside them that
    sees neither is left alone. -}
editedModule :: IO Property
editedModule = do
  let beside = ("Beside.pudu", "module Beside\n\nexport fn twice(n: Int) -> Int { n * 2 }\n")
      entry = mainWith "import Beside\n\nfn main() -> Int { Beside.twice(Area.area(&S.unit())) }\n"
      grown = (fst shape, snd shape <> "\nexport fn corners(count: Int) -> Int { count }\n")
      broken = (fst shape, Text.replace "Circle(Int)" "Circle(Str)" (snd shape))
  runs <- versions [[shape, area, beside, entry], [grown], [broken]]
  pure $ conjoin
    [ clean runs
    , take 2 (counts runs) === [8, 4]
    , counterexample "a payload the importer cannot use is reported" (map (\(_, reported, _) -> null reported) runs === [True, True, False])
    ]

{-| A manifest setting that turns a silent program into one with a diagnostic
    is not answered from a check made before it. -}
changedSettings :: IO Property
changedSettings = do
  let manifest extra = ("pudu.toml", "[package]\nname = \"reuse\"\nversion = \"0.1.0\"\n" <> extra)
      entry = ("Main.pudu", "module Main\n\nexport fn answer() -> Int { 1 }\n\nfn main() -> Int { answer() }\n")
  runs <- versions [[manifest "", entry], [manifest "\n[api]\nsince = \"required\"\n"]]
  pure (conjoin [clean runs, map (\(_, reported, _) -> reported) runs === [[], ["W3007"]]])
