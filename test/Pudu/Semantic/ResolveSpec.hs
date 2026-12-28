module Pudu.Semantic.ResolveSpec (resolveProperties) where

import Data.List (sort)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (CompileResult (..), FrontendResult (..), runCompile, runFrontend)
import Pudu.Diagnostic (Diagnostic, diagnosticCode, diagnosticCodeText, diagnosticRelated)
import Pudu.Semantic (Resolution (..), Symbol (..), resolveModule)
import Pudu.Semantic.ScopeIndex (emptyScopeIndex)
import Pudu.Semantic.VariantNamespaceSpec (variantNamespaceProperties)
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

resolveProperties :: [(String, IO Property)]
resolveProperties = variantNamespaceProperties <>
  [ ("module declarations resolve regardless of order", testOrderIndependence)
  , ("wired-in types resolve without an import", testBuiltins)
  , ("the prelude is implicitly imported and explicitly replaceable", testPrelude)
  , ("locals bind after their initializer", testBindingOrder)
  , ("parameters and defaults resolve left to right", testParameters)
  , ("duplicate declarations report E2001 with the first span", testDuplicates)
  , ("unresolved names report E2010 and E2011", testUnresolved)
  , ("type-only names are not runtime values", testTypeOnlyValues)
  , ("generic parameters and Self resolve inside their declaration", testGenerics)
  , ("patterns bind names for their arm only", testPatterns)
  , ("shadowing warns only for the documented origins", testShadowing)
  , ("imports bind external names in both namespaces", testImports)
  , ("exports list only public module declarations", testExports)
  , ("a parse error suppresses resolution entirely", testParseErrorGate)
  , ("derive traits and requests resolve like other references", testDeriveReferences)
  , ("unknown derive names resolve nowhere", testDeriveUnknown)
  , ("loop where-subjects bind rigidly for the loop", testLoopBinders)
  , ("unbound loop variables still diagnose", testLoopFreeVariable)
  , ("loop binders do not leak outward", testLoopNoLeak)
  , ("derive members are not callable", testDeriveNotCallable)
  , ("reflection outside derives is E2018", testMetaRefused)
  , ("reflection inside derives resolves", testMetaAllowed)
  , ("reflection refusal follows imports, not spelling", testMetaAlias)
  , ("reflection in type positions is refused", testMetaTypePosition)
  , ("unknown qualifiers keep their own diagnostic", testMetaUnknown)
  ]

testOrderIndependence :: IO Property
testOrderIndependence = do
  result <- resolve
    [ "module M"
    , "fn first() -> Int { second() }"
    , "fn second() -> Int { MAX }"
    , "const MAX: Int = 1"
    ]
  pure $ conjoin
    [ codes result === []
    , counterexample "every name resolved" (referenceCount result === 5)
    ]

testBuiltins :: IO Property
testBuiltins = do
  result <- resolve
    [ "module M"
    , "fn sizes(a: Int64, b: Str, c: Option[Bool]) -> Int64 { a }"
    ]
  unknown <- resolve
    [ "module M"
    , "fn missing(a: List) -> Int { a }"
    ]
  pure $ conjoin
    [ codes result === []
    , counterexample "library types are not builtin" (codes unknown === ["E2011"])
    ]

testPrelude :: IO Property
testPrelude = do
  implicit <- resolve
    [ "module M"
    , "fn stop[T: Send](value: T) -> Never { panic(\"stopped\") }"
    ]
  shadowed <- resolve
    [ "module M"
    , "trait Send {"
    , "  fn send(self: &Self) -> Bool"
    , "}"
    , "fn use[T: Send](value: T) -> Bool { true }"
    ]
  suppressed <- resolve
    [ "module M"
    , "import Core.Prelude {Drop}"
    , "fn stop[T: Send](value: T) -> Bool { true }"
    ]
  explicit <- resolve
    [ "module M"
    , "import Core.Prelude {Send}"
    , "fn stop[T: Send](value: T) -> Bool { true }"
    ]
  pure $ conjoin
    [ counterexample "prelude names resolve implicitly" (codes implicit === [])
    , counterexample "a module may declare its own version silently"
        (codes shadowed === [])
    , counterexample "an explicit prelude import suppresses the implicit one"
        (codes suppressed === ["E2011"])
    , counterexample "an explicit prelude import supplies what it names"
        (codes explicit === [])
    ]

testBindingOrder :: IO Property
testBindingOrder = do
  selfReference <- resolve
    [ "module M"
    , "fn run() -> Int {"
    , "  let value = value"
    , "  value"
    , "}"
    ]
  sequential <- resolve
    [ "module M"
    , "fn run() -> Int {"
    , "  let first = 1"
    , "  let second = first"
    , "  second"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "an initializer cannot see its own binding"
        (codes selfReference === ["E2010"])
    , codes sequential === []
    ]

testParameters :: IO Property
testParameters = do
  forward <- resolve
    [ "module M"
    , "fn ok(a: Int, b: Int = a) -> Int { b }"
    ]
  backward <- resolve
    [ "module M"
    , "fn bad(a: Int = b, b: Int) -> Int { a }"
    ]
  pure $ conjoin
    [ counterexample "a default sees earlier parameters" (codes forward === [])
    , counterexample "a default cannot see later parameters" (codes backward === ["E2010"])
    ]

testDuplicates :: IO Property
testDuplicates = do
  moduleLevel <- resolve
    [ "module M"
    , "fn run() -> Int { 1 }"
    , "fn run() -> Int { 2 }"
    ]
  blockLevel <- resolve
    [ "module M"
    , "fn run() -> Int {"
    , "  let a = 1"
    , "  let a = 2"
    , "  a"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "module duplicate" (codes moduleLevel === ["E2001"])
    , counterexample "the first declaration is attached" (relatedCount moduleLevel === 1)
    , counterexample "block duplicate is a redeclaration in one frame"
        (codes blockLevel === ["E2001"])
    ]

testUnresolved :: IO Property
testUnresolved = do
  value <- resolve
    [ "module M"
    , "fn run() -> Int { missing }"
    ]
  typeName <- resolve
    [ "module M"
    , "fn run() -> Missing { 1 }"
    ]
  pure $ conjoin
    [ codes value === ["E2010"]
    , codes typeName === ["E2011"]
    ]

testTypeOnlyValues :: IO Property
testTypeOnlyValues = do
  builtin <- resolve
    [ "module M"
    , "fn run() -> Int {"
    , "  let value = Int32"
    , "  0"
    , "}"
    ]
  prelude <- resolve ["module M", "fn run() -> Int { Sync(1) }"]
  declared <- resolve
    [ "module M"
    , "type Local = { value: Int }"
    , "fn run() -> Int { Local(1) }"
    ]
  record <- resolve
    [ "module M"
    , "type Point = { x: Int }"
    , "fn run() -> Point { Point { x: 1 } }"
    ]
  variant <- resolve
    [ "module M"
    , "type Shape = Circle | Square"
    , "fn run() -> Shape { Shape.Circle }"
    ]
  pure $ conjoin
    [ counterexample "a wired-in type is not a value" (codes builtin === ["E2010"])
    , counterexample "an implicit-prelude type is not callable" (codes prelude === ["E2010"])
    , counterexample "a declared type is not callable" (codes declared === ["E2010"])
    , counterexample "record construction keeps its type head" (codes record === [])
    , counterexample "qualified variants keep their type head" (codes variant === [])
    ]

testGenerics :: IO Property
testGenerics = do
  generic <- resolve
    [ "module M"
    , "fn identity[T](value: T) -> T { value }"
    ]
  leaked <- resolve
    [ "module M"
    , "fn identity[T](value: T) -> T { value }"
    , "fn other(value: T) -> Int { 1 }"
    ]
  traitSelf <- resolve
    [ "module M"
    , "trait Show {"
    , "  fn show(self: &Self) -> Str"
    , "}"
    ]
  pure $ conjoin
    [ codes generic === []
    , counterexample "a generic parameter does not leak" (codes leaked === ["E2011"])
    , counterexample "Self is bound inside a trait" (codes traitSelf === [])
    ]

testPatterns :: IO Property
testPatterns = do
  armScoped <- resolve
    [ "module M"
    , "type Outcome = Ok(Int) | Err(Str)"
    , "fn run(value: Outcome) -> Int {"
    , "  match value {"
    , "    case Outcome.Ok(inner) => inner"
    , "    case Outcome.Err(_) => 0"
    , "  }"
    , "}"
    ]
  leaked <- resolve
    [ "module M"
    , "type Outcome = Ok(Int) | Err(Str)"
    , "fn run(value: Outcome) -> Int {"
    , "  match value {"
    , "    case Outcome.Ok(inner) => inner"
    , "    case Outcome.Err(_) => 0"
    , "  }"
    , "  inner"
    , "}"
    ]
  iteration <- resolve
    [ "module M"
    , "fn run(items: Option[Int]) -> Int {"
    , "  for item in items {"
    , "    let doubled = item"
    , "  }"
    , "  0"
    , "}"
    ]
  ifLetScoped <- resolve
    [ "module M"
    , "fn run(value: Option[Int]) -> Int {"
    , "  if let Some(inner) = value { inner } else { 0 }"
    , "}"
    ]
  ifLetLeaked <- resolve
    [ "module M"
    , "fn run(value: Option[Int]) -> Int {"
    , "  if let Some(inner) = value { inner } else { 0 }"
    , "  inner"
    , "}"
    ]
  ifLetElseLeak <- resolve
    [ "module M"
    , "fn run(value: Option[Int]) -> Int {"
    , "  if let Some(inner) = value { inner } else { inner }"
    , "}"
    ]
  pure $ conjoin
    [ codes armScoped === []
    , counterexample "an arm binding does not escape" (codes leaked === ["E2010"])
    , codes iteration === []
    , counterexample "if let binds inside its success block" (codes ifLetScoped === [])
    , counterexample "an if let binding does not escape" (codes ifLetLeaked === ["E2010"])
    , counterexample "an if let binding is absent from else" (codes ifLetElseLeak === ["E2010"])
    ]

testShadowing :: IO Property
testShadowing = do
  immutable <- resolve
    [ "module M"
    , "fn run() -> Int {"
    , "  let value = 1"
    , "  {"
    , "    let value = 2"
    , "    value"
    , "  }"
    , "}"
    ]
  parameter <- resolve
    [ "module M"
    , "fn run(value: Int) -> Int {"
    , "  {"
    , "    let value = 2"
    , "    value"
    , "  }"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "immutable shadowing is silent" (codes immutable === [])
    , counterexample "shadowing a parameter warns" (codes parameter === ["W2001"])
    ]

testImports :: IO Property
testImports = do
  aliased <- resolve
    [ "module M"
    , "import Core.Io as Io"
    , "fn run() -> Int { Io.read() }"
    ]
  selected <- resolve
    [ "module M"
    , "import Core.Text {Builder, trim}"
    , "fn run(value: Builder) -> Int { trim(value) }"
    ]
  conflicting <- resolve
    [ "module M"
    , "import Core.Text {trim}"
    , "fn trim() -> Int { 1 }"
    ]
  pure $ conjoin
    [ codes aliased === []
    , counterexample "a selection binds both namespaces" (codes selected === [])
    , counterexample "an import collides with a declaration" (codes conflicting === ["E2001"])
    ]

testExports :: IO Property
testExports = do
  result <- resolve
    [ "module M"
    , "export const PUBLIC: Int = 1"
    , "const PRIVATE: Int = 2"
    , "export fn shown() -> Int { 1 }"
    , "fn hidden() -> Int { 2 }"
    , "export type Shape = { side: Int }"
    ]
  pure (exportNames result === sort ["PUBLIC", "shown", "Shape"])

testParseErrorGate :: IO Property
testParseErrorGate = do
  result <- compile ["module M", "fn broken( {"]
  pure $ conjoin
    [ counterexample "no resolution runs" (property (compileResolution result == Nothing))
    , counterexample "no semantic diagnostics"
        (property (all isParseCode (compileDiagnostics result)))
    ]

isParseCode :: Diagnostic -> Bool
isParseCode value = Text.isPrefixOf "E1" (diagnosticCodeText (diagnosticCode value))

testDeriveReferences :: IO Property
testDeriveReferences = do
  result <- resolve
    [ "module M"
    , "trait Encode { fn encode(self: &Self) -> Str }"
    , "derive Encode for T: Record {"
    , "  fn encode(self: &T) -> Str { \"\" }"
    , "}"
    , "derive impl Encode for Line"
    , "type Line = { sku: Str }"
    , "type Order = { id: Int } derives Encode"
    ]
  pure $ counterexample "no resolution errors" (property (all (not . isResolveCode) (snd result)))
 where
  isResolveCode value =
    let code = diagnosticCodeText (diagnosticCode value)
     in code == "E2010" || code == "E2011"

testDeriveUnknown :: IO Property
testDeriveUnknown = do
  clause <- resolve
    [ "module M"
    , "type Order = { id: Int } derives Nope"
    ]
  definition <- resolve
    [ "module M"
    , "derive Nope for T: Record {"
    , "}"
    ]
  request <- resolve
    [ "module M"
    , "derive impl Nope for Line"
    , "type Line = { sku: Str }"
    ]
  requestTarget <- resolve
    [ "module M"
    , "trait Encode { fn encode(self: &Self) -> Str }"
    , "derive impl Encode for Missing"
    ]
  pure $ conjoin
    [ counterexample "clause trait unknown" (codes clause === ["E2011"])
    , counterexample "definition trait unknown" (codes definition === ["E2011"])
    , counterexample "request trait unknown, target known" (codes request === ["E2011"])
    , counterexample "request target unknown" (codes requestTarget === ["E2011"])
    ]

testLoopBinders :: IO Property
testLoopBinders = do
  result <- resolve
    [ "module M"
    , "trait Encode { fn encode(self: &Self) -> Str }"
    , "fn run(items: Array[Option[Int]]) -> Int {"
    , "  var total = 0"
    , "  comptime for field: Option[F] in items where F: Encode {"
    , "    total = total + 1"
    , "  }"
    , "  total"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "no resolution errors" (property (all (not . isResolveCode) (snd result)))
    , counterexample "checker names its missing phase" (property ("E3090" `elem` codes result))
    ]
 where
  isResolveCode value =
    let code = diagnosticCodeText (diagnosticCode value)
     in code == "E2010" || code == "E2011"

testLoopFreeVariable :: IO Property
testLoopFreeVariable = do
  result <- resolve
    [ "module M"
    , "trait Encode { fn encode(self: &Self) -> Str }"
    , "fn run(items: Array[Int]) -> Int {"
    , "  var total = 0"
    , "  comptime for field: Option[G] in items where F: Encode {"
    , "    total = total + 1"
    , "  }"
    , "  total"
    , "}"
    ]
  pure $ counterexample "unbound G reported" (property ("E2011" `elem` codes result))

testLoopNoLeak :: IO Property
testLoopNoLeak = do
  result <- resolve
    [ "module M"
    , "trait Encode { fn encode(self: &Self) -> Str }"
    , "fn run(items: Array[Int]) -> Int {"
    , "  var total = 0"
    , "  comptime for field: Option[F] in items where F: Encode {"
    , "    total = total + 1"
    , "  }"
    , "  F"
    , "}"
    ]
  pure $ counterexample "F is not a value outside" (property ("E2010" `elem` codes result))

testDeriveNotCallable :: IO Property
testDeriveNotCallable = do
  result <- resolve
    [ "module M"
    , "trait Encode { fn encode(self: &Self) -> Str }"
    , "derive Encode for T: Record {"
    , "  fn encode(self: &T) -> Str { \"\" }"
    , "}"
    , "fn run() -> Str { encode(\"x\") }"
    ]
  pure $ counterexample "member not in scope" (property ("E2010" `elem` codes result))

testMetaRefused :: IO Property
testMetaRefused = do
  result <- resolve
    [ "module M"
    , "import Std.Meta as Meta"
    , "fn run() -> Str {"
    , "  Meta.nameOf[Int]()"
    , "}"
    ]
  pure $ counterexample "E2018 once" (codes result === ["E2018"])

testMetaAllowed :: IO Property
testMetaAllowed = do
  result <- resolveOnly
    [ "module M"
    , "import Std.Meta as Meta"
    , "trait Tag { fn tag(self: &Self) -> Str }"
    , "derive Tag for T: Record {"
    , "  fn tag(self: &T) -> Str {"
    , "    Meta.nameOf[T]()"
    , "  }"
    , "}"
    ]
  pure $ counterexample ("codes: " <> show (codes result)) (property (all (not . isResolveCode) (snd result)))
 where
  isResolveCode value =
    let code = diagnosticCodeText (diagnosticCode value)
     in code == "E2010" || code == "E2011" || code == "E2018"

testMetaAlias :: IO Property
testMetaAlias = do
  aliased <- resolve
    [ "module M"
    , "import Std.Meta as M"
    , "fn run() -> Str {"
    , "  M.nameOf[Int]()"
    , "}"
    ]
  other <- resolve
    [ "module M"
    , "import Std.Text as Meta"
    , "fn run(value: Str) -> Int {"
    , "  Meta.length(value)"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "aliased reflection refused" (codes aliased === ["E2018"])
    , counterexample "other modules untouched" (property (all (/= "E2018") (codes other)))
    ]

testMetaTypePosition :: IO Property
testMetaTypePosition = do
  result <- resolve
    [ "module M"
    , "import Std.Meta as Meta"
    , "fn run(value: Meta.Field[Int, Int]) -> Int {"
    , "  0"
    , "}"
    ]
  pure $ counterexample "E2018 in types" (codes result === ["E2018"])

testMetaUnknown :: IO Property
testMetaUnknown = do
  result <- resolve
    [ "module M"
    , "fn run() -> Str {"
    , "  Meta.nameOf[Int]()"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "unknown qualifier reported" (property ("E2010" `elem` codes result))
    , counterexample "no refusal without import" (property (all (/= "E2018") (codes result)))
    ]

resolveOnly :: [Text] -> IO (Resolution, [Diagnostic])
resolveOnly lines' = do
  source <- newSource (SourceName "resolve.pudu") (Text.unlines lines')
  let frontend = runFrontend source
  pure $ case frontendModule frontend of
    Nothing -> (emptyResolution, frontendDiagnostics frontend)
    Just parsed -> resolveModule parsed

resolve :: [Text] -> IO (Resolution, [Diagnostic])
resolve inputLines = do
  result <- compile inputLines
  pure (maybe emptyResolution id (compileResolution result), compileDiagnostics result)

emptyResolution :: Resolution
emptyResolution =
  Resolution{resolutionSymbols = [], resolutionReferences = [], resolutionExports = [], resolutionScopes = emptyScopeIndex}

compile :: [Text] -> IO CompileResult
compile inputLines = do
  source <- newSource (SourceName "resolve.pudu") (Text.unlines inputLines)
  runCompile source

codes :: (Resolution, [Diagnostic]) -> [Text]
codes (_, diagnostics) = map (diagnosticCodeText . diagnosticCode) diagnostics

relatedCount :: (Resolution, [Diagnostic]) -> Int
relatedCount (_, diagnostics) = sum (map (length . diagnosticRelated) diagnostics)

referenceCount :: (Resolution, [Diagnostic]) -> Int
referenceCount (resolution, _) = length (resolutionReferences resolution)

exportNames :: (Resolution, [Diagnostic]) -> [Text]
exportNames (resolution, _) = sort (map symbolName (resolutionExports resolution))
