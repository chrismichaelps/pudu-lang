{-| @Test.Repl.Session.PlaceSpec — where the prompt's reports stand and what `?` does there -}
module Pudu.Repl.Session.PlaceSpec (placeProperties) where

import Data.Maybe (catMaybes)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Diagnostic (Diagnostic, diagnosticMessage, diagnosticSpan)
import Pudu.Eval.Context (withEvaluationContext)
import Pudu.Repl.Answer (answerNamed)
import Pudu.Repl.Lookup (informed)
import Pudu.Repl.Session (EntryResult (..), Session, emptySession, sessionTemplates, submitEntryInContext, typeOfEntry)
import Pudu.Repl.Session.Common (codeOf, feed, valueOf)
import Pudu.Source (Source, sourceText, spanEnd, spanStart, unOffset)
import Pudu.Type (renderType)
import Pudu.Type.Naming (tidyVariables)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

placeProperties :: [(String, IO Property)]
placeProperties =
  [ ("a prompt report marks what was typed", testMarks)
  , ("a prompt entry may use ? and stops at a failure", testPropagation)
  , ("the same import again is accepted at the prompt", testImportAgain)
  , ("the prompt shows a template as it was written", testTemplates)
  , ("unsolved types are named in the order they are read", testNames)
  ]

entered :: [Text] -> IO [EntryResult]
entered entries = do
  (results, _) <- withEvaluationContext $ \context ->
    let go :: Session -> [Text] -> IO [EntryResult]
        go _ [] = pure []
        go session (entry : rest) = do
          result <- submitEntryInContext context (const (pure ())) session entry
          (result :) <$> go (resultSession result) rest
     in go emptySession entries
  pure results

{-| Each report's code, the text just before what it marks, and what it marks. -}
marked :: Source -> Diagnostic -> (Text, Text, Text)
marked source report = (codeOf report, Text.takeEnd 5 (Text.take from text), Text.take (to - from) (Text.drop from text))
 where
  text = sourceText source
  from = unOffset (spanStart (diagnosticSpan report))
  to = unOffset (spanEnd (diagnosticSpan report))

testMarks :: IO Property
testMarks = conjoin <$> mapM one
  [ (["return 1"], [("E7001", "() {\n", "return 1")])
  , (["let x"], [("E1001", "let x", "")])
  , (["@"], [("E1001", " {\n@", "")] `endingIn` 2)
  , (["fn f(n: Int) -> Int { n }", "f(\"a\")"], [("E3001", " {\nf(", "\"a\"")] `endingIn` 2)
  , (["let xs = [1, 2]", "xs.push(\"a\")"], [("E3001", "push(", "\"a\"")])
  , (["let m = mapOf([(1, 2)])", "m.get(\"a\")"], [("E3001", ".get(", "\"a\"")])
  , (["fn g() -> Int { Some(1)? }"], [("E3011", "t { ", "Some(1)?")] `endingIn` 4)
  ]
 where
  endingIn wanted size = [(code, Text.takeEnd size before, text) | (code, before, text) <- wanted]
  one (entries, wanted) = do
    results <- entered entries
    let final = last results
        sizes = [Text.length before | (_, before, _) <- wanted]
        found = [(code, Text.takeEnd size before, text) | (size, (code, before, text)) <- zip sizes (map (marked (resultSource final)) (resultDiagnostics final))]
    pure $ counterexample (show entries) $ conjoin
      [ length (resultDiagnostics final) === length wanted
      , found === wanted
      ]

testPropagation :: IO Property
testPropagation = do
  bound <- entered ["let a = Some(4)?", "let b = Ok(2)?", "a + b", "Some(1)?"]
  stopped <- entered ["let q = Err(\"no file\")?", "q"]
  pure $ conjoin
    [ map resultAccepted bound === [True, True, True, True]
    , map valueOf (drop 2 bound) === ["6", "1"]
    , map resultAccepted stopped === [False, False]
    , concatMap (map diagnosticMessage . resultDiagnostics) (take 1 stopped)
        === ["the entry stopped at `?` with Err(\"no file\")"]
    , concatMap (map codeOf . resultDiagnostics) (drop 1 stopped) === ["E2010"]
    ]

testImportAgain :: IO Property
testImportAgain = do
  results <- entered ["import Std.List as L", "import Std.List as L", "L.sum(&[1, 2])", "import Std.Text as L"]
  pure $ conjoin
    [ map resultAccepted results === [True, True, True, False]
    , valueOf (results !! 2) === "Some(3)"
    ]

testTemplates :: IO Property
testTemplates = do
  session <- feed emptySession ["template Pair[T] { { l: T, r: T } }", "fn one() -> Int { 1 }"]
  shown <- answerNamed informed "missing" session "Pair"
  absent <- answerNamed informed "missing" session "Triple"
  names <- sessionTemplates session
  pure $ conjoin
    [ shown === ["template Pair[T] { { l: T, r: T } }"]
    , absent === ["missing"]
    , names === ["Pair"]
    ]

testNames :: IO Property
testNames = do
  types <- mapM (typeOfEntry emptySession) ["fn(f) => f", "fn(f, g) => (g, f)"]
  let shown = map (Text.concat . map renderType . tidyVariables . pure) (catMaybes types)
  pure $ shown === ["fn(a) -> a", "fn(a, b) -> (b, a)"]
