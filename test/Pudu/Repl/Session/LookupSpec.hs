{-| @Test.Repl.Session.LookupSpec — names the prompt describes from imports and the compiler -}
module Pudu.Repl.Session.LookupSpec (lookupProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Repl.Answer (answerNamed)
import Pudu.Repl.Lookup (documented, informed, instancesOf)
import Pudu.Repl.Session (emptySession)
import Pudu.Repl.Session.Common (feed)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

lookupProperties :: [(String, IO Property)]
lookupProperties =
  [ ("prompt lookup follows an alias and a module path", testQualified)
  , ("prompt lookup describes what the compiler provides", testProvided)
  , ("prompt lookup lists implementations of loaded modules", testInstances)
  ]

says :: Text -> [Text] -> Property
says wanted answer =
  counterexample (show answer) (property (any (Text.isInfixOf wanted) answer))

missing :: Text
missing = "missing"

testQualified :: IO Property
testQualified = do
  session <- feed emptySession ["import Std.List as L", "import Std.Order {before}"]
  aliased <- answerNamed documented missing session "L.sum"
  path <- answerNamed documented missing session "Std.List.sum"
  apart <- answerNamed documented missing emptySession "Std.List.sum"
  listed <- answerNamed informed missing session "L.sum"
  plain <- answerNamed documented missing session "sum"
  absent <- answerNamed documented missing session "L.nothingNamedThis"
  unknown <- answerNamed documented missing session "Std.NoSuchModule.sum"
  pure $ conjoin
    [ says "sum" aliased
    , path === aliased
    , apart === aliased
    , says "fn sum" listed
    , counterexample "a plain name does not reach an import that does not list it" (plain === [missing])
    , absent === [missing]
    , unknown === [missing]
    ]

testProvided :: IO Property
testProvided = do
  printed <- answerNamed documented missing emptySession "print"
  option <- answerNamed informed missing emptySession "Option"
  own <- feed emptySession ["/// Says it.\nfn print(n: Int) -> Int { n }"]
  shadowed <- answerNamed documented missing own "print"
  pure $ conjoin
    [ printed === ["print :: fn(Str) -> Result[(), Str] -- provided by the compiler"]
    , says "Some :: fn(T) -> Option[T]" option
    , says "None :: Option[T]" option
    , says "methods: " option
    , says "Says it." shadowed
    ]

testInstances :: IO Property
testInstances = do
  bare <- answerNamed instancesOf missing emptySession "Int"
  text <- answerNamed instancesOf missing emptySession "Str"
  session <- feed emptySession ["import Std.Order as O"]
  ordered <- answerNamed instancesOf missing session "Int"
  absent <- answerNamed instancesOf missing session "Missing"
  pure $ conjoin
    [ bare === [ "impl " <> marker <> " for Int -- provided by the compiler" | marker <- ["Copy", "Send", "Sync"]]
    , text === [ "impl " <> marker <> " for Str -- provided by the compiler" | marker <- ["Send", "Sync"]]
    , says "Ord for Int -- Std.Order" ordered
    , absent === [missing]
    ]
