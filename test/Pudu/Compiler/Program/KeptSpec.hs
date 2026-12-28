{-| @Test.Compiler.Program.KeptSpec — a root compiled again over kept imported modules -}
module Pudu.Compiler.Program.KeptSpec
  ( keptProperties
  ) where

import qualified Data.Map.Strict as Map
import Data.Maybe (isJust, isNothing)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import System.Directory (createDirectoryIfMissing)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

import Pudu.Compiler (CompileResult (..))
import Pudu.Compiler.Program
  ( ProgramResult (..)
  , compileProgramSourceKeeping
  , programDependencies
  , programIntegerKinds
  , rootCompileResult
  )
import Pudu.Compiler.Program.Kept (KeptProgram)
import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText)
import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Program (evaluateProgramEntry)
import Pudu.Eval.Render (renderValue)
import Pudu.Source (SourceName (..), newSource)

keptProperties :: [(String, IO Property)]
keptProperties =
  [ ("a root over kept modules answers what a fresh compile answers", testSameAnswers)
  , ("a changed imported module is read again", testChangedModules)
  , ("an implementation is judged against kept derived ones", testDerivedConflict)
  , ("an implementation the root derives leaves with it", testDerivedByRoot)
  , ("a program with an error in an imported module is not kept", testNotKept)
  , ("only the entry module may bind a name again", testRebindingStaysInRoot)
  ]

{-| Compile a root in a directory, answering its codes, what `main` gives, and
    what to keep. -}
compiled :: FilePath -> Maybe KeptProgram -> [Text] -> IO (([Text], Maybe Text), Maybe KeptProgram)
compiled root kept body = do
  source <- newSource (SourceName "<root>") (Text.unlines body)
  (program, next) <- compileProgramSourceKeeping Nothing kept Map.empty root source
  ran <- case rootCompileResult program >>= compileModule of
    Nothing -> pure Nothing
    Just parsed -> do
      outcome <- evaluateProgramEntry (programIntegerKinds program) (programDependencies program) "main" parsed
      pure (renderValue <$> outcomeValue outcome)
  pure ((map (diagnosticCodeText . diagnosticCode) (programDiagnostics program), ran), next)

{-| A directory holding the given modules. -}
withModules :: [(FilePath, [Text])] -> (FilePath -> IO a) -> IO a
withModules modules action = withSystemTempDirectory "pudu-kept" $ \root -> do
  createDirectoryIfMissing True root
  mapM_ (\(path, body) -> TextIO.writeFile (root </> path) (Text.unlines body)) modules
  action root

shapes :: [Text]
shapes =
  [ "module Shapes"
  , "export type Side = { long: Int }"
  , "export const UNIT: Int = 2 + 1"
  , "export template Pair[T] { { left: T, right: T } }"
  , "export fn area(side: Side) -> Int { side.long * side.long }"
  ]

testRebindingStaysInRoot :: IO Property
testRebindingStaysInRoot = withModules [("Twice.pudu", body "module Twice")] $ \root -> do
  source <- newSource (SourceName "<root>") (Text.unlines (body "module Root"))
  (alone, _) <- compileProgramSourceKeeping (Just "again") Nothing Map.empty root source
  importing <- newSource (SourceName "<root>") "module Root\nimport Twice\nfn main() -> Int { Twice.again() }\n"
  (imported, _) <- compileProgramSourceKeeping (Just "again") Nothing Map.empty root importing
  pure ((codes alone, codes imported) === ([], ["E2001"]))
 where
  codes = filter (Text.isPrefixOf "E") . map (diagnosticCodeText . diagnosticCode) . programDiagnostics
  body title = [title, "export fn again() -> Int {", "  let n = 1", "  let n = n + 1", "  n", "}"]

testSameAnswers :: IO Property
testSameAnswers = withModules [("Shapes.pudu", shapes)] $ \root -> do
  (_, kept) <- compiled root Nothing ["module Root", "import Shapes", "fn main() -> Int { 0 }"]
  checks <- mapM (sameAs root kept)
    [ ["module Root", "import Shapes", "fn main() -> Int { Shapes.area(Shapes.Side{long: Shapes.UNIT}) }"]
    , ["module Root", "import Shapes", "type Both = Shapes.Pair[Int]", "fn main() -> Int { Both{left: 1, right: 2}.right }"]
    , ["module Root", "import Shapes", "fn main() -> Int { Shapes.area(3) }"]
    , ["module Root", "import Shapes", "fn main() -> Int { Shapes.missing() }"]
    , ["module Root", "import Shapes", "const SUM: Int = Shapes.UNIT * 2", "fn main() -> Int { SUM }"]
    , [ "module Root", "import Shapes", "trait Named { fn name(self: &Self) -> Str }"
      , "impl Named for Shapes.Side { fn name(self: &Self) -> Str { \"side\" } }"
      , "fn main() -> Str { Shapes.Side{long: 1}.name() }" ]
    , ["module Root", "import Shapes as S", "fn main() -> Int { S.UNIT }"]
    , ["module Root", "fn main() -> Int { 4 }"]
    , ["module Root", "import Shapes", "import Std.Math as Math", "fn main() -> Int { Math.factorial(Shapes.UNIT) }"]
    ]
  pure (conjoin (counterexample "the first compile is kept" (property (isJust kept)) : checks))
 where
  sameAs root kept body = do
    (fresh, _) <- compiled root Nothing body
    (again, _) <- compiled root kept body
    pure (counterexample (Text.unpack (Text.unlines body)) (again === fresh))

testChangedModules :: IO Property
testChangedModules = withModules [("Shapes.pudu", shapes)] $ \root -> do
  let body = ["module Root", "import Shapes", "fn main() -> Int { Shapes.UNIT }"]
  (before, kept) <- compiled root Nothing body
  TextIO.writeFile (root </> "Shapes.pudu") "module Shapes\nexport const UNIT: Int = 7\n"
  (edited, next) <- compiled root kept body
  TextIO.writeFile (root </> "Shapes.pudu") "module Shapes\nimport Units\nexport const UNIT: Int = Units.ONE\n"
  TextIO.writeFile (root </> "Units.pudu") "module Units\nexport const ONE: Int = 1\n"
  (reaching, further) <- compiled root next body
  TextIO.writeFile (root </> "Units.pudu") "module Units\nexport const ONE: Int = 9\n"
  (beneath, _) <- compiled root further body
  pure $ conjoin
    [ counterexample "before" (before === ([], Just "3"))
    , counterexample "an edited module" (edited === ([], Just "7"))
    , counterexample "a module it starts importing" (reaching === ([], Just "1"))
    , counterexample "an edit in a module only another one imports" (beneath === ([], Just "9"))
    ]

testDerivedConflict :: IO Property
testDerivedConflict = withModules [("Held.pudu", held)] $ \root -> do
  (_, kept) <- compiled root Nothing ["module Root", "import Held", "fn main() -> Int { 0 }"]
  (fresh, _) <- compiled root Nothing conflicting
  (again, _) <- compiled root kept conflicting
  pure $ conjoin
    [ counterexample "the module is kept" (property (isJust kept))
    , counterexample "a fresh compile refuses the second implementation" (property (not (null (fst fresh))))
    , counterexample "and so does one over kept modules" (again === fresh)
    ]
 where
  held = ["module Held", "import Std.Json as Json", "export type Point = { x: Int } derives Json.Encode"]
  conflicting =
    [ "module Root", "import Held", "import Std.Json as Json"
    , "impl Json.Encode for Held.Point { fn encode(self: &Self) -> Json.Json { Json.Null } }"
    , "fn main() -> Int { 0 }" ]

testDerivedByRoot :: IO Property
testDerivedByRoot = withModules [] $ \root -> do
  let header = ["module Root", "import Std.Json as Json"]
      deriving' = header <> ["type P = { x: Int } derives Json.Encode"
        , "fn main() -> Json.Json { P{x: 4}.encode() }"]
      without = header <> ["type P = { x: Int }", "fn main() -> Json.Json { P{x: 4}.encode() }"]
      other = header <> ["type Q = { y: Int, z: Int } derives Json.Encode"
        , "fn main() -> Json.Json { Q{y: 1, z: 2}.encode() }"]
  (derived, first) <- compiled root Nothing deriving'
  (again, second) <- compiled root first deriving'
  (gone, third) <- compiled root second without
  (missing, _) <- compiled root Nothing without
  (changed, _) <- compiled root third other
  (fresh, _) <- compiled root Nothing other
  pure $ conjoin
    [ counterexample "it compiles" (fst derived === [])
    , counterexample "it is derived again" (again === derived)
    , counterexample "it is gone when the root no longer asks" (gone === missing)
    , counterexample "its absence is an error" (property (not (null (fst missing))))
    , counterexample "another type derives its own" (changed === fresh)
    ]

testNotKept :: IO Property
testNotKept = withModules [("Shapes.pudu", ["module Shapes", "export const UNIT: Int = \"a\""])] $ \root -> do
  let body = ["module Root", "import Shapes", "fn main() -> Int { Shapes.UNIT }"]
  ((broken, _), kept) <- compiled root Nothing body
  TextIO.writeFile (root </> "Shapes.pudu") "module Shapes\nexport const UNIT: Int = 5\n"
  (mended, _) <- compiled root kept body
  pure $ conjoin
    [ counterexample "the error is reported" (broken === ["E3001"])
    , counterexample "nothing is kept" (property (isNothing kept))
    , counterexample "the mended module is read" (mended === ([], Just "5"))
    ]
