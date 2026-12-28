{-| @Test.Frontend.TemplateScopeSpec — names in exported templates and types
    resolve where they are declared, and record shapes a template nests are
    named by the module's own record declarations. -}
module Pudu.Frontend.TemplateScopeSpec
  ( templateScopeProperties
  ) where

import Data.List.NonEmpty (NonEmpty ((:|)))
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Compiler.Program (ProgramResult (..), compileProgramSourceOver)
import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText)
import Pudu.Frontend.Expand.Hygiene (dependencyQualifier, readableName)
import Pudu.Frontend.Syntax (ModuleName (ModuleName))
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

templateScopeProperties :: [(String, IO Property)]
templateScopeProperties =
  [ ("imported templates and types resolve their names where they are declared", testDeclarationScope)
  , ("record shapes a template nests are named by the module's record declarations", testShapeNames)
  , ("an inferred declared record stays an alias with or without template imports", testInferredAliasWithImports)
  , ("an exported template referencing a private local type is diagnosed at declaration", testExportedTemplatePrivateType)
  , ("typeof resolves both top-level const and function names", testTypeOfConst)
  , ("template default parameters can reference earlier parameters and generic records support algebra", testTelescopicDefaultsAndGenericRecords)
  , ("the Std.Types fixture checks with no diagnostics", testStdTypesFixture)
  , ("modules whose names differ only in `.` and `__` keep their own template names", testQualifierCollision)
  , ("a template declared twice, naming nothing, or comparing with a trait is refused", testWrittenMistakes)
  , ("dependency qualifiers are distinct and read back as their modules", testQualifierReadable)
  ]

-- Lib exports templates that name its own type, its own import, and a
-- parameter that shadows its own type; Shapes is a dependency only Lib imports.
overlay :: Map.Map FilePath Text
overlay =
  Map.fromList
    [ (root <> "/Shapes.pudu", Text.unlines ["module Shapes", "export type Circle = { radius: Int }"])
    , ( root <> "/Lib.pudu"
      , Text.unlines
          [ "module Lib"
          , "import Shapes as S"
          , "export type Label = { text: Str }"
          , "export template Named[T] { T & { label: Label } }"
          , "export template Drawn[T] { T & { shape: S.Circle } }"
          , "export template Wrap[Label] { { inner: Label } }"
          ]
      )
    , ( root <> "/Lib/Shape.pudu"
      , Text.unlines ["module Lib.Shape", "export type Inner = { a: Int }", "export template Boxed[T] { { item: T, inner: Inner } }"]
      )
    , ( root <> "/Lib__Shape.pudu"
      , Text.unlines ["module Lib__Shape", "export type Inner = { b: Str }", "export template Tagged[T] { { item: T, inner: Inner } }"]
      )
    ]

root :: FilePath
root = "/tmp/pudu-template-scope-overlay"

programCodes :: [Text] -> IO [Text]
programCodes ls = do
  src <- newSource (SourceName "Root.pudu") (Text.unlines ls)
  prog <- compileProgramSourceOver overlay root src
  pure (map (diagnosticCodeText . diagnosticCode) (programDiagnostics prog))

testDeclarationScope :: IO Property
testDeclarationScope = do
  withoutImport <- programCodes
    [ "module Root"
    , "import Std.Types.Web {RouteResponse}"
    , "type User = { id: Int }"
    , "type Reply = RouteResponse[User]"
    , "export fn code(r: Reply) -> Int { r.status.code }"
    ]
  otherAlias <- programCodes
    [ "module Root"
    , "import Std.Http as H"
    , "import Std.Types.Web as W"
    , "type User = { id: Int }"
    , "type Reply = W.RouteResponse[User]"
    , "export fn run() -> Int {"
    , "  let r = Reply{status: H.Status{code: 200, reason: \"OK\"}, headers: [], data: Some(User{id: 7}), error: None}"
    , "  r.status.code"
    , "}"
    ]
  exportedTypeFields <- programCodes
    [ "module Root"
    , "import Std.Http.Server.Route as R"
    , "import Std.Types.Web {WithRouteContext}"
    , "type Session = { user: Str }"
    , "type Ctx = WithRouteContext[Session]"
    , "export fn target(c: Ctx) -> Str { c.message.target }"
    ]
  ownNames <- programCodes
    [ "module Root"
    , "import Lib {Named, Drawn, Wrap}"
    , "type Label = { x: Int }"
    , "type Base = { id: Int }"
    , "type N = Named[Base]"
    , "type D = Drawn[Base]"
    , "type W = Wrap[Int]"
    , "export fn read(n: N, d: D, w: W) -> Int { n.label.text.length() + d.shape.radius + w.inner }"
    ]
  pure $ conjoin
    [ counterexample "a default names Std.Http without the importer importing it" (withoutImport === [])
    , counterexample "the importer may call Std.Http anything" (otherAlias === [])
    , counterexample "an imported type's fields keep their declaring module's names" (exportedTypeFields === [])
    , counterexample "own types, own imports, and shadowing parameters resolve as declared" (ownNames === [])
    ]

testShapeNames :: IO Property
testShapeNames = do
  declaredAfter <- programCodes
    [ "module Root"
    , "import Std.Types.Ui {FormState, FieldErrorMap, FieldFlagMap}"
    , "type Model = { name: Str, age: Int }"
    , "type Form = FormState[Model]"
    , "export fn run() -> Int {"
    , "  let clean = Flags{name: false, age: false}"
    , "  let f = Form{values: Model{name: \"a\", age: 3}, errors: Errs{name: None, age: None}, touched: clean, dirty: clean, submitting: false, valid: true}"
    , "  f.values.age"
    , "}"
    , "type Errs = FieldErrorMap[Model]"
    , "type Flags = FieldFlagMap[Model]"
    ]
  written <- programCodes
    [ "module Root"
    , "import Std.Types.Logic {Envelope}"
    , "type Meta = { ts: Int }"
    , "type Other = { ts: Int }"
    , "type Event = Envelope[Str]"
    , "export fn run() -> Int { Event{kind: \"k\", payload: \"p\", meta: Meta{ts: 1}}.meta.ts }"
    ]
  distinct <- programCodes
    [ "module Root"
    , "import Std.Types.Logic {Envelope}"
    , "type Meta = { ts: Int }"
    , "type Other = { ts: Int }"
    , "type Event = Envelope[Str]"
    , "export fn run() -> Int { Event{kind: \"k\", payload: \"p\", meta: Other{ts: 1}}.meta.ts }"
    ]
  refinement <- programCodes
    [ "module Root"
    , "import Std.Types.Logic {Envelope, Boxed}"
    , "type Port = Int where self >= 1"
    , "type Event = Envelope[Str, Boxed[Int]]"
    , "export fn run() -> Int {"
    , "  match tryPort(1) {"
    , "    case Ok(p) => Event{kind: \"k\", payload: \"p\", meta: p}.meta.value"
    , "    case Err(_) => 0"
    , "  }"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "declarations after the use name the nested shapes" (declaredAfter === [])
    , counterexample "a written record names a template's nested shape" (written === [])
    , counterexample "two written records with one shape stay distinct types" (distinct === ["E3001"])
    , counterexample "a refinement type never names a generated shape" (refinement === ["E3001"])
    ]

testStdTypesFixture :: IO Property
testStdTypesFixture = do
  let path = "test-fixtures/stdlib/StdTypesAll.pudu"
  text <- TextIO.readFile path
  src <- newSource (SourceName (Text.pack path)) text
  prog <- compileProgramSourceOver Map.empty "test-fixtures/stdlib" src
  let codes = map (diagnosticCodeText . diagnosticCode) (programDiagnostics prog)
  pure (counterexample (show (programDiagnostics prog)) (codes === []))

testQualifierCollision :: IO Property
testQualifierCollision = do
  codes <- programCodes
    [ "module Root"
    , "import Lib.Shape as S"
    , "import Lib__Shape as T"
    , "type X = S.Boxed[Int]"
    , "type Y = T.Tagged[Int]"
    , "export fn run() -> Int {"
    , "  let x = X{item: 1, inner: S.Inner{a: 1}}"
    , "  let y = Y{item: 2, inner: T.Inner{b: \"s\"}}"
    , "  x.inner.a + y.item"
    , "}"
    ]
  pure (counterexample "each template keeps its own module's Inner" (codes === []))

testQualifierReadable :: IO Property
testQualifierReadable = do
  let dotted = ModuleName ("Lib" :| ["Shape"])
      joined = ModuleName ("Lib__Shape" :| [])
      edged = ModuleName ("_Lib_" :| ["Shape_"])
  pure $ conjoin
    [ counterexample "Lib.Shape and Lib__Shape differ" (dependencyQualifier dotted /= dependencyQualifier joined)
    , readableName (dependencyQualifier dotted <> ".Inner") === "Lib.Shape.Inner"
    , readableName (dependencyQualifier joined <> ".Inner") === "Lib__Shape.Inner"
    , readableName (dependencyQualifier edged <> ".T") === "_Lib_.Shape_.T"
    ]

testInferredAliasWithImports :: IO Property
testInferredAliasWithImports = do
  withoutImports <- programCodes
    [ "module Root"
    , "type Address = { city: Str }"
    , "template Elem[T] { T extends Array[infer E] ? E : Never }"
    , "type City = Elem[Array[Address]]"
    , "export fn main() -> Int {"
    , "  let c: City = Address{ city: \"Lima\" }"
    , "  0"
    , "}"
    ]
  withImports <- programCodes
    [ "module Root"
    , "import Std.Types {Pick}"
    , "type Address = { city: Str }"
    , "template Elem[T] { T extends Array[infer E] ? E : Never }"
    , "type City = Elem[Array[Address]]"
    , "export fn main() -> Int {"
    , "  let c: City = Address{ city: \"Lima\" }"
    , "  0"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "inferred alias checks clean without imports" (withoutImports === [])
    , counterexample "inferred alias stays an alias when template imports are present" (withImports === [])
    ]

testExportedTemplatePrivateType :: IO Property
testExportedTemplatePrivateType = do
  badCodes <- programCodes
    [ "module Root"
    , "type Inner = { a: Int }"
    , "export template Boxed[T] { { item: T, inner: Inner } }"
    , "export fn main() -> Int { 0 }"
    ]
  okCodes <- programCodes
    [ "module Root"
    , "export type Inner = { a: Int }"
    , "export template Boxed[T] { { item: T, inner: Inner } }"
    , "export fn main() -> Int { 0 }"
    ]
  pure $ conjoin
    [ counterexample "exported template referencing private type reports E1071" (badCodes === ["E1071"])
    , counterexample "exported template referencing exported type checks clean" (okCodes === [])
    ]

testTypeOfConst :: IO Property
testTypeOfConst = do
  constCodes <- programCodes
    [ "module Root"
    , "const PORT: Int = 8080"
    , "type Port = typeof PORT"
    , "fn greet(n: Int) -> Str { \"hi\" }"
    , "type Greet = typeof greet"
    , "type GreetRet = ReturnType[Greet]"
    , "export fn main() -> Int {"
    , "  let p: Port = 42"
    , "  let g: GreetRet = \"ok\""
    , "  p + g.length()"
    , "}"
    ]
  pure (counterexample "typeof resolves uppercase const and lowercase fn" (constCodes === []))

testWrittenMistakes :: IO Property
testWrittenMistakes = do
  twice <- programCodes ["module Root", "template Same[T] { Option[T] }", "template Same[T] { Array[T] }"]
  unused <- programCodes ["module Root", "template Broken[T] { Missing[T] }"]
  ownTrait <- programCodes
    ["module Root", "trait Shape { fn area(self: &Self) -> Int }", "template HasArea[T] { T extends Shape ? Int : Str }"]
  sound <- programCodes
    [ "module Root"
    , "type Pair = { left: Int, right: Int }"
    , "template Kept[T] { T extends Pair ? Int : Str }"
    , "template Later[T] { Earlier[T] }"
    , "template Earlier[T] { Option[T] }"
    , "template Inner[T] { T extends Array[infer E] ? E : T }"
    , "template Flags[T] { { for K in keyof T => K: Bool } }"
    ]
  pure $ conjoin
    [ counterexample "a second template of one name" (twice === ["E2001"])
    , counterexample "an unused template is still checked" (unused === ["E2011"])
    , counterexample "a trait is no type to compare with" (ownTrait === ["E1081"])
    , counterexample "parameters, bindings, and templates in any order are names" (sound === [])
    ]

testTelescopicDefaultsAndGenericRecords :: IO Property
testTelescopicDefaultsAndGenericRecords = do
  telescopic <- programCodes
    [ "module Root"
    , "template Pair[A, B = A] { (A, B) }"
    , "type Same = Pair[Int]"
    , "export fn main() -> Int {"
    , "  let p: Same = (1, 2)"
    , "  p[0] + p[1]"
    , "}"
    ]
  genericAlgebra <- programCodes
    [ "module Root"
    , "type Box[T] = { item: T, label: Str }"
    , "type IntBox = Box[Int]"
    , "type JustItem = Box[Int] only { item }"
    , "type WithoutLabel = Box[Str] without { label }"
    , "export fn main() -> Int {"
    , "  let b: IntBox = Box{ item: 3, label: \"ok\" }"
    , "  let j = JustItem{ item: 7 }"
    , "  let w = WithoutLabel{ item: \"hi\" }"
    , "  b.item + j.item + w.item.length()"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "template default parameter references earlier parameter" (telescopic === [])
    , counterexample "generic records support only/without while plain alias stays an alias" (genericAlgebra === [])
    ]
