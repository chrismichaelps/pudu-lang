{-| @Test.Compiler.Program.GraphSpec — dependency graph, discovery, and interface tests -}
module Pudu.Compiler.Program.GraphSpec
  ( graphProperties
  , testAliasedReexport
  , testDiscoveryFailures
  , testGraphEdges
  , testImportFailures
  , testImportedMethods
  , testInterfaceEdges
  , testInterfaceGraph
  , testPathDependencies
  , testResolutionContext
  , testIsolatedResolution
  , testSourceRootOnce
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Compiler.Library
  ( ResolutionMetrics (..)
  , newResolutionContext
  , isolatedResolutionContext
  , resolutionDiagnostics
  , resolutionMetrics
  , resolutionSearchRoots
  )
import Pudu.Compiler (CompileContext (..))
import Pudu.Compiler.Program
  ( ProgramResult (..)
  , compileProgram
  , compileBundledProgram
  )
import Pudu.Compiler.Cache (disabledCache)
import Pudu.Compiler.Program.Common (codes, runEntry)
import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText, diagnosticMessage)
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText)
import Pudu.Type.Interface.Graph (graphInterfaces, graphOrder)
import qualified Data.List as List
import qualified Data.Map.Strict as Map
import System.Directory (createDirectoryIfMissing)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

graphProperties :: [(String, IO Property)]
graphProperties =
  [ ("program compilation resolves imported trait methods", testImportedMethods)
  , ("program compilation preserves module privacy and trait scope", testImportFailures)
  , ("program discovery diagnoses missing and mismatched modules", testDiscoveryFailures)
  , ("program graphs preserve nominal identity and signature cycles", testGraphEdges)
  , ("program interfaces preserve ABI identity defaults and ambiguity", testInterfaceEdges)
  , ("type-only modules diagnose missing constructor exports", testTypeOnlyModuleQualifiers)
  , ("a project reaches the code its manifest declares", testPathDependencies)
  , ("resolution setup is once per fresh invocation", testResolutionContext)
  , ("bundled resolution preserves isolated module ownership", testIsolatedResolution)
  , ("a project's source root is searched once from src and reached from test", testSourceRootOnce)
  , ("interface facts are prepared once per module graph", testInterfaceGraph)
  ]

testIsolatedResolution :: IO Property
testIsolatedResolution = withSystemTempDirectory "pudu-isolated" $ \root -> do
  let context = isolatedResolutionContext root
      entry = root </> "App" </> "Probe.pudu"
      standard = ModuleName ("Std" :| ["Env"])
      ordinary = ModuleName ("App" :| ["Other"])
  createDirectoryIfMissing True (root </> "App")
  TextIO.writeFile (root </> "pudu.toml") "not a valid manifest"
  TextIO.writeFile entry "module App.Probe\nimport Std.Env as Env\nfn main() -> Int { 0 }\n"
  missing <- compileBundledProgram disabledCache entry
  TextIO.writeFile entry "module App.Probe\nfn main() -> Int { 0 }\n"
  isolated <- compileBundledProgram disabledCache entry
  pure $ conjoin
    [ resolutionSearchRoots context standard === [root]
    , resolutionSearchRoots context ordinary === [root]
    , resolutionDiagnostics context === []
    , resolutionMetrics context === ResolutionMetrics 0 0 0 0 0
    , counterexample "a missing bundled import cannot use the installed library"
        (map (diagnosticCodeText . diagnosticCode) (programDiagnostics missing) === ["E2014"])
    , counterexample "an unrelated manifest cannot refuse the bundle"
        (programDiagnostics isolated === [])
    ]

testImportedMethods :: IO Property
testImportedMethods = do
  found <- codes "test-fixtures/program29/B.pudu"
  pure (found === [])

testImportFailures :: IO Property
testImportFailures = do
  hiddenTrait <- codes "test-fixtures/program29/C.pudu"
  privateName <- codes "test-fixtures/program29/D.pudu"
  pure $ conjoin
    [ counterexample "a method requires its trait import" (hiddenTrait === ["E3005"])
    , counterexample "private selections are rejected at the import" (privateName === ["E2013"])
    ]

testTypeOnlyModuleQualifiers :: IO Property
testTypeOnlyModuleQualifiers = withSystemTempDirectory "pudu-type-only-module" $ \root -> do
  let entry = root </> "Main.pudu"
      check linesOfSource = do
        TextIO.writeFile entry (Text.unlines ("module Main" : linesOfSource))
        compiled <- compileProgram entry
        pure [(diagnosticCodeText (diagnosticCode finding), diagnosticMessage finding)
             | finding <- programDiagnostics compiled]
  TextIO.writeFile (root </> "A.pudu") "module A\n/// A sum.\nexport type T = X | Y(Int) | Z{value: Int}\n"
  TextIO.writeFile (root </> "B.pudu") "module B\nimport A\n/// A type alias.\nexport type T = A.T\n"
  positional <- check
    [ "import A"
    , "import B"
    , "fn pick(t: B.T) -> Int {"
    , "  match t {"
    , "    case B.X => 1"
    , "    case B.Y(n) => n"
    , "    case A.Z{value} => value"
    , "  }"
    , "}"
    , "fn main() -> Int { pick(B.Y(4)) + pick(A.X) }"
    ]
  retained <- check
    [ "import B as Bridge"
    , "fn builder() -> fn(Int) -> Bridge.T { Bridge.Y }"
    ]
  named <- check
    [ "import B as Bridge"
    , "fn pick(t: Bridge.T) -> Int {"
    , "  if let Bridge.Z{value} = t { value } else { 0 }"
    , "}"
    ]
  pure $ conjoin
    [ positional === [("E3033", "B exports no X"), ("E3033", "B exports no Y"), ("E3033", "B exports no Y")]
    , retained === [("E3033", "Bridge exports no Y")]
    , named === [("E3033", "Bridge exports no Z")]
    ]

{-| A dependency named by path is how the second program written in the
    language shares a line with the first. Both spellings are checked because
    both appear: the bare path is what a person writes, and the table is what
    it has to become when a dependency needs to say anything else.

    The third case is the one that matters for a diagnostic: a dependency that
    is not on the machine must be reported at the import that wanted it, not
    passed over so the module goes missing somewhere else. -}
testPathDependencies :: IO Property
testPathDependencies = do
  bare <- codes "test-fixtures/dependency/app/src/Main.pudu"
  table <- codes "test-fixtures/dependency/tableform/src/Main.pudu"
  absent <- codes "test-fixtures/dependency/absent/src/Main.pudu"
  packages <- codes "test-fixtures/dependency/packages/web/src/Main.pudu"
  beside <- codes "test-fixtures/dependency/packages/prices/test/PricesTest.pudu"
  pure $ conjoin
    [ counterexample "a path dependency resolves" (bare === [])
    , counterexample "written as a table it resolves the same way" (table === [])
    , counterexample "a package is read from its source directory, and so are the packages it names, which may name one another"
        (packages === [])
    , counterexample "a test finds the modules of a package that has no source directory" (beside === [])
    , counterexample "a dependency that is not there is reported at the import"
        (absent === ["E2014"])
    ]

{-| One manifest snapshot serves every lookup in an invocation, while the next
    invocation sees changed project configuration. Duplicate dependency paths
    are removed before filesystem probing without changing their precedence. -}
testResolutionContext :: IO Property
testResolutionContext = withSystemTempDirectory "pudu-resolution" $ \root -> do
  let project = root </> "project"
      sourceRoot = project </> "src"
      firstDependency = root </> "first"
      secondDependency = root </> "second"
      manifestPath = project </> "pudu.toml"
      ordinaryModule = ModuleName ("Ordinary" :| [])
  mapM_ (createDirectoryIfMissing True) [sourceRoot, firstDependency, secondDependency]
  TextIO.writeFile manifestPath
    ( "[package]\nlanguage = \"not-a-constraint\"\n[dependencies]\n"
        <> "first = \"../first\"\nduplicate = \"../first\"\nmissing = \"../missing\"\n"
    )
  first <- newResolutionContext sourceRoot
  let firstMetrics = resolutionMetrics first
      firstRoots = resolutionSearchRoots first ordinaryModule
      firstCodes = map (diagnosticCodeText . diagnosticCode) (resolutionDiagnostics first)
  TextIO.writeFile manifestPath "[dependencies]\nsecond = \"../second\"\n"
  second <- newResolutionContext sourceRoot
  let secondMetrics = resolutionMetrics second
      secondRoots = resolutionSearchRoots second ordinaryModule
  TextIO.writeFile (sourceRoot </> "Main.pudu") "module Main\n\nimport A\nimport B\n"
  TextIO.writeFile (sourceRoot </> "A.pudu") "module A\n\nimport Missing\n"
  TextIO.writeFile (sourceRoot </> "B.pudu") "module B\n\nimport Missing\n"
  failed <- compileProgram (sourceRoot </> "Main.pudu")
  let failedCodes = map (diagnosticCodeText . diagnosticCode) (programDiagnostics failed)
  pure $ conjoin
    [ counterexample "one snapshot walks only src and its project directory"
        (resolutionManifestAncestorChecks firstMetrics === 2)
    , counterexample "one governing manifest is read once"
        (resolutionManifestReads firstMetrics === 1)
    , counterexample "duplicate dependency roots are probed once"
        (resolutionProjectRootProbes firstMetrics === 2)
    , counterexample "invalid language diagnostics use the same manifest snapshot"
        (firstCodes === ["E2090"])
    , counterexample "only existing first-snapshot dependencies are searched"
        (firstRoots === [sourceRoot, project </> ".." </> "first"])
    , counterexample "a later invocation reads the changed manifest"
        (secondRoots === [sourceRoot, project </> ".." </> "second"])
    , counterexample "the later snapshot still reads and probes once"
        ( (resolutionManifestReads secondMetrics, resolutionProjectRootProbes secondMetrics)
            === (1, 1)
        )
    , counterexample "pure lookup does not mutate setup counts"
        (resolutionMetrics first === firstMetrics)
    , counterexample "a memoized miss is still diagnosed at every importing span"
        (failedCodes === ["E2014", "E2014"])
    ]

{-| The manifest's source directory is searched after the compile's own root.
    A file already under it must not see it twice, whatever spelling a
    self dependency uses; a suite under test/ still reaches it first. -}
testSourceRootOnce :: IO Property
testSourceRootOnce = withSystemTempDirectory "pudu-source-root" $ \root -> do
  let project = root </> "project"
      sourceRoot = project </> "src"
      testRoot = project </> "test"
      external = root </> "external"
      ordinaryModule = ModuleName ("Ordinary" :| [])
  mapM_ (createDirectoryIfMissing True) [sourceRoot, testRoot, external]
  TextIO.writeFile (project </> "pudu.toml")
    ( "[package]\nname = \"project\"\nsource = \"src\"\n[dependencies]\n"
        <> "src = \"src\"\nslashed = \"./src/\"\nexternal = \"../external\"\n"
    )
  fromSource <- newResolutionContext sourceRoot
  fromSlashed <- newResolutionContext (sourceRoot <> "/")
  fromTest <- newResolutionContext testRoot
  TextIO.writeFile (project </> "pudu.toml") "[package]\nname = \"project\"\n"
  implicit <- newResolutionContext testRoot
  TextIO.writeFile (sourceRoot </> "Greeting.pudu") "module Greeting\n\nexport fn answer() -> Int { 42 }\n"
  TextIO.writeFile (sourceRoot </> "Main.pudu") "module Main\n\nimport Greeting as G\n\nfn main() -> Int { G.answer() }\n"
  TextIO.writeFile (testRoot </> "GreetingTest.pudu") "module GreetingTest\n\nimport Greeting as G\n\nfn main() -> Int { G.answer() - 42 }\n"
  sourceCompile <- compileProgram (sourceRoot </> "Main.pudu")
  testCompile <- compileProgram (testRoot </> "GreetingTest.pudu")
  let externalRoot = project </> ".." </> "external"
      compiled = map (diagnosticCodeText . diagnosticCode) . programDiagnostics
  pure $ conjoin
    [ counterexample "src is not repeated for a file under src"
        (resolutionSearchRoots fromSource ordinaryModule === [sourceRoot, externalRoot])
    , counterexample "a trailing separator names the same root"
        (resolutionSearchRoots fromSlashed ordinaryModule === [sourceRoot <> "/", externalRoot])
    , counterexample "test/ searches itself, then src once, then dependencies"
        (resolutionSearchRoots fromTest ordinaryModule === [testRoot, sourceRoot, externalRoot])
    , counterexample "the default source directory is implicit"
        (resolutionSearchRoots implicit ordinaryModule === [testRoot, sourceRoot])
    , counterexample "src compiles" (compiled sourceCompile === [])
    , counterexample "test imports a project module" (compiled testCompile === [])
    ]

{-| A type re-exported under the name it already has.

    An alias is recorded under its bare name as well as its qualified one, and
    that record carried from module to module: a module writing
    `type Stage = Other.Stage` left `Stage` in the alias table, and the module
    declaring the real `Stage` then read its own name through that entry and
    reported its own constructor as a different type than its own signature.

    Checked as a program that compiles rather than as a diagnostic, because
    what broke was a module disagreeing with itself — and the shape that broke
    it is the ordinary one of moving a type into its own module and leaving the
    old name pointing at it. -}
testAliasedReexport :: IO Property
testAliasedReexport = do
  layered <- codes "test-fixtures/typealias/Root.pudu"
  throughField <- codes "test-fixtures/aliasfield/Main.pudu"
  ran <- runEntry "test-fixtures/aliasfield/Main.pudu"
  pure $ conjoin
    [ counterexample
        "a type re-exported under its own name is still the type that declared it"
        (layered === [])
    , counterexample
        "an alias a record field names from a third module is what it stands for"
        (throughField === [])
    , counterexample "the record's alias fields hold text and a function" (ran === Just "43")
    ]

testDiscoveryFailures :: IO Property
testDiscoveryFailures = do
  missing <- codes "test-fixtures/program29/E.pudu"
  mismatch <- codes "test-fixtures/program29/Wrong.pudu"
  pure $ conjoin
    [ missing === ["E2014"]
    , mismatch === ["E2015"]
    ]

testGraphEdges :: IO Property
testGraphEdges = do
  collision <- codes "test-fixtures/program29/Collision.pudu"
  signatureCycle <- codes "test-fixtures/program29/CycleA.pudu"
  importedValue <- codes "test-fixtures/program29/Values.pudu"
  importedDefault <- codes "test-fixtures/program29/Default.pudu"
  transitive <- compileProgram "test-fixtures/program29/TransitiveRoot.pudu"
  ordered <- compileProgram "test-fixtures/program29/B.pudu"
  let transitiveCount = length (foldr (:) [] (programModules transitive))
      orderNames = map moduleNameText (programOrder ordered)
  pure $ conjoin
    [ counterexample "same basenames retain distinct nominal identities" (collision === [])
    , counterexample "signature cycles terminate and type-check" (signatureCycle === [])
    , counterexample "body-free function signatures cross modules" (importedValue === [])
    , counterexample "body-free interfaces retain default availability" (importedDefault === [])
    , counterexample "transitive discovery loads every dependency once" (transitiveCount === 3)
    , counterexample "dependencies precede consumers" (orderNames === ["A", "B"])
    ]

testInterfaceEdges :: IO Property
testInterfaceEdges = do
  privateCollision <- codes "test-fixtures/program29/HiddenCollision.pudu"
  ambiguity <- codes "test-fixtures/program29/AmbiguousRoot.pudu"
  mixedAmbiguity <- codes "test-fixtures/program29/MixedAmbiguity.pudu"
  foreignDefault <- codes "test-fixtures/program29/ForeignDefault.pudu"
  incomplete <- codes "test-fixtures/program29/Incomplete.pudu"
  incompleteConsumer <- codes "test-fixtures/program29/IncompleteRoot.pudu"
  unreadableRoot <- codes "test-fixtures/program29"
  pure $ conjoin
    [ counterexample "private identities behind public aliases stay distinct"
        (privateCollision === ["E3001"])
    , counterexample "two visible traits cannot overwrite concrete dispatch"
        (ambiguity === ["E3013"])
    , counterexample "a local provider cannot overwrite an imported provider"
        (mixedAmbiguity === ["E3013"])
    , counterexample "defaults cross a foreign-trait implementation boundary"
        (foreignDefault === [])
    , counterexample "body-free implementation methods require a complete ABI"
        (incomplete === ["E3010", "E3010"])
    , counterexample "an incomplete method is omitted from consumer inference"
        (incompleteConsumer === ["E3010", "E3010", "E3005"])
    , counterexample "an unreadable root is a structured loader failure"
        (unreadableRoot === ["E2014"])
    ]

{-| A module graph's interfaces are prepared once and shared by every module
    checked against them.

    Each consumer used to form every other interface's declarations for itself,
    so a mistake in one of them was reported once per module that imported it:
    three importers of `Lib` printed its one `E3030` three times. Formed once,
    the mistake is reported once, by the module that wrote it.

    The cycle is the case the shared preparation has to keep exact: `Wrap`
    imports the module being checked, so it forms its declarations without that
    module's names, as it did when each consumer prepared its own. -}
testInterfaceGraph :: IO Property
testInterfaceGraph = do
  repeated <- codes "test-fixtures/interfacegraph/Main.pudu"
  program <- compileProgram "test-fixtures/interfacegraph/Main.pudu"
  cycleCodes <- codes "test-fixtures/interfacegraph/Cycle.pudu"
  ran <- runEntry "test-fixtures/interfacegraph/Cycle.pudu"
  let graph = contextTypes (programContext program)
      order = map moduleNameText (graphOrder graph)
      position name = List.elemIndex name order
  pure $ conjoin
    [ counterexample "a dependency's mistake is reported once, not once per importer"
        (repeated === ["E3030"])
    , counterexample "the graph orders every interface exactly once"
        (List.sort order === List.sort (map moduleNameText (Map.keys (graphInterfaces graph))))
    , counterexample "every interface follows the interfaces it imports"
        ( conjoin
            [ counterexample (show (dependency, dependent))
                (((<) <$> position dependency <*> position dependent) === Just True)
            | (dependency, dependent) <- [("Lib", "Left"), ("Lib", "Right"), ("Left", "Main"), ("Right", "Main")]
            ]
        )
    , counterexample "records naming each other across a cycle check" (cycleCodes === [])
    , counterexample "and run with the fields each side declared" (ran === Just "23")
    ]
