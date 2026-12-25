{-| @Test.Frontend.TemplatePatternSpec — what rest, reference, and `infer` patterns bind. -}
module Pudu.Frontend.TemplatePatternSpec (templatePatternProperties) where

import Data.Text (Text)
import qualified Data.Map.Strict as Map
import qualified Data.Text as Text
import Pudu.Compiler.Program (ProgramResult (..), compileProgramSourceOver)
import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText)
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

templatePatternProperties :: [(String, IO Property)]
templatePatternProperties =
  [ ("a rest pattern takes the elements the others leave", computes rests)
  , ("a rest of one element is compared as that element", computes singles)
  , ("a recursion over a rest reaches every element, a tuple among them", computes recursions)
  , ("a reference pattern matches a reference of the same kind", computes references)
  , ("an inferred name hides the parameter of that name in its branch", computes hidden)
  , ("a field lookup nests when the field is a record", computes lookups)
  , ("a tuple pattern with two rests is refused where it is written", testTwoRests)
  , ("a match arm names what it matched", computes arms)
  , ("a match no arm takes is reported, and an arm's name is a type's", testArms)
  , ("a condition on an open parameter is answered only when every type agrees", testOpenParameters)
  , ("a comprehension inside another keeps both field types", testNestedFields)
  ]

{-| Templates, then each application with the type it must be. -}
type Computation = ([Text], [(Text, Text)])

{-| Both directions are checked: `Never` is accepted where any type is
    expected, so one direction alone would pass when the wrong branch gives it. -}
computes :: Computation -> IO Property
computes (declarations, equalities) = conjoin <$> mapM equal equalities
 where
  equal (applied, expected) = do
    codes <- codesOf $ declarations <>
      [ "fn there(x: " <> applied <> ") -> " <> expected <> " { x }"
      , "fn back(x: " <> expected <> ") -> " <> applied <> " { x }"
      ]
    pure (counterexample (Text.unpack (applied <> " is " <> expected)) (codes === []))

rests :: Computation
rests =
  ( [ "template Tail[T] { T extends (infer H, ..infer R) ? R : Bool }"
    , "template Init[T] { T extends (..infer I, infer L) ? I : Bool }"
    , "template Middle[T] { T extends (infer A, ..infer M, infer Z) ? M : Bool }"
    , "template Whole[T] { T extends (..infer A) ? A : Bool }"
    , "template Exact[T] { T extends (Int, ..infer R) ? R : Bool }"
    ]
  , [ ("Tail[(Int, Str, Char)]", "(Str, Char)")
    , ("Tail[(Int, Str)]", "Str")
    , ("Tail[(Int, (Str, Char))]", "(Str, Char)")
    , ("Tail[Int]", "Bool")
    , ("Tail[()]", "Bool")
    , ("Init[(Int, Str, Char)]", "(Int, Str)")
    , ("Middle[(Int, Str, Char, Float64)]", "(Str, Char)")
    , ("Middle[(Int, Str)]", "()")
    , ("Whole[(Int, Str)]", "(Int, Str)")
    , ("Exact[(Int, Str)]", "Str")
    , ("Exact[(Str, Int)]", "Bool")
    ]
  )

singles :: Computation
singles =
  ( [ "type User = { id: Int }"
    , "template Same[A, B] { A extends B ? Int : Bool }"
    , "template Id[T] { TupleTail[T] extends { id: infer I } ? I : Bool }"
    , "template Result[T] { TupleTail[T] extends fn(..infer P) -> infer Q ? Q : Bool }"
    , "template Bounded[A, B extends A] { Int }"
    , "template RestId[T] { T extends (infer H, ..infer R) ? (R extends { id: infer I } ? I : Bool) : Char }"
    , "template Twice[T] { T extends (infer A, ..infer A) ? Int : Bool }"
    , "template Count[T] { T extends (infer A, infer B, ..infer R) ? (Int, ..Count[R]) : () }"
    , "template Opened[T] { match T { case Option(U) => U case Other => Other } }"
    ]
  , [ ("Same[Str, TupleTail[(Int, Str)]]", "Int")
    , ("Same[TupleTail[(Int, Str)], TupleTail[(Int, Str)]]", "Int")
    , ("Same[Int, TupleTail[(Int, Str)]]", "Bool")
    , ("Id[(Int, User)]", "Int")
    , ("Result[(Int, fn(Int) -> Str)]", "Str")
    , ("Bounded[TupleTail[(Int, Str)], Str]", "Int")
    , ("RestId[(Int, User)]", "Int")
    , ("Twice[(Int, Int)]", "Int")
    , ("Twice[(Int, Str)]", "Bool")
    , ("Count[(Int, Str, (Char, Bool))]", "Int")
    , ("Count[(Int, Str, Char, Bool)]", "(Int, Int)")
    , ("Opened[TupleTail[(Int, Option[Str])]]", "Str")
    ]
  )

recursions :: Computation
recursions =
  ( [ "template Optional[T] { T extends (infer H, ..infer R) ? (Option[H], ..Optional[R]) : T }"
    , "template Reversed[T] { T extends (infer H, ..infer R) ? (..Reversed[R], H) : T }"
    , "template Curried[A, B] { A extends (infer H, ..infer R) ? fn(H) -> Curried[R, B] : B }"
    ]
  , [ ("Optional[(Int, Str, Char)]", "(Option[Int], Option[Str], Option[Char])")
    , ("Optional[(Int, (Str, Char))]", "(Option[Int], Option[(Str, Char)])")
    , ("Reversed[(Int, Str, Char)]", "(Char, Str, Int)")
    , ("Reversed[(Int, (Str, Char))]", "((Str, Char), Int)")
    , ("Reversed[Reversed[(Int, Str, Char)]]", "(Int, Str, Char)")
    , ("Curried[(Int, Str), Bool]", "fn(Int) -> fn(Str) -> Bool")
    , ("TupleReverse[(Int, (Str, Char))]", "((Str, Char), Int)")
    , ("TuplePush[TupleTail[(Int, (Str, Char))], Int]", "((Str, Char), Int)")
    ]
  )

references :: Computation
references =
  ( ["template Held[T] { T extends &mut (infer X) ? (X, X) : T extends &(infer X) ? X : Bool }"]
  , [("Held[&Int]", "Int"), ("Held[&mut Int]", "(Int, Int)"), ("Held[Int]", "Bool")]
  )

hidden :: Computation
hidden =
  ( ["template First[T] { T extends (infer T, _) ? Array[T] : Never }"]
  , [("First[(Int, Str)]", "Array[Int]")]
  )

lookups :: Computation
lookups =
  ( [ "type Inner = { z: Int }"
    , "type Outer = { a: Inner }"
    , "template Copy[T] { { for K in keyof T => K: T[K] } }"
    ]
  , [ ("FieldOf[FieldOf[Outer, #{a}], #{z}]", "Int")
    , ("FieldOf[Outer, #{a}]", "Inner")
    , ("FieldOf[Copy[FieldOf[Outer, #{a}]], #{z}]", "Int")
    ]
  )

arms :: Computation
arms =
  ( [ "type User = { id: Int }"
    , "type Shape = | Dot | Line{ size: Int }"
    , "template Of[T] { match T {"
    , "  case Record(R) => (Int, R)"
    , "  case Sum(S) => (Str, S)"
    , "  case Option(U) => Array[U]"
    , "  case Array(U) => Option[U]"
    , "  case Fn(P, R) => (P, R)"
    , "  case AsyncFn(P, R) => (R, P)"
    , "  case _ => Bool"
    , "} }"
    , "template Same[T] { match T { case Option(T) => T case Other => (Other, Int) } }"
    , "template Arity[T] { match T { case Fn(P, R) => P extends (infer A, ..infer B) ? A : R case _ => Bool } }"
    ]
  , [ ("Of[User]", "(Int, User)")
    , ("Of[Shape]", "(Str, Shape)")
    , ("Of[Option[Str]]", "Array[Str]")
    , ("Of[Array[User]]", "Option[User]")
    , ("Of[fn(Int, Str) -> Char]", "((Int, Str), Char)")
    , ("Of[fn() -> Char]", "((), Char)")
    , ("Of[async fn(Int, Str) -> Char]", "(Char, (Int, Str))")
    , ("Of[Int]", "Bool")
    , ("Of[(Int, Str)]", "Bool")
    , ("Same[Option[Str]]", "Str")
    , ("Same[Option[Option[Str]]]", "Option[Str]")
    , ("Same[Str]", "(Str, Int)")
    , ("Arity[fn((Int, Str)) -> Char]", "(Int, Str)")
    , ("Arity[fn() -> Char]", "Char")
    ]
  )

testArms :: IO Property
testArms = do
  untaken <- codesOf (optional <> ["type A = { a: Only[Int] }"])
  taken <- codesOf (optional <> ["type A = { a: Only[Option[Int]] }"])
  empty <- codesOf ["template None[T] { match T { } }", "type A = { a: None[Int] }"]
  lowercase <- codesOf ["template Low[T] { match T { case Option(u) => Int case _ => Bool } }"]
  pure (conjoin [untaken === ["E1079"], taken === [], empty === ["E1079"], lowercase === ["E1011"]])
 where
  optional = ["template Only[T] { match T { case Option(U) => U } }"]

testTwoRests :: IO Property
testTwoRests = do
  named <- codesOf ["template Split[T] { T extends (..infer A, infer X, ..infer B) ? A : B }"]
  unnamed <- codesOf ["template Middle[T] { T extends (.._, infer X, .._) ? X : Bool }"]
  pure (conjoin [named === ["E1077"], unnamed === ["E1077"]])

testNestedFields :: IO Property
testNestedFields = do
  codes <- codesOf
    [ "template Cross[T, U] { { for K in keyof T => K: { for J in keyof U => J: (T[K], U[J]) } } }"
    , "type Left = { a: Int }"
    , "type Right = { b: Str }"
    , "fn read(x: Cross[Left, Right]) -> (Int, Str) { x.a.b }"
    ]
  pure (codes === [])

testOpenParameters :: IO Property
testOpenParameters = conjoin <$> mapM verdict
  [ ("a match that names the parameter", [], ["fn f[T](x: Inner[Option[T]]) -> T { x }"])
  , ("a refusal by the outer type", [], ["fn f[T](x: Inner[Array[T]]) -> Bool { x }"])
  , ("a parameter compared with itself", [], ["fn f[T](x: Same[(T, T)]) -> Int { x }"])
  , ("a function built for each type", [], ["fn f[T extends _](x: Whole[T]) -> Whole[T] { x }", "fn main() -> Int { f[Int](1) }"])
  , ("a whole parameter", undecided, ["fn f[T](x: Whole[T]) -> Int { 1 }"])
  , ("a parameter inside a type", undecided, ["fn f[T](x: Inner[T]) -> Int { 1 }"])
  , ("two parameters", undecided, ["fn f[A, B](x: Same[(A, B)]) -> Int { 1 }"])
  , ("a type declaration", undecided, ["type Held[T] = { value: Whole[T] }"])
  , ("Self in a trait", undecided, ["trait Put { fn put(self: &Self, x: Whole[Self]) -> Int }"])
  , ("Self in an implementation", [],
      [ "type Point = { x: Int }", "template Named[T] { T extends Point ? Int : Str }"
      , "trait Tell { fn tell(self: &Self) -> Str }"
      , "impl Tell for Point { fn tell(self: &Self) -> Str { let held: Named[Self] = self.x\n let _ = held\n \"\" } }" ])
  , ("Self inside a type in an implementation", [],
      [ "trait Tell { fn tell(self: &Self) -> Int }"
      , "impl Tell for Int { fn tell(self: &Self) -> Int { let held: Inner[Option[Self]] = 3\n held } }" ])
  , ("Self in an implementation for a parameter", undecided,
      [ "type Box[T] = { value: T }", "template Whole2[T] { T extends Box[Int] ? Int : Str }"
      , "trait Tell { fn tell(self: &Self) -> Int }"
      , "impl[T] Tell for Box[T] { fn tell(self: &Self) -> Int { let held: Whole2[Self] = 1\n 1 } }" ])
  , ("a filter", undecided, ["type Row[T] = { a: T, b: T, c: Int }", "fn f[T](x: Numbers[Row[T]]) -> Int { 1 }"])
  , ("a match arm", undecided, ["fn f[T](x: Opened[T]) -> Int { 1 }"])
  ]
 where
  undecided = ["E1078"]
  verdict (name, expected, declarations) = do
    codes <- codesOf (templates <> declarations)
    pure (counterexample name (codes === expected))
  templates =
    [ "template Whole[T] { T extends Int ? Int : Str }"
    , "template Inner[T] { T extends Option[infer U] ? U : Bool }"
    , "template Same[T] { T extends (infer A, infer A) ? Int : Str }"
    , "template Numbers[T] { { for K in keyof T when T[K] extends Int => K: T[K] } }"
    , "template Opened[T] { match T { case Option(U) => U case Other => Other } }"
    ]

codesOf :: [Text] -> IO [Text]
codesOf declarations = do
  source <- newSource (SourceName "Root.pudu") (Text.unlines ("module Root" : declarations))
  program <- compileProgramSourceOver Map.empty "/tmp/pudu-template-pattern" source
  pure (map (diagnosticCodeText . diagnosticCode) (programDiagnostics program))
