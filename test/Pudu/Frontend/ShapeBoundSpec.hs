{-| @Test.Frontend.ShapeBoundSpec — a call to a shape-bounded function works
    wherever an expression is written -}
module Pudu.Frontend.ShapeBoundSpec
  ( shapeBoundProperties
  ) where

import Data.Text (Text)
import Test.QuickCheck ((===), Property, conjoin, counterexample)

import Pudu.Type.Check.Common (codes)

shapeBoundProperties :: [(String, IO Property)]
shapeBoundProperties =
  [ ("a shape-bounded call is specialised in every position", testShapeBoundPositions)
  , ("a shape-bounded function is named by its scope and its type argument", testShapeBoundNames)
  , ("a shape-bounded body is checked where it is written", testShapeBoundBodies)
  , ("a macro is expanded in every position", testMacroPositions)
  ]

judged :: [(String, [Text], [Text])] -> IO Property
judged cases = conjoin <$> mapM one cases
 where
  one (label, written, expected) = do
    found <- codes
      ([ "module M"
       , "type User = { name: Str, age: Int }"
       , "fn nameOf[T extends { name: Str }](x: T) -> Str { x.name }"
       , "macro same(e: expr) = e"
       ] <> written)
    pure (counterexample label (found === expected))

-- | A `Str` expression in each position an expression may stand in.
positions :: Text -> [(String, [Text])]
positions held =
  [ ("a result", ["fn run() -> Str { " <> held <> " }"])
  , ("a return", ["fn run() -> Str { return " <> held <> " }"])
  , ("if", ["fn run() -> Str { if true { " <> held <> " } else { \"\" } }"])
  , ("else", ["fn run() -> Str { if true { \"\" } else { " <> held <> " } }"])
  , ("a condition", ["fn run() -> Bool { if " <> held <> " == \"\" { true } else { false } }"])
  , ("if let", ["fn run() -> Str { if let Some(_) = Some(1) { " <> held <> " } else { \"\" } }"])
  , ("a match arm", ["fn run(n: Int) -> Str { match n { case _ => " <> held <> " } }"])
  , ("a match guard", ["fn run(n: Int) -> Int { match n { case 1 if " <> held <> " == \"\" => 1 case _ => 2 } }"])
  , ("for", ["fn run() { for _ in 0..1 { let _ = " <> held <> " } }"])
  , ("while", ["fn run() { while " <> held <> " == \"\" { let _ = " <> held <> " } }"])
  , ("a break value", ["fn run() -> Str { loop { break " <> held <> " } }"])
  , ("a block", ["fn run() -> Str { { " <> held <> " } }"])
  , ("a lambda", ["fn run() -> Str { let f = || " <> held, "  f() }"])
  , ("a default argument", ["fn run(s: Str = " <> held <> ") -> Str { s }"])
  , ("a set", ["fn run() { let _ = #{" <> held <> "} }"])
  , ("a record", ["fn run() -> User { User{name: " <> held <> ", age: 1} }"])
  , ("a record update", ["fn run(u: User) -> User { User{..u, name: " <> held <> "} }"])
  , ("a destructuring let", ["fn run() -> Str { let (a, _) = (" <> held <> ", 1)", "  a }"])
  , ("let else", ["fn run() -> Str { let Some(a) = Some(" <> held <> ") else { return \"\" }", "  a }"])
  , ("a method", ["trait Named { fn named(self: &Self) -> Str }"
      , "impl Named for User { fn named(self: &Self) -> Str { if true { " <> held <> " } else { \"\" } } }"])
  ]

testShapeBoundPositions :: IO Property
testShapeBoundPositions = judged
  [(label, written, []) | (label, written) <- positions "nameOf[User](User{name: \"a\", age: 1})"]

testMacroPositions :: IO Property
testMacroPositions = judged [(label, written, []) | (label, written) <- positions "same!(\"a\")"]

testShapeBoundNames :: IO Property
testShapeBoundNames = judged
  [ ("a use as a value", ["fn run(u: User) -> Str { let f = nameOf[User]", "  f(u) }"], [])
  , ("a use without its type argument", ["fn run(u: User) -> Str { nameOf(u) }"], ["E1072"])
  , ("a value bound to its own name", ["fn run(u: User) -> Str { let nameOf = nameOf[User](u)", "  nameOf }"], [])
  , ("a where clause", ["trait Tag { fn tag(self: &Self) -> Str }", "impl Tag for User { fn tag(self: &User) -> Str { self.name } }"
      , "fn tagged[T extends { name: Str }](x: T) -> Str where T: Tag { x.tag() }", "fn run(u: User) -> Str { tagged[User](u) }"], [])
  , ("a type without the shape", ["type Age = { age: Int }", "fn run(a: Age) -> Int { if true { nameOf[Age](a)", "  1 } else { 2 } }"], ["E1072"])
  , ("a parameter of the same name", ["fn run(nameOf: fn(Int) -> Str) -> Str { nameOf(1) }"], [])
  , ("a binding of the same name", ["fn run() -> Str { let nameOf = |n: Int| \"a\"", "  nameOf(1) }"], [])
  , ("a pattern of the same name", ["fn run() -> Int { match Some(1) { case Some(nameOf) => nameOf case None => 0 } }"], [])
  , ("a name the caller binds", ["fn outer[T extends { name: Str }](x: T) -> Str { nameOf[T](x) }"
      , "fn run(u: User) -> Str { let nameOf = 1", "  outer[User](u) }"], [])
  , ("a recursive function", ["fn last[T extends { name: Str }](x: T, n: Int) -> Str { if n == 0 { x.name } else { last[T](x, n - 1) } }"
      , "fn run(u: User) -> Str { last[User](u, 3) }"], [])
  ]

-- | No case calls the function it declares, except where its label says so.
testShapeBoundBodies :: IO Property
testShapeBoundBodies = judged
  [ ("a right body", ["fn ageOf[T extends { age: Int }](x: T) -> Int { x.age + 1 }"], [])
  , ("a wrong result", ["fn wrong[T extends { name: Str }](x: T) -> Int { x.name }"], ["E3001"])
  , ("a field the bound lacks", ["fn ageOf[T extends { name: Str }](x: T) -> Int { x.age }"], ["E3005"])
  , ("a field only the type it is used for has", ["fn ageOf[T extends { name: Str }](x: T) -> Int { x.age }"
      , "fn run(u: User) -> Int { ageOf[User](u) }"], ["E3005"])
  , ("a declared bound", ["fn named[T extends User](x: T) -> Int { x.name }"], ["E3001"])
  , ("a later parameter bounded by an earlier one", ["fn keep[A extends { id: Int }, B extends A](a: A, b: B) -> Str { b.id }"], ["E3001"])
  , ("a mutable field", ["fn grow[T extends { mut age: Int }](x: &mut T) { x.age = x.age + 1 }"], [])
  , ("a function built for each type", ["fn same[T extends _](x: T) -> T { x }"], [])
  , ("a bound with a type of its own to find", ["fn first[T extends { held: infer H }](x: T) { let _ = x.held }"], [])
  , ("a trait beside the shape", ["trait Loud { fn loud(self: &Self) -> Str }"
      , "fn shout[T extends { name: Str }: Loud](x: T) -> Str { x.loud() }"], [])
  ]
