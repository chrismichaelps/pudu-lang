{-| @Test.Backend.NativeSpec — native execution held to the tree interpreter,
    byte for byte.

    For each conformance program this runs the program in-process through the
    evaluator and as a real compiled executable through [[Pudu.Backend.Toolchain]],
    and compares standard output, rendered diagnostic text, and exit status.
    This is the test that makes "the interpreter is the semantic oracle" a
    checked fact rather than a design intention. When no C compiler is found
    the execution checks are skipped with an explicit note; they are never
    silently passed.
-}
module Pudu.Backend.NativeSpec (backendNativeProperties) where

import Control.Exception (IOException, bracket, finally, try)
import qualified Data.ByteString as ByteString
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Backend.ClosurePrograms (closureSuccessPrograms, closureRefusalPrograms)
import Pudu.Backend.OutputCallablePrograms (outputCallableSuccessPrograms, outputCallableRefusalPrograms)
import Pudu.Backend.NamedCallablePrograms (namedCallableSuccessPrograms, namedCallableRefusalPrograms)
import Pudu.Backend.ExpressionBodyPrograms (expressionBodySuccessPrograms, expressionBodyRefusalPrograms)
import Pudu.Backend.OutputPrograms (outputSuccessPrograms, outputStreamPrograms, outputFailurePrograms, outputRefusalPrograms)
import Pudu.Backend.BytesPrograms (bytesSuccessPrograms, bytesRefusalPrograms)
import Pudu.Backend.ControlPrograms (controlSuccessPrograms, controlRefusalPrograms)
import Pudu.Backend.Emit (emitProgram)
import Pudu.Compiler.Frame (lowerFrames)
import Pudu.Backend.FloatPrograms (floatSuccessPrograms, floatRefusalPrograms)
import Pudu.Backend.IntegerPrograms (integerSuccessPrograms, integerRefusalPrograms)
import Pudu.Backend.TextMethodPrograms (textMethodSuccessPrograms, textMethodRefusalPrograms)
import Pudu.Backend.TextViewPrograms (textViewSuccessPrograms, textViewRefusalPrograms, textViewFacadePrograms)
import Pudu.Backend.BigIntPrograms (bigIntSuccessPrograms, bigIntRefusalPrograms)
import Pudu.Backend.DecimalPrograms (decimalSuccessPrograms, decimalRefusalPrograms)
import Pudu.Backend.WordMapPrograms (wordMapSuccessPrograms, wordMapRefusalPrograms)
import Pudu.Backend.StorePrograms (storeSuccessPrograms, storeModulePrograms, storeRefusalPrograms)
import Pudu.Backend.ForeignPrograms (callbackCaller, wideCallbackCaller, optionalHandleLibrary, optionalHandlePrograms, foreignCallbackPrograms, wideCallbackPrograms, foreignCrossingLibrary, foreignCrossingPrograms, objectiveCPrograms, objectiveCRefusalPrograms, foreignSuccessPrograms, foreignRefusalPrograms)
import Pudu.Backend.KernelPrograms (kernelSuccessPrograms, kernelLibraryPrograms, kernelRefusalPrograms)
import Pudu.Backend.DropPrograms (dropStopPrograms, dropSuccessPrograms)
import Pudu.Backend.AbstractionPrograms (abstractionSuccessPrograms, abstractionRefusalPrograms)
import Pudu.Backend.ShapePrograms (shapeFailurePrograms)
import Pudu.Backend.HostPrograms (hostFailurePrograms, hostLibraryPrograms, hostSuccessPrograms, hostRefusalPrograms)
import Pudu.Backend.HostServicePrograms (hostServicePrograms, standardInputPrograms)
import Pudu.Backend.CryptoPrograms (cryptoSuccessPrograms)
import Pudu.Backend.CharPrograms (charSuccessPrograms, charRefusalPrograms)
import Pudu.Backend.TuplePrograms (tupleSuccessPrograms, tupleRefusalPrograms)
import Pudu.Backend.RecordPrograms (recordSuccessPrograms, recordRefusalPrograms)
import Pudu.Backend.SumPrograms (sumSuccessPrograms, sumRefusalPrograms)
import Pudu.Backend.LedgerAuditPrograms (ledgerAuditPrograms, ledgerAuditRefusals)
import Pudu.Backend.ModulePrograms (modulePrograms, moduleRefusalPrograms, constantPrograms, constantModulePrograms, constantRefusalPrograms)
import Pudu.Backend.TextPrograms (textSuccessPrograms, textRefusalPrograms)
import Pudu.Backend.FunctionPrograms (functionSuccessPrograms, functionRefusalPrograms)
import Pudu.Backend.Toolchain
  ( ToolchainFailure (..)
  , ToolchainRequest (..)
  , compileNative
  )
import Pudu.Compiler (CompileResult (..))
import Pudu.Compiler.Lower (LowerResult (..), lowerProgram, programNativeModules)
import Pudu.Compiler.Program
  ( ProgramResult
  , compileProgram
  , programDependencies
  , programDiagnostics
  , programFolded
  , programIntegerKinds
  , programSources
  , rootCompileResult
  )
import Pudu.Diagnostic
  ( Diagnostic
  , diagnosticCode
  , diagnosticCodeText
  , diagnosticMessage
  , diagnosticSpan
  , hasErrors
  )
import qualified Pudu.Diagnostic.Native as Native
import Pudu.Diagnostic.Render
  ( RenderStyle (..)
  , defaultRenderConfig
  , renderDiagnosticsWith
  )
import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Program (evaluateProgramEntryFolded)
import Pudu.Eval.Render (renderValue)
import Pudu.Eval.Value (Value (..))
import Pudu.Source
  ( Source
  , SourceName (SourceName)
  , emptySpan
  , newSource
  , sourceName
  , spanSource
  , unSourceName
  )
import Pudu.Version (versionText)
import GHC.IO.Handle (hDuplicate, hDuplicateTo)
import System.Directory
  ( findExecutable
  , getPermissions
  , removeFile
  , setOwnerExecutable
  , setPermissions
  )
import System.Environment (lookupEnv, setEnv, unsetEnv)
import System.Exit (ExitCode (..))
import System.FilePath ((</>))
import System.Info (os)
import System.IO (Handle, IOMode (ReadMode), hClose, hFlush, hGetEncoding, hSetBinaryMode, hSetEncoding, openTempFile, stderr, stdin, stdout, utf8, withFile)
import System.IO.Temp (withSystemTempDirectory)
import System.Process (readProcessWithExitCode)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

backendNativeProperties :: [(String, IO Property)]
backendNativeProperties =
  [ ("native execution matches the interpreter on success programs", testSuccessConformance) ]
  <> integerConformanceParts <>
  [ ("native integer failures retain exact interpreter refusals", testIntegerRefusals)
  , ("native floats match IEEE answers and the interpreter", testFloatConformance)
  , ("native float operator failures retain interpreter refusals", testFloatRefusals)
  , ("native text matches independent answers and the interpreter", testTextConformance)
  , ("native text operator failures retain interpreter refusals", testTextRefusals)
  , ("native text-view reads match explicit answers and the interpreter", conjoin <$> mapM
      (\(label, source, expected) -> conformanceExpecting (Just (expected, "", 0)) label source) textViewSuccessPrograms)
  , ("native text-view failures retain runtime provenance", conjoin <$> mapM (uncurry conformance) textViewRefusalPrograms)
  , ("native text-view public facade integrates across modules", conjoin <$> mapM
      (\(label, source, expected) -> conformanceWith [] (Just (expected, "", 0)) label source) textViewFacadePrograms)
  , ("native Str methods match hand-written answers and the interpreter", testTextMethodConformance)
  , ("native Str method failures retain interpreter refusals", testTextMethodRefusals)
  , ("native Char values match hand-written answers and the interpreter", testCharConformance)
  , ("native Char failures retain interpreter refusals", testCharRefusals)
  , ("native BigInt values match hand-written answers and the interpreter", testBigIntConformance)
  , ("native BigInt failures retain interpreter refusals", testBigIntRefusals)
  , ("native Decimal values match hand-written answers and the interpreter", testDecimalConformance)
  , ("native Decimal failures retain interpreter refusals", testDecimalRefusals)
  , ("native word-map algebra matches explicit answers and the interpreter", conjoin <$> mapM
      (\(label, source, expected) -> conformanceExpecting (Just (expected, "", 0)) label source) wordMapSuccessPrograms)
  , ("native word-map algebra retains runtime refusal provenance", conjoin <$> mapM (uncurry conformance) wordMapRefusalPrograms)
  , ("native indexed stores, hashing and MultiMap primitives match explicit answers and the interpreter", conjoin <$> mapM
      (\(label, source, expected) -> conformanceExpecting (Just (expected, "", 0)) label source) (storeSuccessPrograms <> storeModulePrograms))
  , ("native indexed stores and MultiMap primitives retain interpreter refusals", conjoin <$> mapM (uncurry conformance) storeRefusalPrograms)
  , ("native pure kernels match hand-written answers and the interpreter", conjoin <$> mapM
      (\(label, source, expected) -> conformanceExpecting (Just (expected, "", 0)) label source) (kernelSuccessPrograms <> kernelLibraryPrograms))
  , ("native pure kernels retain interpreter refusals", conjoin <$> mapM (uncurry conformance) kernelRefusalPrograms)
  , ("native drops match written traces and the interpreter on every way a scope ends", conjoin <$> mapM
      (\(label, source, expected) -> conformanceExpecting (Just (expected, "", 0)) label source) dropSuccessPrograms)
  , ("native drops run before a stop is reported, as in the interpreter", conjoin <$> mapM (uncurry conformance) dropStopPrograms)
  , ("native foreign calls match the interpreter's bridge", conjoin <$> mapM (uncurry conformance) foreignSuccessPrograms)
  , ("native foreign calls stop as the interpreter's bridge does", conjoin <$> mapM (uncurry conformance) foreignRefusalPrograms)
  , ("native foreign callbacks match the interpreter's trampolines", conjoin <$> mapM
      (uncurry (conformanceLinking callbackCaller)) foreignCallbackPrograms)
  , ("native foreign callbacks at the bridge's declared width answer every value", conjoin <$> mapM
      (\(label, source, expected) ->
        conformanceLinkingWith (callbackCaller <> wideCallbackCaller) Nothing [] (Just (expected, "", 0)) label source)
      wideCallbackPrograms)
  , ("native foreign crossings match explicit results and the interpreter", conjoin <$> mapM
      (\(label, source, expected) ->
        conformanceLinkingWith foreignCrossingLibrary Nothing [] (Just (expected, "", 0)) label source) foreignCrossingPrograms)
  , ("native Objective-C Foundation matches the interpreter", appleConformance $
      conjoin <$> mapM (\(label, source, expected) ->
        conformanceExpecting (Just (expected, "", 0)) label source) objectiveCPrograms)
  , ("native Objective-C ownership refusals match the interpreter", appleConformance $
      conjoin <$> mapM (uncurry conformance) objectiveCRefusalPrograms)
  , ("native optional handles cross as the interpreter's do", conjoin <$> mapM
      (uncurry (conformanceLinking optionalHandleLibrary)) optionalHandlePrograms)
  , ("native host services, tasks and scopes match the interpreter's own answers", conjoin <$> mapM
      (\(label, source, expected) -> conformanceExpecting (Just (expected, "", 0)) label source) hostSuccessPrograms)
  , ("native async entries that fail report on standard error as the interpreter does", conjoin <$> mapM
      (\(label, source, output, errors) -> conformanceExpecting (Just (output, errors, 1)) label source) (hostFailurePrograms <> shapeFailurePrograms))
  , ("native endpoints, secured connections, compression, child programs and time match the interpreter's own answers", conjoin <$> mapM
      (\(label, source, expected) -> conformanceExpecting (Just (expected, "", 0)) label source) hostServicePrograms)
  , ("native standard input preserves line boundaries, EOF and decoding refusals", testStandardInput)
  , ("native library float kernels print the interpreter's own bits", conjoin <$> mapM (uncurry conformance) hostLibraryPrograms)
  , ("native host services, tasks and scopes retain interpreter refusals", conjoin <$> mapM (uncurry conformance) hostRefusalPrograms)
  , ("native type parameters, constructors, dynamic values and sequence bindings match the interpreter's own answers", conjoin <$> mapM
      (\(label, source, expected) -> conformanceExpecting (Just (expected, "", 0)) label source) abstractionSuccessPrograms)
  , ("native sequence bindings retain interpreter refusals", conjoin <$> mapM (uncurry conformance) abstractionRefusalPrograms)
  , ("native digests, keyed digests, checksums, sealing and audio match published vectors and the interpreter", conjoin <$> mapM
      (\(label, source, expected) -> conformanceExpecting (Just (expected, "", 0)) label source) cryptoSuccessPrograms)
  , ("native tuples match hand-written answers and the interpreter", testTupleConformance)
  , ("native tuple failures retain interpreter refusals", testTupleRefusals)
  , ("native records match hand-written answers and the interpreter", testRecordConformance)
  , ("native record failures retain interpreter refusals", testRecordRefusals)
  , ("native sums and match match hand-written answers and the interpreter", testSumConformance)
  , ("native sum and match failures retain interpreter refusals", testSumRefusals)
  , ("native output callables match explicit streams and the interpreter", testOutputCallableConformance)
  , ("native output callables retain interpreter failures", testOutputCallableRefusals)
  , ("native named callables match explicit answers and the interpreter", testNamedCallableConformance)
  , ("native named callables retain interpreter failures", testNamedCallableRefusals)
  , ("native expression bodies match explicit answers and the interpreter", testExpressionBodyConformance)
  , ("native expression bodies retain interpreter failures", testExpressionBodyRefusals)
  , ("native output Results match explicit answers and the interpreter", testOutputConformance)
  , ("native output entries that fail report on standard error", testOutputFailures)
  , ("native output Result operators retain interpreter refusals", testOutputRefusals)
  , ("native Bytes match hand-written answers and the interpreter", testBytesConformance)
  , ("native Bytes failures retain interpreter refusals", testBytesRefusals)
  , ("native programs of several modules match hand-written answers and the interpreter", testModuleConformance)
  , ("native failures inside imported modules retain interpreter refusals", testModuleRefusals)
  , ("native folded constants match explicit answers and the interpreter", conjoin <$> mapM
      (\(label, modules, source, expected) -> conformanceWith modules (Just (expected, "", 0)) label source)
      (constantModulePrograms <> [(label, [], source, expected) | (label, source, expected) <- constantPrograms]))
  , ("native folded constants retain runtime refusal provenance", conjoin <$> mapM
      (\(label, modules, source) -> conformanceWith modules Nothing label source) constantRefusalPrograms)
  , ("native functions match the interpreter on ordering and recursion", testFunctionConformance)
  , ("native function failures match interpreter diagnostics", testFunctionRefusals)
  , ("native scalar loop control matches the interpreter", testControlConformance)
  , ("native loop operand failures match interpreter diagnostics", testControlRefusals)
  , ("native execution matches the interpreter on exit statuses", testStatusConformance)
  , ("native refusals match the interpreter byte for byte", testRefusalConformance)
  , ("a compiler that cannot be found is E6002", testToolchainNotFound)
  , ("a compiler that cannot be started is E6003", testToolchainInvocation)
  , ("a compiler that hangs past the timeout is E6004", testToolchainTimeout)
  , ("a compiler that rejects the C is E6005", testToolchainRejected)
  , ("an output that cannot be published is E6006", testToolchainPublish)
  , ("native regex program answers as the interpreter does", fixtureConformance "test-fixtures/stdlib/UsesRegex.pudu")
  , ("native integer functions answer at the edges as the interpreter does", fixtureConformance "test-fixtures/stdlib/UsesMathRange.pudu")
  , ("native indexing through Std.Index answers as the interpreter does", fixtureConformance "test-fixtures/language/MultiIndex.pudu")
  ]
  -- One property per database fixture, so the parallel runner spreads them.
  <> [ ("native database program " <> path <> " answers as the interpreter does", fixtureConformance path)
     | path <- databaseFixtures ]

programWith :: [Text] -> Text
programWith body =
  Text.unlines (["module Main", "", "fn main() -> Int {"] <> body <> ["}"])

successPrograms :: [(String, Text)]
successPrograms =
  [ ("arithmetic and comparisons", programWith
      [ "  var first = 1 + 2 * 3"
      , "  var second = first - 4"
      , "  var third = second * 5 / 2"
      , "  if first > second {"
      , "    print(display(first))"
      , "  } else {"
      , "    print(display(second))"
      , "  }"
      , "  return third"
      ])
  , ("if and else values", programWith
      [ "  var chosen = if 1 < 2 { 10 } else { 20 }"
      , "  return chosen"
      ])
  , ("while with accumulating locals", programWith
      [ "  var total = 0"
      , "  var index = 0"
      , "  while index < 10 {"
      , "    total = total + index"
      , "    index = index + 1"
      , "  }"
      , "  return total"
      ])
  , ("early return", programWith
      [ "  var index = 0"
      , "  while index < 5 {"
      , "    if index == 3 {"
      , "      return 7"
      , "    }"
      , "    index = index + 1"
      , "  }"
      , "  return 1"
      ])
  , ("print of integers, booleans, and strings", programWith
      [ "  print(\"literal\")"
      , "  print(display(42))"
      , "  print(display(true))"
      , "  return 0"
      ])
  , ("unary operators", programWith
      [ "  var value = 0 - 21"
      , "  var flipped = !false"
      , "  if flipped {"
      , "    return 0 - value"
      , "  }"
      , "  return value"
      ])
  ]

statusPrograms :: [(String, Text)]
statusPrograms =
  [ ("wide entry " <> Text.unpack kind <> " " <> show value, Text.unlines ["module Main", "fn main() -> " <> kind <> " { " <> Text.pack (show value) <> " }"])
  | let boundary = 2^(127::Int) :: Integer
  , (kind, values) <- [("Int128", [-boundary,-1,0,1,255,256,boundary-1]), ("UInt128", [0,1,255,256,boundary,2*boundary-1])]
  , value <- values ]
  <> [("wide deferred positive entry", "module Main\nfn main() -> Int128 { let value = 170141183460469231731687303715884105728\n let minimum: Int128 = -value\n return value }\n")]
  <>
  [ ("UInt maximum entry", "module Main\nfn main() -> UInt { 18446744073709551615 }\n")
  , ("UInt8 maximum entry", "module Main\nfn main() -> UInt8 { 255u8 }\n")
  , ("UInt16 zero entry", "module Main\nfn main() -> UInt16 { 0 }\n")
  , ("UInt32 maximum entry", "module Main\nfn main() -> UInt32 { 4294967295u32 }\n")
  , ("UInt64 maximum entry", "module Main\nfn main() -> UInt64 { 18446744073709551615u64 }\n")
  , ("Int8 negative minimum entry", "module Main\nfn main() -> Int8 { -128i8 }\n")
  , ("Int8 positive entry", "module Main\nfn main() -> Int8 { 127 }\n")
  , ("Int16 positive entry clamps", "module Main\nfn main() -> Int16 { 32767 }\n")
  , ("Int32 negative entry clamps", "module Main\nfn main() -> Int32 { -2147483648i32 }\n")
  , ("Int64 positive entry clamps", "module Main\nfn main() -> Int64 { 9223372036854775807i64 }\n")
  , ("deferred positive boundary clamps to 255", programWith
      [ "  let value = 9223372036854775808"
      , "  let minimum: Int = -value"
      , "  return value"
      ])
  , ("an entry parameter without a default stops the run at the entry", "module Main\nfn main(value: Int) -> Int {\n  print(\"never\")\n  value\n}\n")
  , ("a unit entry with two parameters names the first", "module Main\ntype Point = { x: Int }\nfn main(point: Point, other: Str) {\n  print(other)\n}\n")
  , ("entry defaults run in order with earlier parameters visible", Text.unlines
      [ "module Main"
      , "fn main(seed: Int = { print(\"seed\")"
      , "  4 }, answer: Int = seed + 3) -> Int {"
      , "  print(show(answer))"
      , "  answer"
      , "}"
      ])
  , ("a required entry parameter follows an evaluated default", Text.unlines
      [ "module Main"
      , "fn main(seed: Int = { print(\"first\")"
      , "  4 }, answer: Int) -> Int { answer }"
      ])
  , ("a failing entry default stops before the next default and body", Text.unlines
      [ "module Main"
      , "fn main(seed: Int = panic(\"default\"), answer: Int = { print(\"never\")"
      , "  3 }) -> Int { answer }"
      ])
  , ("async entry defaults are available to the awaited task", Text.unlines
      [ "module Main"
      , "async fn main(seed: Int = 4, answer: Int = seed + 3) -> Result[Int, Str] {"
      , "  print(show(answer))"
      , "  Ok(answer)"
      , "}"
      ])
  , ("a call to main uses its value inside the program", Text.unlines
      [ "module Main"
      , "fn main(depth: Int = 2) -> Int {"
      , "  if depth == 0 { return 5 }"
      , "  if depth == 1 {"
      , "    let next = main"
      , "    return next(depth - 1) + 1"
      , "  }"
      , "  main(depth - 1) + 1"
      , "}"
      ])
  , ("a tuple with one member carries its member", programWith
      [ "  let item = (37,)"
      , "  print(show(item))"
      , "  return 0"
      ])
  , ("zero exits zero", programWith ["  return 0"])
  , ("a small nonzero result exits as itself", programWith ["  return 3"])
  , ("a result above 255 clamps", programWith ["  return 300"])
  , ("a negative result clamps to one", programWith ["  return 0 - 5"])
  ]

refusalPrograms :: [(String, Text)]
refusalPrograms =
  [ ("division by zero", programWith
      [ "  var value = 10 / 0"
      , "  return value"
      ])
  , ("add overflow", programWith
      [ "  var value = 9223372036854775807 + 1"
      , "  return value"
      ])
  , ("subtract overflow", programWith
      [ "  var value = 0 - 9223372036854775807"
      , "  var smaller = value - 2"
      , "  return smaller"
      ])
  , ("multiply overflow", programWith
      [ "  var value = 9223372036854775807 * 2"
      , "  return value"
      ])
  , ("divide overflow", programWith
      [ "  var value = 0 - 9223372036854775807 - 1"
      , "  return value / (0 - 1)"
      ])
  , ("negate overflow", programWith
      [ "  var value = 0 - 9223372036854775807 - 1"
      , "  return -value"
      ])
  ]

testSuccessConformance :: IO Property
testSuccessConformance = do
  outcomes <- mapM (uncurry conformance) successPrograms
  pure (conjoin outcomes)

testControlConformance :: IO Property
testControlConformance = conjoin <$> mapM (uncurry conformance) controlSuccessPrograms

testControlRefusals :: IO Property
testControlRefusals = conjoin <$> mapM (uncurry conformance) controlRefusalPrograms

testFunctionConformance :: IO Property
testFunctionConformance = conjoin <$> mapM (uncurry conformance) functionSuccessPrograms

testFunctionRefusals :: IO Property
testFunctionRefusals = conjoin <$> mapM (uncurry conformance) functionRefusalPrograms

{-| The integer matrix compiles one C program per row, so it is registered as
    several properties over interleaved rows: each is one test-shard unit,
    and together they hold every row exactly once. -}
integerConformanceParts :: [(String, IO Property)]
integerConformanceParts =
  [ ( "native integer operators match mathematical and interpreter results, part "
        <> show (part + 1) <> " of " <> show integerConformanceShares
    , testIntegerConformance part )
  | part <- [0 .. integerConformanceShares - 1] ]

integerConformanceShares :: Int
integerConformanceShares = 8

testIntegerConformance :: Int -> IO Property
testIntegerConformance part = conjoin <$> mapM run
  [ row | (index, row) <- zip [0 :: Int ..] integerSuccessPrograms, index `mod` integerConformanceShares == part ]
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testFloatConformance :: IO Property
testFloatConformance = conjoin <$> mapM run floatSuccessPrograms
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testTextConformance :: IO Property
testTextConformance = conjoin <$> mapM run textSuccessPrograms
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testTextMethodConformance :: IO Property
testTextMethodConformance = conjoin <$> mapM run textMethodSuccessPrograms
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testCharConformance :: IO Property
testCharConformance = conjoin <$> mapM run charSuccessPrograms
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testBigIntConformance :: IO Property
testBigIntConformance = conjoin <$> mapM run bigIntSuccessPrograms
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testBigIntRefusals :: IO Property
testBigIntRefusals = conjoin <$> mapM (uncurry conformance) bigIntRefusalPrograms

testDecimalConformance :: IO Property
testDecimalConformance = conjoin <$> mapM run decimalSuccessPrograms
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testDecimalRefusals :: IO Property
testDecimalRefusals = conjoin <$> mapM (uncurry conformance) decimalRefusalPrograms

testCharRefusals :: IO Property
testCharRefusals = conjoin <$> mapM (uncurry conformance) charRefusalPrograms

testTupleConformance :: IO Property
testTupleConformance = conjoin <$> mapM run tupleSuccessPrograms
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testTupleRefusals :: IO Property
testTupleRefusals = conjoin <$> mapM (uncurry conformance) tupleRefusalPrograms

testOutputCallableConformance :: IO Property
testOutputCallableConformance = conjoin <$> mapM run outputCallableSuccessPrograms
 where
  run (label, source, output, errors) = conformanceExpecting (Just (output, errors, 0)) label source

testOutputCallableRefusals :: IO Property
testOutputCallableRefusals = conjoin <$> mapM (uncurry conformance) outputCallableRefusalPrograms

testNamedCallableConformance :: IO Property
testNamedCallableConformance = conjoin <$> mapM run (namedCallableSuccessPrograms <> closureSuccessPrograms)
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testNamedCallableRefusals :: IO Property
testNamedCallableRefusals = conjoin <$> mapM (uncurry conformance) (namedCallableRefusalPrograms <> closureRefusalPrograms)

testExpressionBodyConformance :: IO Property
testExpressionBodyConformance = conjoin <$> mapM run expressionBodySuccessPrograms
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testExpressionBodyRefusals :: IO Property
testExpressionBodyRefusals = conjoin <$> mapM (uncurry conformance) expressionBodyRefusalPrograms

testOutputConformance :: IO Property
testOutputConformance = conjoin <$> mapM run
  ([(label, source, output, "") | (label, source, output) <- outputSuccessPrograms] <> outputStreamPrograms)
 where
  run (label, source, output, errors) = conformanceExpecting (Just (output, errors, 0)) label source

testOutputFailures :: IO Property
testOutputFailures = conjoin <$> mapM run outputFailurePrograms
 where
  run (label, source, output, errors) = conformanceExpecting (Just (output, errors, 1)) label source

testOutputRefusals :: IO Property
testOutputRefusals = conjoin <$> mapM (uncurry conformance) outputRefusalPrograms

testBytesConformance :: IO Property
testBytesConformance = conjoin <$> mapM run bytesSuccessPrograms
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testBytesRefusals :: IO Property
testBytesRefusals = conjoin <$> mapM (uncurry conformance) bytesRefusalPrograms

testModuleConformance :: IO Property
testModuleConformance = conjoin <$> mapM run (modulePrograms <> ledgerAuditPrograms)
 where
  run (label, modules, source, expected) = conformanceWith modules (Just (expected, "", 0)) label source

testModuleRefusals :: IO Property
testModuleRefusals = conjoin <$> mapM (\(label, modules, source) -> conformanceWith modules Nothing label source) (moduleRefusalPrograms <> ledgerAuditRefusals)

testSumConformance :: IO Property
testSumConformance = conjoin <$> mapM run sumSuccessPrograms
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testSumRefusals :: IO Property
testSumRefusals = conjoin <$> mapM (uncurry conformance) sumRefusalPrograms

testRecordConformance :: IO Property
testRecordConformance = conjoin <$> mapM run recordSuccessPrograms
 where
  run (label, source, expected) = conformanceExpecting (Just (expected, "", 0)) label source

testRecordRefusals :: IO Property
testRecordRefusals = conjoin <$> mapM (uncurry conformance) recordRefusalPrograms

testTextMethodRefusals :: IO Property
testTextMethodRefusals = conjoin <$> mapM (uncurry conformance) textMethodRefusalPrograms

testTextRefusals :: IO Property
testTextRefusals = conjoin <$> mapM (uncurry conformance) textRefusalPrograms

testFloatRefusals :: IO Property
testFloatRefusals = conjoin <$> mapM (uncurry conformance) floatRefusalPrograms

testIntegerRefusals :: IO Property
testIntegerRefusals = conjoin <$> mapM (uncurry conformance) integerRefusalPrograms

testStatusConformance :: IO Property
testStatusConformance = do
  outcomes <- mapM (uncurry conformance) statusPrograms
  pure (conjoin outcomes)

testRefusalConformance :: IO Property
testRefusalConformance = do
  outcomes <- mapM (uncurry conformance) refusalPrograms
  pure (conjoin outcomes)

{-| Write the program as an ordinary file whose name matches its module, run it
    both ways, and hold the two runs to each other. -}
conformance :: String -> Text -> IO Property
conformance = conformanceExpecting Nothing

conformanceExpecting :: Maybe (Text, Text, Int) -> String -> Text -> IO Property
conformanceExpecting expected label programText = conformanceWith [] expected label programText

testStandardInput :: IO Property
testStandardInput = conjoin <$> mapM check standardInputPrograms
 where
  check (label, input, source, expected) =
    conformanceWithInput (Just input) [] (Just (expected, "", 0)) label source

{-| A program of several modules: each `(file, text)` is written beside
    `Main.pudu`, which is the root. -}
conformanceWith :: [(FilePath, Text)] -> Maybe (Text, Text, Int) -> String -> Text -> IO Property
conformanceWith = conformanceWithInput Nothing

conformanceWithInput :: Maybe ByteString.ByteString -> [(FilePath, Text)] -> Maybe (Text, Text, Int) -> String -> Text -> IO Property
conformanceWithInput = conformanceLinkingWith Text.empty

{-| A program whose foreign block names its own symbols: the native build
    carries the C in `linked`, which the test executable already defines for
    the interpreter. -}
appleConformance :: IO Property -> IO Property
appleConformance action
  | os == "darwin" = action
  | otherwise = do
      putStrLn "[skip] Foundation conformance requires macOS"
      pure (property True)

conformanceLinking :: Text -> String -> Text -> IO Property
conformanceLinking linked = conformanceLinkingWith linked Nothing [] Nothing

{-| A fixture program as it is, with the modules and standard-library
    overrides its own directory carries: the interpreter's answer and the
    native executable's must agree, output, errors and status alike. -}
fixtureConformance :: FilePath -> IO Property
fixtureConformance path = withSystemTempDirectory "pudu-native-fixture" $ \root -> do
  available <- compilerAvailable
  if not available
    then pure (property True)
    else do
      program <- compileProgram path
      interpreted <- interpret root program
      case interpreted of
        Left problem -> pure (counterexample (path <> ": interpreter: " <> problem) False)
        Right (interpOut, interpErr, interpStatus) -> do
          native <- buildAndRunLinking Text.empty Nothing root program
          pure $ case native of
            Left problem -> counterexample (path <> ": native: " <> problem) False
            Right (nativeOut, nativeErr, nativeStatus, warnings) -> conjoin
              [ counterexample (path <> ": stdout differs; interpreter=" <> show interpOut <> " native=" <> show nativeOut)
                  (nativeOut === interpOut)
              , counterexample (path <> ": stderr differs; interpreter=" <> show interpErr <> " native=" <> show nativeErr)
                  (nativeErr === interpErr)
              , counterexample (path <> ": status differs") (nativeStatus === interpStatus)
              , counterexample (path <> ": the generated C drew compiler warnings: " <> Text.unpack warnings)
                  (warnings === Text.empty)
              ]

{-| The database programs: the PostgreSQL protocol, authentication,
    transactions, savepoints, pooling, prepared statements, streaming, the store,
    migrations, query shapes and SQLite, each against its own fake server or
    a real database. -}
databaseFixtures :: [FilePath]
databaseFixtures =
  [ "test-fixtures/stdlib/UsesDb.pudu", "test-fixtures/stdlib/UsesDbDriverAll.pudu"
  , "test-fixtures/stdlib/UsesDbProtocolAll.pudu", "test-fixtures/stdlib/UsesDbTransactionScope.pudu"
  , "test-fixtures/dbauth/Main.pudu", "test-fixtures/dbsavepoint/Main.pudu", "test-fixtures/dbbuffer/Main.pudu"
  , "test-fixtures/dbwait/Main.pudu", "test-fixtures/dbprepare/Main.pudu", "test-fixtures/dbstream/Main.pudu"
  , "test-fixtures/dbpool/Main.pudu"
  , "test-fixtures/stdlib/UsesStore.pudu", "test-fixtures/stdlib/UsesStoreDriver.pudu"
  , "test-fixtures/stdlib/UsesMigrate.pudu", "test-fixtures/stdlib/UsesMigrateApply.pudu"
  , "test-fixtures/stdlib/UsesDbQueryShapeAll.pudu", "test-fixtures/stdlib/UsesDbRow.pudu"
  , "test-fixtures/stdlib/UsesDbEngines.pudu", "test-fixtures/stdlib/UsesSqliteFull.pudu"
  ]

conformanceLinkingWith :: Text -> Maybe ByteString.ByteString -> [(FilePath, Text)] -> Maybe (Text, Text, Int) -> String -> Text -> IO Property
conformanceLinkingWith linked input modules expected label programText = withSystemTempDirectory "pudu-native" $ \root -> do
  let path = root </> "Main.pudu"
  mapM_ (\(file, text) -> TextIO.writeFile (root </> file) text) modules
  TextIO.writeFile path programText
  inputPath <- traverse (\bytes -> do
    let fixture = root </> "input"
    ByteString.writeFile fixture bytes
    pure fixture) input
  available <- compilerAvailable
  if not available
    then do
      putStrLn "[skip] no C compiler found (PUDU_CC unset and cc not on PATH); native execution checks skipped"
      pure (property True)
    else do
      program <- compileProgram path
      interpreted <- withStandardInput inputPath (interpret root program)
      case interpreted of
        Left problem -> pure (counterexample (label <> ": interpreter: " <> problem) False)
        Right (interpOut, interpErr, interpStatus) -> do
          native <- buildAndRunLinking linked inputPath root program
          case native of
            Left problem -> pure (counterexample (label <> ": native: " <> problem) False)
            Right (nativeOut, nativeErr, nativeStatus, warnings) -> pure $ conjoin $
              [ counterexample (label <> ": stdout differs; interpreter=" <> show interpOut <> " native=" <> show nativeOut)
                  (nativeOut === interpOut)
              , counterexample (label <> ": stderr differs; interpreter=" <> show interpErr <> " native=" <> show nativeErr)
                  (nativeErr === interpErr)
              , counterexample (label <> ": status differs; interpreter=" <> show interpStatus <> " native=" <> show nativeStatus)
                  (nativeStatus === interpStatus)
              , counterexample (label <> ": the generated C drew compiler warnings: " <> Text.unpack warnings)
                  (warnings === Text.empty)
              ] <> maybe []
                (\answer -> [counterexample (label <> ": mathematical result differs")
                  ((interpOut, interpErr, interpStatus) === answer)]) expected

withStandardInput :: Maybe FilePath -> IO a -> IO a
withStandardInput Nothing action = action
withStandardInput (Just path) action = withFile path ReadMode $ \input ->
  bracket (hDuplicate stdin) hClose $ \saved -> do
    encoding <- hGetEncoding stdin
    let restore = do
          hDuplicateTo saved stdin
          maybe (hSetBinaryMode stdin True) (hSetEncoding stdin) encoding
    (do
        hDuplicateTo input stdin
        hSetEncoding stdin utf8
        action
      ) `finally` restore

{-| The interpreter side, mirroring the `pudu` executable's run path: standard
    output captured from the evaluator itself, diagnostics rendered with the
    interpreter's own renderer in plain style, and the exit-status arithmetic
    mirrored from `reportResult` (0 stays 0, everything else is 1..255, a run
    that reported anything fails). -}
interpret :: FilePath -> ProgramResult -> IO (Either String (Text, Text, Int))
interpret captureRoot program
  | hasErrors diagnostics =
      pure (Left ("compile diagnostics: " <> show (map diagnosticCodeText (map diagnosticCode diagnostics))))
  | otherwise = case rootCompileResult program >>= compileModule of
      Nothing -> pure (Left "the program produced no module")
      Just parsed -> do
        ((outcome, sourceErrors), captured) <- captureStdout captureRoot $ captureHandle stderr captureRoot $
          evaluateProgramEntryFolded
            (programFolded program)
            (programIntegerKinds program)
            (programDependencies program)
            "main"
            parsed
        let reported = outcomeDiagnostics outcome
            failure = case outcomeValue outcome of
              Just value@(SumValue "Result" "Err" _) | null reported -> Just value
              _ -> Nothing
            runtimeText = Text.concat [renderLikeCli program value <> "\n" | value <- reported]
              <> maybe "" (\value -> renderValue value <> "\n") failure
            resultText = case outcomeValue outcome of
              Just value
                | null reported
                , Nothing <- failure
                , not (isIntOrUnit value) -> captured <> renderValue value <> "\n"
              _ -> captured
            status
              | not (null reported) = 1
              | Just _ <- failure = 1
              | otherwise = case outcomeValue outcome of
                  Nothing -> 1
                  Just UnitValue -> 0
                  Just (IntValue _ number) ->
                    if number == 0 then 0 else fromInteger (max 1 (min 255 number))
                  Just _ -> 0
        pure (Right (resultText, sourceErrors <> runtimeText, status))
 where
  diagnostics = programDiagnostics program
  isIntOrUnit value = case value of
    IntValue{} -> True
    UnitValue -> True
    SumValue "Result" "Ok" [UnitValue] -> True
    _ -> False

{-| The CLI's own diagnostic rendering, for a program's sources, in plain
    style: one diagnostic at a time, exactly as `runCompiledProgram` writes
    each runtime diagnostic to standard error. -}
renderLikeCli :: ProgramResult -> Diagnostic -> Text
renderLikeCli program value = case sourceFor value of
  Nothing ->
    "error["
      <> diagnosticCodeText (diagnosticCode value)
      <> "]: "
      <> diagnosticMessage value
      <> "\n  --> "
      <> unSourceName (spanSource (diagnosticSpan value))
  Just source -> renderDiagnosticsWith (defaultRenderConfig PlainStyle) source [value]
 where
  sourceFor diagnostic =
    let expected = spanSource (diagnosticSpan diagnostic)
        matches = filter ((== expected) . sourceName) (programSources program)
     in case matches of
          found : _ -> Just found
          [] -> Nothing

captureStdout :: FilePath -> IO a -> IO (a, Text)
captureStdout = captureHandle stdout

captureHandle :: Handle -> FilePath -> IO a -> IO (a, Text)
captureHandle stream directory action = do
  (path, handle) <- openTempFile directory "capture"
  saved <- hDuplicate stream
  hDuplicateTo handle stream
  outcome <- try (action `finally` (hFlush stream >> hDuplicateTo saved stream))
  hClose saved
  hClose handle
  case outcome of
    Left problem -> do
      removeFile path
      ioError (problem :: IOException)
    Right value -> do
      captured <- TextIO.readFile path
      removeFile path
      pure (value, captured)

buildAndRunLinking :: Text -> Maybe FilePath -> FilePath -> ProgramResult -> IO (Either String (Text, Text, Int, Text))
buildAndRunLinking linked input root program = case programNativeModules program of
  Nothing -> pure (Left "the program did not compile")
  Just modules -> case lowerProgram "main" modules of
    LowerRefused refusals ->
      pure (Left ("lowering refused: " <> show (map diagnosticMessage refusals)))
    Lowered core -> case lowerFrames core >>= emitProgram versionText (programSources program) of
      Left failure -> pure (Left ("frame emission failed: " <> show failure))
      Right emitted -> do
        let executable = root </> "Main.bin"
            request =
              ToolchainRequest
                { toolchainSource = emitted <> linked
                , toolchainOutput = executable
                , toolchainTarget = Nothing
                }
        compiled <- compileNative request
        case compiled of
          Left failure -> pure (Left ("toolchain failure: " <> show failure))
          Right warnings -> do
            (code, out, err) <- case input of
              Nothing -> readProcessWithExitCode executable [] ""
              Just path -> readProcessWithExitCode "sh" ["-c", "exec \"$1\" < \"$2\"", "pudu-native-input", executable, path] ""
            pure (Right (Text.pack out, Text.pack err, statusOf code, warnings))
 where
  statusOf ExitSuccess = 0
  statusOf (ExitFailure number) = number

compilerAvailable :: IO Bool
compilerAvailable = do
  override <- lookupEnv "PUDU_CC"
  case override of
    Just value | not (null value) -> pure True
    _ -> maybe False (const True) <$> findExecutable "cc"

{-| Run an action with environment variables changed, restoring whatever was
    there before however the action ends. -}
withEnvironment :: [(String, Maybe String)] -> IO a -> IO a
withEnvironment changes action = do
  saved <- mapM save (map fst changes)
  mapM_ apply changes
  action `finally` mapM_ restore saved
 where
  save name = (,) name <$> lookupEnv name
  apply (name, Nothing) = unsetEnv name
  apply (name, Just value) = setEnv name value
  restore (name, value) = maybe (unsetEnv name) (setEnv name) value

writeExecutable :: FilePath -> Text -> IO ()
writeExecutable path body = do
  TextIO.writeFile path body
  permissions <- getPermissions path
  setPermissions path (setOwnerExecutable True permissions)

toolchainSpan :: IO Source
toolchainSpan = newSource (SourceName "toolchain.pudu") "module Main\n"

toolchainRequest :: FilePath -> ToolchainRequest
toolchainRequest root =
  ToolchainRequest
    { toolchainSource = "int main(void) { return 0; }"
    , toolchainOutput = root </> "out"
    , toolchainTarget = Nothing
    }

testToolchainNotFound :: IO Property
testToolchainNotFound = withSystemTempDirectory "pudu-toolchain" $ \root -> do
  source <- toolchainSpan
  let spanValue = emptySpan source
  {-| An empty search path would make `findExecutable` throw rather than
      answer, so the compiler is hidden by searching an empty directory. -}
  withEnvironment [("PUDU_CC", Nothing), ("PATH", Just root)] $ do
    failure <- compileNative (toolchainRequest root)
    pure $ conjoin
      [ counterexample (show failure) (failure === Left (ToolchainNotFound "cc"))
      , diagnosticCodeText (diagnosticCode (Native.toolchainNotFound spanValue "cc")) === "E6002"
      ]

testToolchainInvocation :: IO Property
testToolchainInvocation = withSystemTempDirectory "pudu-toolchain" $ \root -> do
  source <- toolchainSpan
  let spanValue = emptySpan source
  withEnvironment [("PUDU_CC", Just (root </> "missing-compiler"))] $ do
    failure <- compileNative (toolchainRequest root)
    pure $ case failure of
      Left (ToolchainInvocation _) ->
        diagnosticCodeText (diagnosticCode (Native.toolchainInvocationFailed spanValue "reason")) === "E6003"
      other -> counterexample ("expected ToolchainInvocation, got " <> show other) False

testToolchainTimeout :: IO Property
testToolchainTimeout = withSystemTempDirectory "pudu-toolchain" $ \root -> do
  source <- toolchainSpan
  let spanValue = emptySpan source
      script = root </> "hanging-cc"
  writeExecutable script "#!/bin/sh\nexec sleep 30\n"
  withEnvironment [("PUDU_CC", Just script), ("PUDU_CC_TIMEOUT", Just "1")] $ do
    failure <- compileNative (toolchainRequest root)
    pure $ case failure of
      Left (ToolchainTimedOut seconds) -> conjoin
        [ counterexample ("expected a one-second timeout, got " <> show seconds) (seconds === 1)
        , diagnosticCodeText (diagnosticCode (Native.toolchainTimedOut spanValue seconds)) === "E6004"
        ]
      other -> counterexample ("expected ToolchainTimedOut, got " <> show other) False

testToolchainRejected :: IO Property
testToolchainRejected = withSystemTempDirectory "pudu-toolchain" $ \root -> do
  source <- toolchainSpan
  let spanValue = emptySpan source
      script = root </> "rejecting-cc"
  writeExecutable script "#!/bin/sh\necho \"generated.c:1:1: error: boom\" >&2\nexit 1\n"
  withEnvironment [("PUDU_CC", Just script)] $ do
    failure <- compileNative (toolchainRequest root)
    pure $ case failure of
      Left (ToolchainRejected output) -> conjoin
        [ counterexample ("the compiler's words were lost: " <> show output)
            (property (Text.isInfixOf "boom" output))
        , diagnosticCodeText (diagnosticCode (Native.toolchainRejected spanValue output)) === "E6005"
        ]
      other -> counterexample ("expected ToolchainRejected, got " <> show other) False

testToolchainPublish :: IO Property
testToolchainPublish = withSystemTempDirectory "pudu-toolchain" $ \root -> do
  source <- toolchainSpan
  let spanValue = emptySpan source
      script = root </> "silent-cc"
  writeExecutable script "#!/bin/sh\nexit 0\n"
  withEnvironment [("PUDU_CC", Just script)] $ do
    failure <- compileNative (toolchainRequest root)
    pure $ case failure of
      Left (ToolchainPublishFailed _) ->
        diagnosticCodeText (diagnosticCode (Native.toolchainPublishFailed spanValue "reason")) === "E6006"
      other -> counterexample ("expected ToolchainPublishFailed, got " <> show other) False
