{-| @Test.Repl.Session.SuggestSpec — what Tab offers for an unfinished entry -}
module Pudu.Repl.Session.SuggestSpec (suggestProperties) where

import Control.Monad (foldM)
import Data.Text (Text)
import Pudu.Repl.Complete (CompletionSource (..))
import Pudu.Repl.Session (EntryResult (..), Session, emptySession, inspectSession, sessionVisibleNames)
import Pudu.Repl.Session.Common (submit)
import Pudu.Repl.Suggest (Suggestions (..), suggestionsFor)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

suggestProperties :: [(String, IO Property)]
suggestProperties =
  [ ("Tab offers a named receiver's members wherever the receiver stands", testReceivers)
  , ("Tab offers a record's fields and an implementation's methods", testRecords)
  , ("Tab offers names, modules and an imported module's exports", testNames)
  , ("Tab offers nothing for a receiver with no known type", testUnknown)
  , ("Tab completes an interpolation's expression and nothing in quoted text", testQuoted)
  , ("Tab offers a receiver's members in a construct not yet finished", testUnfinished)
  ]

after :: [Text] -> IO Session
after = foldM (\session entry -> resultSession <$> submit session entry) emptySession

suggest :: Session -> Text -> IO (Text, [Text])
suggest session line = do
  (resolution, _) <- inspectSession session
  let source = CompletionSource{sourceSessionNames = maybe [] sessionVisibleNames resolution}
  Suggestions{suggestedWord, suggestedNames} <- suggestionsFor source session line
  pure (suggestedWord, suggestedNames)

offers :: Session -> Text -> Text -> [Text] -> IO Property
offers session line word names = do
  (replaced, found) <- suggest session line
  pure $ counterexample (show line <> " offered " <> show found) $
    conjoin [replaced === word, property (all (`elem` found) names)]

exactly :: Session -> Text -> [Text] -> IO Property
exactly session line names = do
  (_, found) <- suggest session line
  pure (counterexample (show line) (found === names))

testReceivers :: IO Property
testReceivers = do
  session <- after ["let xs = [1, 2, 4]", "let words = [\"b\", \"a\"]"]
  conjoin <$> sequence
    [ offers session "xs." "" ["join", "length", "map", "toText"]
    , exactly session "xs.jo" ["join"]
    , exactly session "xs.le" ["length"]
    , exactly session "print(xs.jo" ["join"]
    , exactly session "let ys = xs.rev" ["reverse"]
    , exactly session "xs.reverse().jo" ["join"]
    , exactly session "xs[0].signu" ["signum"]
    , exactly session "words[0].toUp" ["toUpper"]
    , exactly session "[1, 2].jo" ["join"]
    , exactly session "\"text\".toUp" ["toUpper"]
    , exactly session ":type xs.jo" ["join"]
    , exactly session ":t xs.jo" ["join"]
    , exactly session ":time xs.jo" ["join"]
    ]

testRecords :: IO Property
testRecords = do
  session <- after
    [ "type Point = {across: Int, down: Int}"
    , "trait Total { fn total(self: &Self) -> Int }"
    , "impl Total for Point { fn total(self: &Self) -> Int { self.across + self.down } }"
    , "let point = Point{across: 1, down: 2}"
    ]
  conjoin <$> sequence
    [ offers session "point." "" ["across", "down", "total"]
    , exactly session "point.acr" ["across"]
    , exactly session "point.across.signu" ["signum"]
    ]

testNames :: IO Property
testNames = do
  session <- after ["import Std.Text as Text", "let measured = 1"]
  conjoin <$> sequence
    [ exactly session "meas" ["measured"]
    , exactly session "let other = meas" ["measured"]
    , exactly session ":type meas" ["measured"]
    , exactly session "Text.padR" ["padRight"]
    , exactly session ":browse Std.Js" ["Std.Json", "Std.Json.Patch", "Std.Json.Pointer", "Std.Json.Rules"]
    , offers session "import Std.Ar" "Std.Ar" ["Std.Args"]
    , exactly session ":unse" [":unset"]
    ]

testUnknown :: IO Property
testUnknown = do
  session <- after ["let xs = [1]"]
  conjoin <$> sequence
    [ exactly session "nowhere." []
    , exactly session ".len" []
    , exactly session "xs.zzz" []
    ]

testQuoted :: IO Property
testQuoted = do
  session <- after ["let xs = [1, 2, 4]"]
  conjoin <$> sequence
    [ exactly session "print(\"total {xs.le" ["length"]
    , offers session "print(\"total {xs." "" ["join", "length"]
    , exactly session "\"{xs.le" ["length"]
    , exactly session "\"{xs.length()} of {xs.jo" ["join"]
    , exactly session "\"{xs.reverse().jo" ["join"]
    , exactly session "\"{\"-\".toUp" ["toUpper"]
    , exactly session "print('\"', xs.jo" ["join"]
    , exactly session ":type \"{xs.jo" ["join"]
    , exactly session "\"xs.le" []
    , exactly session "\"see xs.wh" []
    , exactly session "print(\"wh" []
    , exactly session "\"a \\\"xs.le" []
    , exactly session "\"\\{xs.le" []
    , exactly session "\"{xs.length()} xs.le" []
    , exactly session "xs.length() // xs.le" []
    ]

testUnfinished :: IO Property
testUnfinished = do
  session <- after ["let xs = [1, 2, 4]", "let ready = Some(true)"]
  conjoin <$> sequence
    [ exactly session (before <> "xs.jo") ["join"]
    | before <- ["(", "let t = (", "if ", "match ", "for x in ", "while ", "if ready.isSome() && ", "[1, "]
    ]
