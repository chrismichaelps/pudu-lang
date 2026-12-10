{-| @Test.Frontend.StdTypesGapsSpec — `T[K]` is replaced inside a conditional in
    a field comprehension, and the `Std.Types` gap templates (`NonNullableFields`,
    `ReturnSome`, `AsyncReturnOk`, `AsyncReturnErr`, the widened facade) give
    the types their documentation states. -}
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
