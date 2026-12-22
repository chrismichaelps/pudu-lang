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
  , ("a recursion over a rest reaches every element, a tuple among them", computes recursions)
  , ("a reference pattern matches a reference of the same kind", computes references)
  , ("an inferred name hides the parameter of that name in its branch", computes hidden)
  , ("a field lookup nests when the field is a record", computes lookups)
  , ("a tuple pattern with two rests is refused where it is written", testTwoRests)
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

testTwoRests :: IO Property
testTwoRests = do
  codes <- codesOf ["template Split[T] { T extends (..infer A, infer X, ..infer B) ? A : B }"]
  pure (codes === ["E1077"])

codesOf :: [Text] -> IO [Text]
codesOf declarations = do
  source <- newSource (SourceName "Root.pudu") (Text.unlines ("module Root" : declarations))
  program <- compileProgramSourceOver Map.empty "/tmp/pudu-template-pattern" source
  pure (map (diagnosticCodeText . diagnosticCode) (programDiagnostics program))
