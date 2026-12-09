{-| @Test.Frontend.DeepTemplateSpec — `DeepOptional` and `DeepRequired` reach
    records through array elements in every position, wrap a field in
    `Option` once, undo each other on a type with no `Option` field, and stop
    at a record that contains itself. -}
module Pudu.Frontend.DeepTemplateSpec
  ( deepTemplateProperties
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (CompileResult (..), runCompile)
import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText)
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, once, (===))

deepTemplateProperties :: [(String, IO Property)]
deepTemplateProperties =
  [ ("deep templates reach records inside array fields and wrap Option once", testDeepThroughArrays)
  , ("deep templates stop at a record that contains itself", testDeepCycles)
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
