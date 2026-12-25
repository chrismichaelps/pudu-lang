{-| @Test.Type.Check.DroppedBranchSpec — where nothing reads a value, branches
    need not agree and a call needs no name for its answer; where something
    does, they still must. -}
module Pudu.Type.Check.DroppedBranchSpec (droppedBranchProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Test.QuickCheck (Property, conjoin, counterexample, (===))

import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Common (outcomeOf)
import Pudu.Eval.Render (renderValue)
import Pudu.Type.Check.Common (codes)

droppedBranchProperties :: [(String, IO Property)]
droppedBranchProperties =
  [ ("dropped values: branches of a statement need not agree", conjoin <$> mapM (reports []) free)
  , ("dropped values: a function answering nothing drops the call at its end", conjoin <$> mapM (reports []) ends)
  , ("dropped values: a plain value is still reported", conjoin <$> mapM (uncurry reports) plain)
  , ("dropped values: branches something reads must still agree", conjoin <$> mapM (reports ["E3001"]) wanted)
  , ("dropped values: every effect runs and the answer is ()", effects)
  ]

reports :: [Text] -> Text -> IO Property
reports expected body = do
  found <- codes (["module M", "fn one() -> Int { 1 }", "fn put(n: Int) -> Result[Int, Str] { Ok(n) }"] <> Text.lines body)
  pure (counterexample (Text.unpack body) (found === expected))

within :: Text -> Text
within body = "fn run(n: Int, o: Option[Int]) -> Int {\n" <> body <> "\n n\n}"

free :: [Text]
free = map within
  [ " match n {\n case 1 => put(1)\n case _ => ()\n }"
  , " if n > 1 { put(n) } else { one() }"
  , " if n > 1 { put(n) } else if n > 0 { () } else { one() }"
  , " if let Some(k) = o { put(k) } else { () }"
  , " for i in 0..n {\n match i {\n case 1 => put(1)\n case 2 => { one() }\n case _ => ()\n }\n }"
  , " var i = 0\n while i < n {\n i += 1\n if i > 2 { put(i) } else { one() }\n }"
  , " if n > 0 {\n match n {\n case 1 => put(1)\n case _ => one()\n }\n }"
  , " match n {\n case 1 => { return 4 }\n case 2 => panic(\"two\")\n case _ => put(2)\n }"
  ]

ends :: [Text]
ends =
  [ "fn say() -> () {\n put(1)\n}"
  , "fn say() -> () = put(1)"
  , "fn say(n: Int) -> () {\n if n > 0 { put(1) } else { () }\n}"
  , "fn say(n: Int) -> () {\n match n {\n case 0 => put(1)\n case _ => one()\n }\n}"
  , "fn say() -> () {\n let f = |x: Int| -> () { put(x) }\n f(1)\n}"
  ]

plain :: [([Text], Text)]
plain =
  [ (["W3004"], within " match n {\n case 1 => 5\n case _ => ()\n }")
  , (["W3002"], within " let xs = [1]\n if n > 1 { xs.push(1) } else { () }")
  , (["E3001"], "fn say() -> () {\n 3\n}")
  , (["E3001"], "fn say(n: Int) -> () {\n n + 1\n}")
  ]

wanted :: [Text]
wanted =
  [ "fn run(n: Int) -> Int {\n let k = if n > 1 { put(n) } else { one() }\n n\n}"
  , "fn run(n: Int) -> Int {\n match n {\n case 1 => put(1)\n case _ => 2\n }\n}"
  ]

effects :: IO Property
effects = do
  outcome <- outcomeOf
    [ "fn mark(log: &mut Array[Int], n: Int) -> Int {\n *log = (*log).push(n)\n n\n}"
    , "fn both(log: &mut Array[Int], n: Int) -> () {\n if n > 1 { mark(log, n) } else { () }\n}"
    ]
    [ "var log: Array[Int] = []"
    , "for i in 0..4 {\n match i {\n case 1 => mark(&mut log, 10)\n case 2 => { mark(&mut log, 20)\n mark(&mut log, 21) }\n case _ => ()\n }\n }"
    , "let answer = both(&mut log, 5)"
    ]
    "(log, answer)"
  pure (fmap renderValue (outcomeValue outcome) === Just "([10, 20, 21, 5], ())")
