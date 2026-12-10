{-| @Test.Frontend.StdTypesGapsSpec — `T[K]` is replaced inside a conditional in
    a field comprehension, and the `Std.Types` gap templates (`NonNullableFields`,
    `ReturnSome`, `AsyncReturnOk`, `AsyncReturnErr`, the widened facade) give
    the types their documentation states. `RouteParams` names a parameter by
    the identifier after `:`. -}
module Pudu.Frontend.StdTypesGapsSpec
  ( stdTypesGapsProperties
  ) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler.Program (ProgramResult (..), compileProgramSourceOver)
import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText)
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, once, (===))

stdTypesGapsProperties :: [(String, IO Property)]
stdTypesGapsProperties =
  [ ("field comprehension replaces T[K] inside a conditional", testConditionalLookup)
  , ("Std.Types gap templates give their documented types", testGapTemplates)
  , ("argument templates read each parameter whatever the arity", testArgTemplates)
  , ("RouteParams names each parameter by the identifier after the colon", testRouteParamNames)
  ]

programCodes :: [Text] -> IO [Text]
programCodes ls = do
  src <- newSource (SourceName "std-types-gaps-spec.pudu") (Text.unlines ls)
  prog <- compileProgramSourceOver Map.empty "." src
  pure (map (diagnosticCodeText . diagnosticCode) (programDiagnostics prog))

-- `name` unwraps to `Str` through the conditional's subject; `id` is no
-- `Option`, so it takes the else branch and keeps `Int`; `age` keeps `mut`.
testConditionalLookup :: IO Property
testConditionalLookup = do
  ok <- programCodes (local ["  var f = Filled{name: \"Ada\", age: 3, id: 1}", "  f.age = 4", "  f.age + f.id"])
  stillOption <- programCodes (local ["  let f = Filled{name: Some(\"Ada\"), age: 3, id: 1}", "  f.id"])
  pure $ once $ conjoin
    [ counterexample "subject and else branch both see the field type" (ok === [])
    , counterexample "an unwrapped field no longer accepts an Option" (stillOption === ["E3001"])
    ]
 where
  local body =
    [ "module M"
    , "template Unwrapped[T] { { for K in keyof T => K: T[K] extends Option[infer U] ? U : T[K] } }"
    , "type Form = { name: Option[Str], mut age: Option[Int], id: Int }"
    , "type Filled = Unwrapped[Form]"
    , "fn main() -> Int {"
    ]
      <> body
      <> ["}"]

testGapTemplates :: IO Property
testGapTemplates = do
  ok <- programCodes (prelude <> mainWith okBody)
  wrongSome <- programCodes (prelude <> mainWith ["  let _s: Found = 1", "  0"])
  neverOk <- programCodes (prelude <> mainWith ["  let _n: NoneShown = true", "  0"])
  notOption <- programCodes (prelude <> mainWith ["  let _n: NoneShown = 1", "  0"])
  pure $ once $ conjoin
    [ counterexample "every gap template checks clean" (ok === [])
    , counterexample "ReturnSome gives the Option's element type" (wrongSome === ["E3001"])
    , counterexample "ReturnSome of a non-Option return is Never" (neverOk === [])
    , counterexample "a Never result takes the fallback type" (notOption === ["E3001"])
    ]
 where
  prelude =
    [ "module M"
    , "import Std.Types {NonNullableFields, NullableFields, PickByType, OmitByType, UnwrapOption, Concat, Zip, FnReturnSome, FnAsyncReturnOk, FnAsyncReturnErr}"
    , "import Std.Types.Record as Rec"
    , "import Std.Types.Function as Fun"
    , "import Std.Types.Union {FallbackIfNever}"
    , "type Form = { name: Option[Str], mut age: Option[Int], id: Int }"
    , "type Filled = NonNullableFields[Form]"
    , "type Back = Rec.NonNullableFields[NullableFields[Form]]"
    , "type Ints = PickByType[Form, Int]"
    , "type NotInts = OmitByType[Form, Int]"
    , "type Inner = UnwrapOption[Option[Str]]"
    , "type Joined = Concat[(Int, Str), (Bool,)]"
    , "type Paired = Zip[(Int, Str), (Bool, Int)]"
    , "fn find(id: Int) -> Option[Str] {"
    , "  None"
    , "}"
    , "fn count(id: Int) -> Int {"
    , "  id"
    , "}"
    , "async fn load(id: Int) -> Result[Int, Str] {"
    , "  Ok(id)"
    , "}"
    , "type Found = FnReturnSome[typeof find]"
    , "type FoundToo = Fun.ReturnSome[typeof find]"
    , "type NoneHere = Fun.ReturnSome[typeof count]"
    , "type NoneShown = FallbackIfNever[NoneHere, Bool]"
    , "type Loaded = FnAsyncReturnOk[typeof load]"
    , "type LoadErr = Fun.AsyncReturnErr[typeof load]"
    , "type LoadedToo = Fun.AsyncReturnOk[typeof load]"
    , "type LoadErrToo = FnAsyncReturnErr[typeof load]"
    ]
  okBody =
    [ "  var f = Filled{name: \"Ada\", age: 3, id: 1}"
    , "  f.age = 4"
    , "  let b = Back{name: Some(\"Lin\"), age: None, id: 2}"
    , "  let i = Ints{id: 5}"
    , "  let o = NotInts{name: None, age: None}"
    , "  let s: Inner = \"x\""
    , "  let j: Joined = (1, \"a\", true)"
    , "  let p: Paired = ((1, true), (\"a\", 2))"
    , "  let found: Found = \"x\""
    , "  let foundToo: FoundToo = found"
    , "  let loaded: Loaded = 1"
    , "  let loadedToo: LoadedToo = loaded"
    , "  let e: LoadErr = \"bad\""
    , "  let eToo: LoadErrToo = e"
    , "  f.age + b.id + i.id + loaded"
    ]
  mainWith body = ["fn main() -> Int {"] <> body <> ["}"]

-- A `Never` result is checked through `FallbackIfNever[..., Bool]`, because a
-- `Never` annotation currently accepts any value.
testArgTemplates :: IO Property
testArgTemplates = do
  ok <- programCodes (prelude <> mainWith okBody)
  wrongFirst <- programCodes (prelude <> mainWith ["  let _a: Fun.FirstArg[typeof f3] = (1, \"s\", true)", "  0"])
  wrongTuple <- programCodes (prelude <> mainWith ["  let _b: Fun.FirstArg[typeof ft] = 1", "  0"])
  pure $ once $ conjoin
    [ counterexample "first, second and third parameters for every arity" (ok === [])
    , counterexample "FirstArg of three parameters is the first, not all of them" (wrongFirst === ["E3001"])
    , counterexample "FirstArg of one tuple parameter is that tuple" (wrongTuple === ["E3001"])
    ]
 where
  prelude =
    [ "module M"
    , "import Std.Types {FnFirstArg, FnSecondArg}"
    , "import Std.Types.Function as Fun"
    , "import Std.Types.Union {FallbackIfNever}"
    , "fn f0() -> Int {"
    , "  1"
    , "}"
    , "fn f3(a: Int, b: Str, c: Bool) -> Int {"
    , "  1"
    , "}"
    , "fn ft(p: (Int, Str)) -> Bool {"
    , "  true"
    , "}"
    , "async fn g2(a: Int, b: Str) -> Int {"
    , "  1"
    , "}"
    , "async fn gt(p: (Str, Bool, Int)) -> Int {"
    , "  1"
    , "}"
    ]
  okBody =
    [ "  let _a: Fun.FirstArg[typeof f3] = 1"
    , "  let _b: Fun.FirstArg[typeof ft] = (1, \"s\")"
    , "  let _c: FallbackIfNever[Fun.FirstArg[typeof f0], Bool] = true"
    , "  let _d: FallbackIfNever[Fun.SecondArg[typeof ft], Bool] = true"
    , "  let _e: Fun.SecondArg[typeof g2] = \"s\""
    , "  let _f: FallbackIfNever[Fun.ThirdArg[typeof gt], Bool] = true"
    , "  let _g: Fun.ThirdArg[typeof f3] = true"
    , "  let _h: FnFirstArg[typeof f3] = 1"
    , "  let _i: FallbackIfNever[FnSecondArg[typeof ft], Bool] = true"
    , "  let _j: Fun.FirstArg[typeof gt] = (\"s\", true, 1)"
    , "  0"
    ]
  mainWith body = ["fn main() -> Int {"] <> body <> ["}"]

-- `:name.json` names `name` and `:x:y` names `x`; a field outside the route fails.
testRouteParamNames :: IO Property
testRouteParamNames = do
  ok <- programCodes (routes ["  let _f = File{name: \"a\"}", "  let _p = Pair{x: \"a\", id: \"b\"}", "  0"])
  literalKept <- programCodes (routes ["  let _f = File{name: \"a\", json: \"b\"}", "  0"])
  pure $ once $ conjoin
    [ counterexample "the identifier after the colon names the field" (ok === [])
    , counterexample "text after the identifier is not a field" (literalKept === ["E3005"])
    ]
 where
  routes body =
    [ "module M"
    , "type File = RouteParams[\"/files/:name.json\"]"
    , "type Pair = RouteParams[\"/:x:y/z/:id\"]"
    , "fn main() -> Int {"
    ]
      <> body
      <> ["}"]
