{-| @Test.Frontend.DeepTemplateSpec — `DeepOptional`, `DeepRequired`,
    `DeepReadonly` and `DeepMutable` reach records through `Array`, `Option`
    and tuple elements in every position, wrap a field in `Option` once, undo
    each other on a type with no `Option` field, and stop at a record that
    contains itself. A record shape they name appears in diagnostics as its
    fields. -}
module Pudu.Frontend.DeepTemplateSpec
  ( deepTemplateProperties
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (CompileResult (..), runCompile)
import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText, diagnosticMessage)
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, once, (===))

deepTemplateProperties :: [(String, IO Property)]
deepTemplateProperties =
  [ ("deep templates reach records inside array fields and wrap Option once", testDeepThroughArrays)
  , ("deep templates stop at a record that contains itself", testDeepCycles)
  , ("deep templates reach records inside Option, Array and tuples for all four templates", testDeepThroughWrappers)
  , ("a generated record shape appears in diagnostics as its fields", testGeneratedShapeDiagnostics)
  ]

compileCodes :: [Text] -> IO [Text]
compileCodes body = do
  src <- newSource (SourceName "deep-template-spec.pudu") (Text.unlines (prelude <> body))
  res <- runCompile src
  pure (map (diagnosticCodeText . diagnosticCode) (compileDiagnostics res))

-- `OptItem`, `ReqItem` and `Leaf` name the shapes the templates generate.
prelude :: [Text]
prelude =
  [ "module M"
  , "type Item = { p: Int, q: Option[Str] }"
  , "type Bag = { items: Array[Item], mut n: Int, tag: Option[Str] }"
  , "type OptItem = { p: Option[Int], q: Option[Str] }"
  , "type ReqItem = { p: Int, q: Str }"
  , "type Leaf = { p: Int }"
  , "type Plain = { leaves: Array[Leaf], n: Int }"
  , "type OptBag = DeepOptional[Bag]"
  , "type OptOptBag = DeepOptional[DeepOptional[Bag]]"
  , "type ReqBag = DeepRequired[Bag]"
  , "type Back = DeepRequired[DeepOptional[Plain]]"
  ]

testDeepThroughArrays :: IO Property
testDeepThroughArrays = do
  okCodes <- compileCodes
    [ "fn read(o: OptBag, oo: OptOptBag, r: ReqBag, b: Back) -> Int {"
    , "  let _a: Option[Array[OptItem]] = o.items"
    , "  let _t: Option[Str] = o.tag"
    , "  let _c: Option[Array[OptItem]] = oo.items"
    , "  let _d: Option[Str] = oo.tag"
    , "  let _e: Array[ReqItem] = r.items"
    , "  let _f: Str = r.tag"
    , "  let _g: Array[Leaf] = b.leaves"
    , "  let _h: Int = b.n"
    , "  0"
    , "}"
    , "fn main() -> Int {"
    , "  0"
    , "}"
    ]
  untouchedElement <- compileCodes
    [ "fn read(o: OptBag) -> Int {"
    , "  let _a: Option[Array[Item]] = o.items"
    , "  0"
    , "}"
    , "fn main() -> Int {"
    , "  0"
    , "}"
    ]
  doubleWrap <- compileCodes
    [ "fn read(o: OptBag) -> Int {"
    , "  let _t: Option[Option[Str]] = o.tag"
    , "  0"
    , "}"
    , "fn main() -> Int {"
    , "  0"
    , "}"
    ]
  pure $ once $ conjoin
    [ counterexample "array elements, single wrap and the round trip all check" (okCodes === [])
    , counterexample "an array field's element is made optional too" (untouchedElement === ["E3001"])
    , counterexample "an Option field is not wrapped again" (doubleWrap === ["E3001"])
    ]

-- A record reached again through its own fields is left as written, so the
-- walk ends: `kids` keeps `Menu`, and `parent` loses only its `Option`.
testDeepCycles :: IO Property
testDeepCycles = do
  codes <- compileCodes
    [ "type Menu = { title: Str, kids: Array[Menu] }"
    , "type Node = { label: Option[Str], parent: Option[Node], children: Array[Node] }"
    , "type OptMenu = DeepOptional[Menu]"
    , "type ReqNode = DeepRequired[Node]"
    , "fn read(m: OptMenu, n: ReqNode) -> Int {"
    , "  let _k: Option[Array[Menu]] = m.kids"
    , "  let _t: Option[Str] = m.title"
    , "  let _p: Node = n.parent"
    , "  let _c: Array[Node] = n.children"
    , "  let _l: Str = n.label"
    , "  0"
    , "}"
    , "fn main() -> Int {"
    , "  0"
    , "}"
    ]
  pure $ once $ counterexample "recursive records expand once and keep their self references" (codes === [])

-- `FrozenItem`, `LiveItem` and `OptItem` name the shapes the templates give
-- `Item` inside `Array` and `Option`; a field still holding `Item` fails.
testDeepThroughWrappers :: IO Property
testDeepThroughWrappers = do
  ok <- wrapperCodes okBody
  frozenStillItem <- wrapperCodes ["  let _f = Frozen{items: [Item{code: 1, note: \"a\"}], first: None}", "  0"]
  optStillItem <- wrapperCodes ["  let _o = Opt{items: None, first: Some(Item{code: 1, note: \"a\"})}", "  0"]
  pure $ once $ conjoin
    [ counterexample "all four templates reach records inside Array, Option and tuples" (ok === [])
    , counterexample "DeepReadonly replaces Item inside Array" (frozenStillItem === ["E3001"])
    , counterexample "DeepOptional replaces Item inside Option" (optStillItem === ["E3001"])
    ]
 where
  okBody =
    [ "  let _f = Frozen{items: [FrozenItem{code: 1, note: \"a\"}], first: Some(FrozenItem{code: 2, note: \"b\"})}"
    , "  let _l = Live{items: [LiveItem{code: 1, note: \"a\"}], first: Some(LiveItem{code: 2, note: \"b\"})}"
    , "  let _o = Opt{items: Some([OptItem{code: None, note: Some(\"x\")}]), first: Some(OptItem{code: Some(1), note: None})}"
    , "  let _r = Req{items: [Item{code: 1, note: \"a\"}], first: Item{code: 2, note: \"b\"}}"
    , "  let _n = FrozenNode{label: \"a\", next: None}"
    , "  let _t = FrozenPair{pair: (FrozenItem{code: 1, note: \"a\"}, 1)}"
    , "  let _p = OptPair{pair: Some((OptItem{code: None, note: None}, 1))}"
    , "  0"
    ]

wrapperCodes :: [Text] -> IO [Text]
wrapperCodes body = do
  src <- newSource (SourceName "deep-wrapper-spec.pudu") (Text.unlines (wrapperPrelude <> ["fn main() -> Int {"] <> body <> ["}"]))
  res <- runCompile src
  pure (map (diagnosticCodeText . diagnosticCode) (compileDiagnostics res))
 where
  wrapperPrelude =
    [ "module M"
    , "type Item = { code: Int, mut note: Str }"
    , "type FrozenItem = { code: Int, note: Str }"
    , "type LiveItem = { mut code: Int, mut note: Str }"
    , "type OptItem = { code: Option[Int], mut note: Option[Str] }"
    , "type Base = { items: Array[Item], first: Option[Item] }"
    , "type Frozen = DeepReadonly[Base]"
    , "type Live = DeepMutable[Base]"
    , "type Opt = DeepOptional[Base]"
    , "type Req = DeepRequired[Base]"
    , "type Node = { mut label: Str, next: Option[Node] }"
    , "type FrozenNode = DeepReadonly[Node]"
    , "type Pair = { pair: (Item, Int) }"
    , "type FrozenPair = DeepReadonly[Pair]"
    , "type OptPair = DeepOptional[Pair]"
    ]

-- No declaration names `{ a: Int }` or `{ inner: { a: Int } }`, so both are generated.
testGeneratedShapeDiagnostics :: IO Property
testGeneratedShapeDiagnostics = do
  src <- newSource (SourceName "generated-shape-spec.pudu") (Text.unlines generated)
  res <- runCompile src
  let messages = map diagnosticMessage (compileDiagnostics res)
  pure $ once $ conjoin
    [ counterexample "a generated shape is shown as its fields" (messages === expected)
    , counterexample "no generated name reaches a diagnostic" (not (any ("__PuduTemplate_" `Text.isInfixOf`) messages))
    ]
 where
  generated =
    [ "module M"
    , "type Base = { x: { a: Int }, y: { inner: { a: Int } } }"
    , "fn main() -> Int {"
    , "  let _b = Base{x: 1, y: 2}"
    , "  0"
    , "}"
    ]
  expected =
    [ "expected { a: Int }, found Int"
    , "expected { inner: { a: Int } }, found Int"
    ]
