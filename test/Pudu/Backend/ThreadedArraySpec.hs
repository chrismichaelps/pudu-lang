{-| @Test.Backend.ThreadedArraySpec — arrays threaded through calls move, never copy. -}
module Pudu.Backend.ThreadedArraySpec (threadedArrayProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Backend.FrameRuntimeSpec (execute, withCompiler)
import System.Exit (ExitCode (..))
import Test.QuickCheck (Property, (===))

threadedArrayProperties :: [(String, IO Property)]
threadedArrayProperties =
  [ ("an array threaded through a call grows in place", testThreadedArrays)
  , ("a literal argument does not stop the caller's move", testThreadedLiterals)
  , ("a loop in a returned branch moves its array into each call", testBranchLoop)
  , ("a loop around another loop moves its array into each call", testNestedLoop)
  ]

-- A copy per call allocates a box per call; moving on both sides keeps one.
testThreadedArrays :: IO Property
testThreadedArrays = withCompiler $ \cc root -> do
  result <- execute cc root (threaded "values") 0 (boxBudget 16)
  pure $ result === Right (ExitSuccess, "", "")

-- The literal allocates one box per call; a copy per call would add another.
testThreadedLiterals :: IO Property
testThreadedLiterals = withCompiler $ \cc root -> do
  result <- execute cc root (threaded "[7, 3]") 0 (boxBudget 2100)
  pure $ result === Right (ExitSuccess, "", "")

-- The `for` loop sits in the `else` branch the function returns; its own
-- `break` stays inside the branch, so the array still moves into each call.
testBranchLoop :: IO Property
testBranchLoop = withCompiler $ \cc root -> do
  result <- execute cc root branchLoop 0 (boxBudget 16)
  pure $ result === Right (ExitSuccess, "", "")

-- The inner loop's `break` targets the inner loop, so the outer body still
-- reassigns the array before reading it again.
testNestedLoop :: IO Property
testNestedLoop = withCompiler $ \cc root -> do
  result <- execute cc root nestedLoop 0 (boxBudget 16)
  pure $ result === Right (ExitSuccess, "", "")

-- A program threading one array through 2,000 calls, each given `argument`.
threaded :: Text -> Text
threaded argument = Text.unlines
  [ "module Main"
  , "fn grown(out: Array[Int], values: Array[Int]) -> Array[Int] {"
  , "  var bytes = out", "  for value in values {", "    bytes = bytes.push(value)", "  }", "  bytes", "}"
  , "fn main() -> Int {"
  , "  let values = [7, 3]", "  var out: Array[Int] = []", "  var i = 0"
  , "  while i < 2000 {", "    out = grown(out, " <> argument <> ")", "    i = i + 1", "  }"
  , "  if out.length() != 4000 || values.length() != 2 { return 8 }"
  , "  out[3999] - 3", "}" ]

-- The argument multiplies, so only the tail walk can hand the array over.
branchLoop :: Text
branchLoop = Text.unlines
  [ "module Main"
  , "fn grown(out: Array[Int], value: Int) -> Array[Int] { out.push(value) }"
  , "fn built(text: Str) -> Result[Array[Int], Int] {"
  , "  if text.length() % 2 != 0 { Err(text.length()) } else {"
  , "    var out: Array[Int] = []", "    var index = 0"
  , "    for character in text.chars() {"
  , "      out = grown(out, index * 3)", "      index = index + 1", "    }"
  , "    Ok(out)", "  }", "}"
  , "fn main() -> Int {"
  , "  match built(\"ab\".repeat(1000)) {"
  , "    case Ok(out) => if out.length() != 2000 { 8 } else { out[1999] - 5997 }"
  , "    case Err(_) => 9", "  }", "}" ]

nestedLoop :: Text
nestedLoop = Text.unlines
  [ "module Main"
  , "fn grown(out: Array[Int], value: Int) -> Array[Int] { out.push(value) }"
  , "fn built(count: Int) -> Array[Int] {"
  , "  var out: Array[Int] = []", "  var i = 0"
  , "  while i < count {"
  , "    while true {", "      i = i + 1", "      break", "    }"
  , "    out = grown(out, i * 3)", "  }"
  , "  out", "}"
  , "fn main() -> Int {"
  , "  let out = built(2000)"
  , "  if out.length() != 2000 { 8 } else { out[1999] - 6000 }", "}" ]

-- The C program's box allocator, failing past `most` boxes.
boxBudget :: Int -> Text -> Text
boxBudget most = Text.replace
  "    box = malloc(sizeof(pudu_box) + members * sizeof(pudu_cell));"
  (Text.unlines
    [ "    static size_t test_boxes = 0;"
    , "    if (++test_boxes > " <> Text.pack (show most) <> ") pudu_memory_failure();"
    , "    box = malloc(sizeof(pudu_box) + members * sizeof(pudu_cell));" ])
