{-| @Test.Type.Check.ConformSpec — an implementation provides what its trait declares -}
module Pudu.Type.Check.ConformSpec
  ( conformProperties
  , testImplementationMembers
  , testImplementationSignatures
  , testImplementationSelf
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck ((===), Property, conjoin, counterexample)

import Pudu.Type.Check.Common (codes)

conformProperties :: [(String, IO Property)]
conformProperties =
  [ ("an implementation provides the members its trait requires", testImplementationMembers)
  , ("an implementation keeps the signatures its trait declares", testImplementationSignatures)
  , ("Self names the target an implementation writes", testImplementationSelf)
  ]

judged :: [Text] -> [(String, [Text], [Text])] -> IO Property
judged shared cases = conjoin <$> mapM one cases
 where
  one (label, written, expected) = do
    found <- codes ("module M" : shared <> written)
    pure (counterexample label (found === expected))

testImplementationMembers :: IO Property
testImplementationMembers = judged
  [ "type Cat = { name: Str }"
  , "trait Greet {"
  , "  fn name(self: &Self) -> Str"
  , "  fn hello(self: &Self) -> Str { self.name() }"
  , "}"
  ]
  [ ("every required member", greet [name], [])
  , ("a default written again", greet [name, "fn hello(self: &Self) -> Str { \"hi\" }"], [])
  , ("a required member left out", greet [], ["E3123"])
  , ("a member the trait does not declare", greet [name, "fn bye(self: &Self) -> Str { \"bye\" }"], ["E3124"])
  , ("a misspelled member", greet ["fn nam(self: &Self) -> Str { self.name }"], ["E3123", "E3124"])
  , ("a member written twice", greet [name, name], ["E3126"])
  ]
 where
  greet members = ["impl Greet for Cat {"] <> members <> ["}"]
  name = "fn name(self: &Self) -> Str { self.name }"

testImplementationSignatures :: IO Property
testImplementationSignatures = judged
  [ "type Box[A] = { item: A }"
  , "trait Shown { fn shown(self: &Self) -> Str }"
  , "trait Held[T] { fn each[U](self: &Self, start: U, step: fn(T, U) -> U) -> U }"
  ]
  [ ("the declared signature", held "fn each[U](self: &Self, start: U, step: fn(A, U) -> U) -> U { step(self.item, start) }", [])
  , ("another name for a type parameter", held "fn each[V](self: &Self, start: V, step: fn(A, V) -> V) -> V { step(self.item, start) }", [])
  , ("another result", held "fn each[U](self: &Self, start: U, step: fn(A, U) -> U) -> A { self.item }", refused)
  , ("another parameter", held "fn each[U](self: &Self, start: Int, step: fn(A, U) -> U) -> U { panic(\"\") }", refused)
  , ("fewer parameters", held "fn each[U](self: &Self, start: U) -> U { start }", refused)
  , ("no type parameter", held "fn each(self: &Self, start: Int, step: fn(A, Int) -> Int) -> Int { start }", refused)
  , ("an exclusive receiver", held "fn each[U](self: &mut Self, start: U, step: fn(A, U) -> U) -> U { start }", refused)
  , ("an asynchronous member", held "async fn each[U](self: &Self, start: U, step: fn(A, U) -> U) -> U { start }", refused)
  , ("a bound the trait does not promise", held "fn each[U: Shown](self: &Self, start: U, step: fn(A, U) -> U) -> U { start }", refused)
  ]
 where
  refused = ["E3125"]
  held member = ["impl[A] Held[A] for Box[A] { " <> member <> " }"]

testImplementationSelf :: IO Property
testImplementationSelf = judged
  [ "type Key = { code: Int }"
  , "type Box[A] = { item: A }"
  , "trait First { fn first(self: &Self) -> Key }"
  ]
  ([ (Text.unpack receiver, ["impl First for Box[Key] { fn first(self: " <> receiver <> ") -> Key { self.item } }"], [])
   | receiver <- ["&Self", "&Box[Key]"]
   ] <> [ ("a built-in type by its other name", ["trait Half { fn half(self: &Self) -> Self }", "impl Half for Float { fn half(self: &Self) -> Float64 { *self / 2.0 } }"], []) ])
