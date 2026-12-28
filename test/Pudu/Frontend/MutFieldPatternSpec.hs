{-| @Test.Frontend.MutFieldPatternSpec — a `mut` field in a conditional-type
    record pattern matches `infer` and `_`, and stays invariant: a record
    pattern under it names every field of the record. -}
module Pudu.Frontend.MutFieldPatternSpec
  ( mutFieldPatternProperties
  ) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler.Program (ProgramResult (..), compileProgramSourceOver)
import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText)
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, once, (===))

mutFieldPatternProperties :: [(String, IO Property)]
mutFieldPatternProperties =
  [ ("a mut field in a record pattern matches infer and _ but stays invariant", testMutFieldPatterns)
  ]

-- `Hit` is the then-branch marker and `Bool` the else branch: assigning `true`
-- succeeds only when the pattern fails to match.
programCodes :: [Text] -> Text -> IO [Text]
programCodes templates value = do
  src <- newSource (SourceName "mut-field-pattern-spec.pudu") (Text.unlines program)
  prog <- compileProgramSourceOver Map.empty "." src
  pure (map (diagnosticCodeText . diagnosticCode) (programDiagnostics prog))
 where
  program =
    [ "module M"
    , "type Owner = { id: Int, name: Str }"
    , "type User = { id: Int, mut name: Str, mut score: Option[Int], mut owner: Owner, boss: Owner }"
    ] <> templates <>
    [ "fn main() -> Int {"
    , "  " <> value
    , "  0"
    , "}"
    ]

probe :: Text -> [Text]
probe pat =
  [ "template Probe[S] { S extends " <> pat <> " ? (Array[Int], Array[Int]) : Bool }"
  , "type R = Probe[User]"
  ]

matches :: Text -> IO [Text]
matches pat = programCodes (probe pat) "let _x: R = ([1], [1])"

misses :: Text -> IO [Text]
misses pat = programCodes (probe pat) "let _x: R = true"

-- The pattern must bind `B`, which the template answers.
binds :: Text -> Text -> IO [Text]
binds pat value = programCodes ["template Bind[S] { S extends " <> pat <> " ? B : Bool }"] ("let _x: Bind[User] = " <> value)

testMutFieldPatterns :: IO Property
testMutFieldPatterns = do
  inferName <- binds "{ mut name: infer B }" "\"Ada\""
  inferNameWrong <- binds "{ mut name: infer B }" "true"
  wild <- matches "{ mut name: _ }"
  inferScore <- binds "{ mut score: Option[infer B] }" "1"
  boundScore <- binds "{ mut score: infer B extends Option[Int] }" "Some(1)"
  exact <- matches "{ mut name: Str }"
  immAsMut <- misses "{ mut id: _ }"
  narrowUnderMut <- misses "{ mut owner: { id: infer I } }"
  fullUnderMut <- binds "{ mut owner: { id: infer B, name: Str } }" "1"
  narrowUnderImm <- binds "{ boss: { id: infer B } }" "1"
  wrongMutUnderMut <- misses "{ mut owner: { mut id: Int, name: Str } }"
  pure $ once $ conjoin
    [ counterexample "infer binds a mut field's type" (inferName === [])
    , counterexample "the binding is that type and no other" (inferNameWrong === ["E3001"])
    , counterexample "_ accepts a mut field" (wild === [])
    , counterexample "infer inside a mut field's generic argument binds" (inferScore === [])
    , counterexample "a constrained infer binds a mut field" (boundScore === [])
    , counterexample "an exact mut pattern still matches" (exact === [])
    , counterexample "an immutable field never satisfies a mut requirement" (immAsMut === [])
    , counterexample "a record pattern under mut must name every field" (narrowUnderMut === [])
    , counterexample "a full record pattern under mut binds" (fullUnderMut === [])
    , counterexample "an immutable field still matches a narrower record" (narrowUnderImm === [])
    , counterexample "field mut must agree under a mut field" (wrongMutUnderMut === [])
    ]
