module Main (main) where

import GHC.Clock (getMonotonicTime)
import Control.Monad (unless, when)
import System.Directory (doesDirectoryExist, setCurrentDirectory)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.DecimalLiteralSpec (decimalProperties)
import Pudu.Eval.BodyScopeSpec (bodyScopeProperties)
import Pudu.Eval.MapValuesSpec (mapValuesProperties)
import Pudu.Eval.NestedValuesSpec (nestedValuesProperties)
import Pudu.Eval.CompoundAssignmentSpec (compoundAssignmentProperties)
import Pudu.Eval.IntegerConversionSpec (integerConversionProperties)
import Pudu.Eval.MemberReadSpec (memberReadProperties)
import Pudu.Eval.CharacterLoopSpec (characterLoopProperties)
import Pudu.Eval.FloatFunctionSpec (floatFunctionProperties)
import Pudu.Eval.MachineCodeSpec (machineCodeProperties)
import Pudu.Eval.SharedArraySpec (sharedArrayProperties)
import Pudu.Eval.LateKindSpec (lateKindProperties)
import Pudu.Eval.LoopMemorySpec (loopMemoryProperties)
import Pudu.Eval.LoopReturnSpec (loopReturnProperties)
import Pudu.Eval.NestedWritesSpec (nestedWritesProperties)
import Pudu.Eval.VariantValuesSpec (variantValuesProperties)
import Pudu.Eval.SharedStorageSpec (sharedStorageProperties)
import Pudu.Eval.WaitingLineSpec (waitingLineProperties)
import Pudu.Eval.WholeSlotSpec (wholeSlotProperties)
import Pudu.Eval.FunctionValueSpec (functionValueProperties)
import Pudu.Eval.VmCoverageSpec (vmCoverageProperties)
import Pudu.Eval.EnginePauseSpec (enginePauseProperties)
import Pudu.Eval.VmResidencySpec (vmResidencyProperties)
import Pudu.Eval.CallTraceSpec (callTraceProperties)
import Pudu.Eval.EntryAritySpec (entryArityProperties)
import Pudu.Eval.RecordOrderSpec (recordOrderProperties)
import Pudu.Eval.FloatOrderSpec (floatOrderProperties)
import Pudu.VersionSpec (versionProperties)
import Pudu.Derive.RecordSpec (recordResidualProperties)
import Pudu.Derive.CatalogueSpec (catalogueProperties)
import Pudu.Derive.RequirementsSpec (requirementProperties)
import Pudu.Derive.TargetSpec (targetProperties)
import Pudu.Derive.CacheSpec (deriveCacheProperties)
import Pudu.Derive.GraphSpec (deriveGraphProperties)
import Pudu.Derive.LibrarySpec (deriveLibraryProperties)
import Pudu.Type.ImplementationSpec (implementationProperties)
import Pudu.GeneratedIdentitySpec (generatedIdentityProperties)
import Pudu.ProgramImageSpec (programImageProperties)
import Pudu.DiagnosticSpec (diagnosticProperties)
import Pudu.FormatSpec (formatProperties)
import Pudu.Lsp.JsonSpec (jsonProperties)
import Pudu.Lsp.SchedulerSpec (schedulerProperties)
import Pudu.Lsp.ServerSpec (serverProperties)
import Pudu.Lsp.ModuleCatalogSpec (catalogProperties)
import Pudu.Lsp.DeriveToolingSpec (deriveToolingProperties)
import Pudu.Lsp.DiagnosticsSpec (diagnosticsProperties)
import Pudu.Lsp.ImplMembersSpec (implMemberProperties)
import Pudu.Lsp.MethodDefinitionSpec (methodDefinitionProperties)
import Pudu.Diagnostic.RenderSpec (renderProperties)
import Pudu.Cache.PackSpec (packProperties)
import Pudu.Cache.PersistSpec (persistProperties)
import Pudu.Compiler.VerdictSpec (verdictProperties)
import Pudu.Diagnostic.NativeSpec (nativeDiagnosticProperties)
import Pudu.CoreSpec (coreProperties)
import Pudu.Backend.LowerTypesSpec (lowerTypesProperties)
import Pudu.Backend.FrameSpec (frameProperties)
import Pudu.Backend.FrameEmitSpec (frameEmitProperties)
import Pudu.Backend.FrameRuntimeSpec (frameRuntimeProperties)
import Pudu.Backend.ThreadedArraySpec (threadedArrayProperties)
import Pudu.Backend.Word128Spec (word128Properties)
import Pudu.Backend.WideValueSpec (wideValueProperties)
import Pudu.Backend.WideOperationsSpec (wideOperationProperties)
import Pudu.Backend.WideRuntimeSpec (wideRuntimeProperties)
import Pudu.Backend.FloatFormatSpec (floatFormatProperties)
import Pudu.Backend.FloatValueSpec (floatValueProperties)
import Pudu.Backend.FloatRuntimeSpec (floatRuntimeProperties)
import Pudu.Backend.FloatNaturalSpec (floatNaturalProperties)
import Pudu.Backend.WideFrameSpec (wideFrameProperties)
import Pudu.Backend.TextLeakSpec (textLeakProperties)
import Pudu.Type.Check.OwnershipSpec (moveProperties)
import Pudu.Backend.TextCaseSpec (textCaseProperties)
import Pudu.Backend.BrokenPipeSpec (brokenPipeProperties)
import Pudu.Cli.MemorySpec (memoryProperties)
import Pudu.Cli.UsageSpec (usageProperties)
import Pudu.Backend.EmitSpec (backendEmitProperties)
import Pudu.Backend.OutputSpec (outputProperties, runOutputOracle)
import Pudu.Backend.NativeSpec (backendNativeProperties)
import Pudu.Backend.AssetsSpec (assetProperties)
import Pudu.Backend.PermissionsSpec (permissionProperties)
import Pudu.Backend.IdentitySpec (identityProperties)
import Pudu.Backend.LedgerSpec (ledgerProperties)
import Pudu.Backend.DesktopTargetSpec (desktopTargetProperties)
import Pudu.Backend.TargetSpec (backendTargetProperties)
import Pudu.Backend.ExportSpec (exportProperties)
import Pudu.Backend.AppSpec (appProperties)
import Pudu.Backend.DirectCallSpec (directCallProperties)
import Pudu.Backend.ToolchainSpec (backendToolchainProperties)
import Pudu.Compiler.EntrySpec (entryProperties)
import Pudu.Compiler.LiteralsSpec (literalsProperties)
import Pudu.Compiler.ProgramSpec (programProperties)
import Pudu.Compiler.Program.AuthenticationSpec (authenticationProperties)
import Pudu.Cli.InitSpec (initProperties)
import Pudu.Package.ScaleSpec (packageScaleProperties)
import Pudu.Package.WorkspaceSpec (packageWorkspaceProperties)
import Pudu.PackageSpec (packageProperties)
import Pudu.Cli.JudgeSpec (judgeProperties)
import Pudu.Cli.TestRunSpec (testRunProperties)
import Pudu.Cli.LintSpec (lintCommandProperties)
import Pudu.Cli.OptionsSpec (optionProperties)
import Pudu.Cli.ReplaceSpec (replaceProperties)
import Pudu.LintSpec (lintProperties)
import Pudu.Foreign.SlotSpec (slotProperties)
import Pudu.Foreign.OwnershipSpec (ownershipProperties)
import Pudu.Eval.IfUnitSpec (ifUnitProperties)
import Pudu.Eval.Foreign.ResultSpec (resultProperties)
import Pudu.Frontend.Lexer.CursorSpec (cursorProperties)
import Pudu.Frontend.ExpandSpec (expandProperties)
import Pudu.Frontend.RefinementSpec (refinementProperties)
import Pudu.Frontend.DeepTemplateSpec (deepTemplateProperties)
import Pudu.Frontend.StdTypesGapsSpec (stdTypesGapsProperties)
import Pudu.Frontend.MutFieldPatternSpec (mutFieldPatternProperties)
import Pudu.Frontend.TemplatePatternSpec (templatePatternProperties)
import Pudu.Frontend.ShapeBoundSpec (shapeBoundProperties)
import Pudu.Frontend.ShapeImportSpec (shapeImportProperties)
import Pudu.Frontend.TemplateScopeSpec (templateScopeProperties)
import Pudu.Frontend.TemplateSpec (templateProperties)
import Pudu.Frontend.LexerSpec (lexerProperties)
import Pudu.Frontend.Lexer.NumberSymbolSpec (numberSymbolProperties)
import Pudu.Frontend.Lexer.QuotedSpec (quotedProperties)
import Pudu.Frontend.Lexer.ScannerSpec (scannerProperties)
import Pudu.Frontend.ParserStateNameSpec (parserStateNameProperties)
import Pudu.Frontend.ParserImportSpec (parserImportProperties)
import Pudu.Frontend.ParserBindingSpec (parserBindingProperties)
import Pudu.Frontend.ParserBlockSpec (parserBlockProperties)
import Pudu.Frontend.ParserFunctionSpec (parserFunctionProperties)
import Pudu.Frontend.ParserModuleSpec (parserModuleProperties)
import Pudu.Frontend.ParserDeriveSpec (parserDeriveProperties)
import Pudu.Frontend.ParserPatternSpec (parserPatternProperties)
import Pudu.Frontend.ParserTypeDeclarationSpec (parserTypeDeclarationProperties)
import Pudu.Frontend.ParserExpressionSpec (parserExpressionProperties)
import Pudu.Frontend.ParserTypeSpec (parserTypeProperties)
import Pudu.Frontend.SyntaxSpec (syntaxProperties)
import Pudu.Frontend.TokenSpec (tokenProperties)
import Pudu.EvalSpec (evalProperties)
import Pudu.Eval.BinarySpec (binaryProperties)
import Pudu.Eval.MutexSpec (mutexProperties)
import Pudu.DocSpec (docProperties)
import Pudu.Repl.AnswerSpec (answerProperties)
import Pudu.Repl.SessionSpec (replProperties)
import Pudu.Semantic.QualifierSpec (qualifierProperties)
import Pudu.Semantic.QualifiedImportSpec (qualifiedImportProperties)
import Pudu.Semantic.QualifiedShadowSpec (qualifiedShadowProperties)
import Pudu.Semantic.ResolveSpec (resolveProperties)
import Pudu.Semantic.ReflectionSpec (reflectionProperties)
import Pudu.Type.Check.DroppedBranchSpec (droppedBranchProperties)
import Pudu.Type.CheckSpec (typeProperties)
import Pudu.Type.Check.ImportSpec (importTypeProperties)
import Pudu.Type.InterfaceSpec (interfaceProperties)
import Pudu.Type.FrontierSpec (frontierProperties)
import Pudu.Source (Position (Position), Source, SourceName (SourceName), Span, advanceOffset, emptySpan,
  mergeSpans, mkSpan, newSource, offsetFromInt, offsetPosition, sourceLength, sourceName, sourceText,
  spanEnd, spanSource, spanStart, unOffset, zeroOffset, zeroWidthSpan)
import Data.List (isInfixOf)
import System.Environment (getArgs, lookupEnv)
import System.Exit (exitFailure)
import System.IO (BufferMode (LineBuffering), hSetBuffering, stdout)
import Test.QuickCheck (Gen, Property, chooseInt, conjoin, counterexample, elements, forAll, ioProperty,
  isSuccess, listOf, property, quickCheckResult, resize, withMaxSuccess, (===))
main :: IO ()
main = do
  arguments <- getArgs
  case arguments of
    ["--native-output-oracle", path] -> runOutputOracle path
    _ -> runTests

runTests :: IO ()
runTests = do
  sharedFixtures <- doesDirectoryExist "../../../test-fixtures"
  when sharedFixtures (setCurrentDirectory "../../..")
  {-| A name reaches the log before the test it names runs.

      Piped output is block-buffered by default, so a suite that stops
      responding takes the last few hundred lines of its own log with it — and
      the one line that would say which test stopped is always among them.
      Line buffering costs nothing here and is the difference between a
      diagnosable hang and a cancelled job. -}
  hSetBuffering stdout LineBuffering
  sourceOutcomes <-
    sequence
      [ check "empty source position" testEmptySourcePosition
      , check "a test shard selector places every label in exactly one shard" testShardSelection
      , check "CRLF position" testCrLfPosition
      , check "mixed newline positions" testMixedNewlinePosition
      , check "Unicode scalars define offsets and columns" testUnicodeScalarPosition
      , check "offset arithmetic rejects invalid advances" testOffsetArithmetic
      , check "span construction validates bounds" testSpanBounds
      , check "zero-width spans retain snapshot identity" testZeroWidthSpans
      , check "span merging respects snapshot identity" testSpanMerging
      , check "source accessors preserve input" testSourceAccessors
      , check "cached source length matches text" propertySourceLength
      , check "every in-bounds offset has a position" propertyValidOffsetsHavePositions
      , check "a looked-up position is the one counting gives" propertyPositionMatchesCounting
      ]
  generatedOutcomes <- traverse (uncurry check) (generatedIdentityProperties <> recordResidualProperties <> catalogueProperties <> requirementProperties <> targetProperties <> deriveCacheProperties <> deriveGraphProperties <> deriveLibraryProperties <> implementationProperties)
  decimalOutcomes <- traverse (uncurry check) decimalProperties
  coreOutcomes <- traverse (uncurry check) coreProperties
  versionOutcomes <- traverse (uncurry check) versionProperties
  diagnosticOutcomes <- traverse (uncurry check) (diagnosticProperties <> nativeDiagnosticProperties)
  formatOutcomes <- traverse (uncurry check) formatProperties
  jsonOutcomes <- traverse (uncurry check) jsonProperties
  lspOutcomes <- traverse (uncurry check) (serverProperties <> catalogProperties <> implMemberProperties <> diagnosticsProperties <> methodDefinitionProperties <> deriveToolingProperties)
  schedulerOutcomes <- traverse (uncurry check) schedulerProperties
  renderOutcomes <- traverse (uncurry check) renderProperties
  programOutcomes <- traverse (uncurry check) (programProperties <> authenticationProperties)
  persistOutcomes <- traverse (uncurry check) (persistProperties <> packProperties <> verdictProperties <> programImageProperties)
  backendOutcomes <- traverse (uncurry check) (outputProperties <> memoryProperties <> usageProperties <> floatRuntimeProperties <> floatValueProperties <> floatFormatProperties <> floatNaturalProperties <> wideFrameProperties <> textLeakProperties <> moveProperties <> textCaseProperties <> brokenPipeProperties <> wideRuntimeProperties <> wideOperationProperties <> wideValueProperties <> word128Properties <> frameRuntimeProperties <> threadedArrayProperties <> frameEmitProperties <> frameProperties <> lowerTypesProperties <> backendEmitProperties <> backendNativeProperties <> backendToolchainProperties <> desktopTargetProperties <> backendTargetProperties <> ledgerProperties <> assetProperties <> permissionProperties <> identityProperties <> exportProperties <> directCallProperties <> appProperties)
  literalsOutcomes <- traverse (uncurry check) literalsProperties
  entryOutcomes <- traverse (uncurry check) entryProperties
  initOutcomes <- traverse (uncurry check) initProperties
  packageOutcomes <- traverse (uncurry check) (packageProperties <> packageScaleProperties <> packageWorkspaceProperties)
  lintCommandOutcomes <- traverse (uncurry check) (judgeProperties <> testRunProperties <> lintCommandProperties <> optionProperties <> replaceProperties)
  lintOutcomes <- traverse (uncurry check) lintProperties
  tokenOutcomes <- traverse (uncurry check) tokenProperties
  cursorOutcomes <- traverse (uncurry check) cursorProperties
  scannerOutcomes <- traverse (uncurry check) scannerProperties
  numberSymbolOutcomes <- traverse (uncurry check) numberSymbolProperties
  quotedOutcomes <- traverse (uncurry check) quotedProperties
  expandOutcomes <- traverse (uncurry check) expandProperties
  templateOutcomes <- traverse (uncurry check) (templateProperties <> refinementProperties <> templatePatternProperties <> templateScopeProperties <> shapeBoundProperties <> shapeImportProperties <> deepTemplateProperties
      <> stdTypesGapsProperties
      <> mutFieldPatternProperties)
  lexerOutcomes <- traverse (uncurry check) lexerProperties
  syntaxOutcomes <- traverse (uncurry check) syntaxProperties
  parserStateNameOutcomes <- traverse (uncurry check) parserStateNameProperties
  parserImportOutcomes <- traverse (uncurry check) parserImportProperties
  parserBindingOutcomes <- traverse (uncurry check) parserBindingProperties
  parserBlockOutcomes <- traverse (uncurry check) parserBlockProperties
  parserFunctionOutcomes <- traverse (uncurry check) parserFunctionProperties
  parserModuleOutcomes <- traverse (uncurry check) parserModuleProperties
  parserDeriveOutcomes <- traverse (uncurry check) parserDeriveProperties
  parserPatternOutcomes <- traverse (uncurry check) parserPatternProperties
  parserTypeDeclarationOutcomes <- traverse (uncurry check) parserTypeDeclarationProperties
  resolveOutcomes <- traverse (uncurry check) (resolveProperties <> reflectionProperties <> qualifierProperties <> qualifiedShadowProperties <> qualifiedImportProperties)
  evalOutcomes <- traverse (uncurry check) (evalProperties <> mutexProperties <> ifUnitProperties <> vmCoverageProperties <> functionValueProperties <> loopMemoryProperties <> waitingLineProperties <> bodyScopeProperties <> wholeSlotProperties <> nestedValuesProperties <> variantValuesProperties <> mapValuesProperties <> nestedWritesProperties <> integerConversionProperties <> memberReadProperties <> characterLoopProperties <> lateKindProperties <> machineCodeProperties <> floatFunctionProperties <> sharedArrayProperties <> loopReturnProperties <> compoundAssignmentProperties <> droppedBranchProperties <> sharedStorageProperties <> vmResidencyProperties <> enginePauseProperties <> recordOrderProperties <> floatOrderProperties <> binaryProperties <> entryArityProperties <> callTraceProperties)
  typeOutcomes <- traverse (uncurry check) typeProperties
  importTypeOutcomes <- traverse (uncurry check) importTypeProperties
  interfaceOutcomes <- traverse (uncurry check) interfaceProperties
  frontierOutcomes <- traverse (uncurry check) frontierProperties
  answerOutcomes <- traverse (uncurry check) answerProperties
  replOutcomes <- traverse (uncurry check) replProperties
  docOutcomes <- traverse (uncurry check) docProperties
  parserTypeOutcomes <- traverse (uncurry check) parserTypeProperties
  parserExpressionOutcomes <- traverse (uncurry check) parserExpressionProperties
  slotOutcomes <- traverse (uncurry check) slotProperties
  ownershipOutcomes <- traverse (uncurry check) ownershipProperties
  resultOutcomes <- traverse (uncurry check) resultProperties
  unless (and (sourceOutcomes <> generatedOutcomes <> decimalOutcomes <> coreOutcomes <> versionOutcomes <> diagnosticOutcomes <> formatOutcomes <> jsonOutcomes <> lspOutcomes <> schedulerOutcomes <> renderOutcomes <> programOutcomes <> persistOutcomes <> backendOutcomes <> literalsOutcomes <> entryOutcomes <> initOutcomes <> packageOutcomes <> lintCommandOutcomes <> lintOutcomes <> tokenOutcomes <> cursorOutcomes <> scannerOutcomes <> numberSymbolOutcomes <> quotedOutcomes <> lexerOutcomes <> expandOutcomes <> templateOutcomes <> syntaxOutcomes <> parserStateNameOutcomes <> parserImportOutcomes <> parserBindingOutcomes <> parserBlockOutcomes <> parserFunctionOutcomes <> parserModuleOutcomes <> parserDeriveOutcomes <> parserPatternOutcomes <> parserTypeDeclarationOutcomes <> resolveOutcomes <> evalOutcomes <> typeOutcomes <> importTypeOutcomes <> interfaceOutcomes <> frontierOutcomes <> replOutcomes <> answerOutcomes <> docOutcomes <> parserTypeOutcomes <> parserExpressionOutcomes <> slotOutcomes <> ownershipOutcomes <> resultOutcomes)) exitFailure
{-| Runs one property, or skips it when `PUDU_TEST_MATCH` is set and the label
    does not contain it: a focused run of the few properties a change touches,
    without building a second suite. `PUDU_TEST_LIST` prints every label and
    runs nothing; `PUDU_TEST_LABEL` runs exactly the property with that label.
    Each run reports its seconds, which the parallel runner uses to start the
    longest properties first. -}
check :: String -> IO Property -> IO Bool
check label loadProperty = do
  listing <- lookupEnv "PUDU_TEST_LIST"
  only <- lookupEnv "PUDU_TEST_LABEL"
  wanted <- lookupEnv "PUDU_TEST_MATCH"
  shard <- lookupEnv "PUDU_TEST_SHARD"
  case () of
    _ | Just _ <- listing -> putStrLn label >> pure True
      | Just exact <- only, exact /= label -> pure True
      | Just fragment <- wanted, not (fragment `isInfixOf` label) -> pure True
      | not (inShard shard label) -> pure True
      | otherwise -> do
          putStrLn ("[test] " <> label)
          started <- getMonotonicTime
          propertyValue <- loadProperty
          result <- quickCheckResult (withMaxSuccess 200 propertyValue)
          finished <- getMonotonicTime
          putStrLn ("[done] " <> show (round (finished - started) :: Int) <> " " <> label)
          pure (isSuccess result)
{-| Whether a property belongs to the shard `PUDU_TEST_SHARD=k/n` names: its
    label's stable hash modulo n is k. Every label lands in exactly one shard,
    whatever order the properties run in; an absent or unreadable selector
    runs every property. -}
inShard :: Maybe String -> String -> Bool
inShard selector label = case selector >>= parseShard of
  Just (index, count) -> labelHash label `mod` count == index
  Nothing -> True
 where
  parseShard text = case break (== '/') text of
    (index, '/' : count) | [(k, "")] <- reads index, [(n, "")] <- reads count, n > 0, k >= 0, k < n -> Just (k, n)
    _ -> Nothing

{-| A label's hash: fixed across runs and machines, unlike `hash`. -}
labelHash :: String -> Int
labelHash = foldl' (\total scalar -> (total * 31 + fromEnum scalar) `mod` 1000000007) 7

testShardSelection :: IO Property
testShardSelection = pure $ conjoin
  [ forAll (listOf (elements "abc xyz-:#0123")) $ \label -> forAll (chooseInt (1, 9)) $ \count ->
      length [index | index <- [0 .. count - 1], inShard (Just (show index <> "/" <> show count)) label] === 1
  , inShard Nothing "any" === True
  , inShard (Just "3/2") "any" === True
  , inShard (Just "one/two") "any" === True
  ]

testEmptySourcePosition :: IO Property
testEmptySourcePosition = do
  source <- newSource (SourceName "empty") Text.empty
  pure (offsetPosition source zeroOffset === Just (Position 1 1))
testCrLfPosition :: IO Property
testCrLfPosition = do
  source <- newSource (SourceName "crlf") "a\r\nb"
  pure
    ( conjoin
        [ positionAt source 2 === Just (Position 2 1)
        , positionAt source 3 === Just (Position 2 1)
        , positionAt source 4 === Just (Position 2 2)
        ]
    )

testMixedNewlinePosition :: IO Property
testMixedNewlinePosition = do
  source <- newSource (SourceName "mixed") "a\rb\nc\r"
  pure
    ( conjoin
        [ positionAt source 2 === Just (Position 2 1)
        , positionAt source 4 === Just (Position 3 1)
        , positionAt source 6 === Just (Position 4 1)
        ]
    )

testUnicodeScalarPosition :: IO Property
testUnicodeScalarPosition = do
  source <- newSource (SourceName "unicode") "💡e\x0301"
  pure
    ( conjoin
        [ unOffset (sourceLength source) === 3
        , positionAt source 1 === Just (Position 1 2)
        , positionAt source 3 === Just (Position 1 4)
        ]
    )

testOffsetArithmetic :: IO Property
testOffsetArithmetic =
  pure $
    case offsetFromInt maxBound of
      Nothing -> counterexample "maxBound offset construction failed" False
      Just largest ->
        conjoin
          [ advanceOffset (-1) zeroOffset === Nothing
          , advanceOffset 1 largest === Nothing
          , advanceOffset 2 zeroOffset === offsetFromInt 2
          ]

testSpanBounds :: IO Property
testSpanBounds = do
  source <- newSource (SourceName "span") "abc"
  pure $
    case (offsetFromInt 0, offsetFromInt 2, offsetFromInt 3, offsetFromInt 4) of
      (Just zero, Just two, Just three, Just four) ->
        conjoin
          [ property (mkSpan source zero three /= Nothing)
          , mkSpan source two zero === Nothing
          , mkSpan source zero four === Nothing
          ]
      _ -> counterexample "valid offset construction failed" False

testSpanMerging :: IO Property
testSpanMerging = do
  source <- newSource (SourceName "source") "abcd"
  otherName <- newSource (SourceName "other") "abcd"
  revised <- newSource (SourceName "source") "wxyz"
  duplicate <- newSource (SourceName "source") "abcd"
  pure $
    case (spanAt source 0 2, spanAt source 1 4, spanAt otherName 0 1, spanAt revised 0 4, spanAt duplicate 0 1) of
      (Just left, Just right, Just other, Just revision, Just duplicateSpan) ->
        conjoin
          [ case mergeSpans left right of
              Just merged ->
                conjoin
                  [ unOffset (spanStart merged) === 0
                  , unOffset (spanEnd merged) === 4
                  ]
              Nothing -> counterexample "same-snapshot spans did not merge" False
          , mergeSpans left other === Nothing
          , mergeSpans left revision === Nothing
          , mergeSpans left duplicateSpan === Nothing
          ]
      _ -> counterexample "test span construction failed" False

testZeroWidthSpans :: IO Property
testZeroWidthSpans = do
  source <- newSource (SourceName "zero") "abc"
  pure $
    case (offsetFromInt 3, zeroWidthSpan source =<< offsetFromInt 3) of
      (Just endOffset, Just atEnd) ->
        let atStart = emptySpan source
         in conjoin
              [ spanSource atStart === SourceName "zero"
              , spanStart atStart === zeroOffset
              , spanEnd atStart === zeroOffset
              , spanStart atEnd === endOffset
              , spanEnd atEnd === endOffset
              , property (not ("abc" `Text.isInfixOf` Text.pack (show atEnd)))
              ]
      _ -> counterexample "zero-width span construction failed" False

testSourceAccessors :: IO Property
testSourceAccessors = do
  source <- newSource (SourceName "accessor") "💡"
  pure
    ( conjoin
        [ sourceName source === SourceName "accessor"
        , sourceText source === "💡"
        , property (not ("💡" `Text.isInfixOf` Text.pack (show source)))
        ]
    )

propertySourceLength :: IO Property
propertySourceLength =
  pure $
    forAll shortText $ \value ->
      ioProperty $ do
        source <- newSource (SourceName "property") value
        pure (unOffset (sourceLength source) === Text.length value)

propertyValidOffsetsHavePositions :: IO Property
propertyValidOffsetsHavePositions =
  pure $
    forAll shortText $ \value ->
      ioProperty $ do
        source <- newSource (SourceName "property") value
        pure (counterexample (show value) (property (all (hasPosition source) [0 .. Text.length value])))

{-| A position is looked up in an index rather than counted to, and the two
    must agree everywhere.

    The index exists because counting cost what it skipped, and every caller
    asks per token. Replacing how every position in every diagnostic is worked
    out is worth pinning against the answer it replaced, especially at a
    carriage return followed by a newline, where a line does not begin twice
    even though a column returns to one twice. -}
propertyPositionMatchesCounting :: IO Property
propertyPositionMatchesCounting =
  pure $
    forAll lineyText $ \value ->
      ioProperty $ do
        source <- newSource (SourceName "counting") value
        let offsets = [0 .. Text.length value]
            disagrees offset =
              positionAt source offset /= Just (countedPosition value offset)
        pure
          ( counterexample
              (show (value, filter disagrees offsets))
              (property (not (any disagrees offsets)))
          )

{-| The position an offset has, worked out by walking to it — the rule the index
    is built from, written the slow and obvious way. -}
countedPosition :: Text -> Int -> Position
countedPosition value offset = go 1 1 False (Text.unpack (Text.take offset value))
 where
  go line column afterReturn remaining = case remaining of
    [] -> Position line column
    '\r' : rest -> go (line + 1) 1 True rest
    '\n' : rest
      | afterReturn -> go line 1 False rest
      | otherwise -> go (line + 1) 1 False rest
    _ : rest -> go line (column + 1) False rest

{-| Text with the line endings that matter in it, so the property meets them. -}
lineyText :: Gen Text
lineyText =
  Text.pack <$> resize 40 (listOf (elements "ab\n\r\t \1234"))

hasPosition :: Source -> Int -> Bool
hasPosition source value =
  case offsetFromInt value of
    Nothing -> False
    Just offset -> offsetPosition source offset /= Nothing

positionAt :: Source -> Int -> Maybe Position
positionAt source value = offsetFromInt value >>= offsetPosition source

spanAt :: Source -> Int -> Int -> Maybe Span
spanAt source start end = do
  startOffset <- offsetFromInt start
  endOffset <- offsetFromInt end
  mkSpan source startOffset endOffset

shortText :: Gen Text
shortText = do
  size <- chooseInt (0, 80)
  Text.pack <$> sequence (replicate size (toEnum <$> chooseInt (0, 127)))
