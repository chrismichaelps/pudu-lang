{-| @Test.Compiler.ProgramSpec — layered program compiler and evaluation test suite -}
module Pudu.Compiler.ProgramSpec
  ( programProperties
  ) where

import Pudu.Compiler.Program.AttributeSpec (testDeclaredAttributes)
import Pudu.Compiler.Program.LifecycleSpec (testLifecycleDeclarations)
import Pudu.Compiler.Program.EvalSpec (programEvaluationProperties, testLinkedNames)
import Pudu.Compiler.Program.ForeignSpec
  ( testForeignHandles
  , testForeignOwnershipStore
  , testForeignTeardownEnds
  )
import Pudu.Compiler.Program.CacheSpec
  ( testCacheCorruption
  , testCacheEquivalence
  , testCacheInvalidation
  , testFoldedConstants
  , testImportedConstants
  , testMisplacedEntries
  , testProductPublication
  )
import Pudu.Compiler.Program.GraphSpec
  ( testDiscoveryFailures
  , testGraphEdges
  , testImportFailures
  , testImportedMethods
  , testInterfaceEdges
  , testAliasedReexport
  , testPathDependencies
  , testResolutionContext
  , testIsolatedResolution
  , testSourceRootOnce
  , testInterfaceGraph
  )
import Pudu.Compiler.Program.LanguageSpec
  ( testBuiltinOwnerNames
  , testCapturedScope
  , testImportedDefaults
  , testConstantFunctionScope
  , testMultiIndex
  , testDestructuringBindings
  , testFunctionLiterals
  , testTraitDefaultSelf
  , testLanguageRefusals
  , testRangesAndSlices
  )
import Pudu.Compiler.Program.StdlibSpec (testResolutionFreshness, testStandardLibrary)
import Pudu.Compiler.Program.ReflectionSpec (reflectionProgramProperties)
import Pudu.Compiler.Program.ReuseSpec (reuseProperties)
import Pudu.Compiler.Program.TypeBoundarySpec
  ( testQualifiedTypeNames
  , testReplLoadContext
  , testTypeNamesAreNotValues
  )
import Pudu.Compiler.Program.KeptSpec (keptProperties)
import Pudu.Compiler.Program.ViewSpec (viewProperties)
import Test.QuickCheck (Property)

{-| Aggregated properties covering dependency graph discovery, interfaces,
    type boundaries, foreign crossings, and standard library evaluation. -}
programProperties :: [(String, IO Property)]
programProperties = reflectionProgramProperties <> reuseProperties <> viewProperties <> keptProperties <>
  [ ("program compilation resolves imported trait methods", testImportedMethods)
  , ("program compilation preserves module privacy and trait scope", testImportFailures)
  , ("program discovery diagnoses missing and mismatched modules", testDiscoveryFailures)
  , ("program graphs preserve nominal identity and signature cycles", testGraphEdges)
  , ("program interfaces preserve ABI identity defaults and ambiguity", testInterfaceEdges)
  , ("a project reaches the code its manifest declares", testPathDependencies)
  , ("resolution setup is once per fresh invocation", testResolutionContext)
  , ("bundled resolution preserves isolated module ownership", testIsolatedResolution)
  , ("a project's source root is searched once from src and reached from test", testSourceRootOnce)
  , ("interface facts are prepared once per module graph", testInterfaceGraph)
  , ("stored products compile and run exactly as source does", testCacheEquivalence)
  , ("compiler publication bounds executable products and retains analysis", testProductPublication)
  , ("stored products are never reused for changed input", testCacheInvalidation)
  , ("damaged stored products fall back and are replaced", testCacheCorruption)
  , ("a stored product under another name is compiled again", testMisplacedEntries)
  , ("folded constants are bound at link instead of evaluated again", testFoldedConstants)
  , ("imported constants fold with their checked module scopes", testImportedConstants)
  , ("a type re-exported under its own name stays one type", testAliasedReexport)
  , ("REPL loads retain the program interface context", testReplLoadContext)
  , ("the standard library resolves from the distribution", testStandardLibrary)
  , ("standard-library roots refresh between invocations", testResolutionFreshness)
  , ("a function literal is a value wherever a value goes", testFunctionLiterals)
  , ("a trait default selects its implementing type through Self", testTraitDefaultSelf)
  , ("a range counts rather than building what it counts", testRangesAndSlices)
  , ("a binding takes a record, a tuple, and a sequence apart", testDestructuringBindings)
  , ("a function literal keeps reaching what it mentions", testCapturedScope)
  , ("a type named like a built-in keeps its methods apart from the built-in's", testBuiltinOwnerNames)
  , ("an implementation inherits the defaults of a trait it imports", testImportedDefaults)
  , ("a function held in an imported constant runs in its declaring module", testConstantFunctionScope)
  , ("indexing takes any number of indices through Std.Index", testMultiIndex)
  , ("ranges, slices, and destructuring refuse what they cannot mean", testLanguageRefusals)
  , ("linking publishes what a module declared, not what it imported", testLinkedNames)
  , ("a module cannot lend its name to a type it does not declare", testQualifiedTypeNames)
  , ("a type-only name cannot masquerade as a runtime value", testTypeNamesAreNotValues)
  , ("opaque handles cross a real C++ boundary with one release", testForeignHandles)
  , ("foreign ownership serializes release and call use", testForeignOwnershipStore)
  , ("foreign teardown ends even while a native call is inside", testForeignTeardownEnds)
  , ("every attribute names a declaration of its kinds", testDeclaredAttributes)
  , ("lifecycle attributes describe the exported api consistently", testLifecycleDeclarations)
  ]
  <> programEvaluationProperties
