{-| @Test.Type.Check.DiscardSpec — discarded collection results in loops and no-else branches -}
module Pudu.Type.Check.DiscardSpec
  ( testDiscardedBlockResults
  ) where

import Pudu.Type.Check.Common (codes)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

testDiscardedBlockResults :: IO Property
testDiscardedBlockResults = do
  inFor <- codes
    [ "module M"
    , "fn run(items: Array[Int]) -> Array[Int] {"
    , "  var out: Array[Int] = []"
    , "  for x in items {"
    , "    out.push(x)"
    , "  }"
    , "  out"
    , "}"
    ]
  inWhile <- codes
    [ "module M"
    , "fn run() -> Array[Int] {"
    , "  var out: Array[Int] = []"
    , "  var i = 0"
    , "  while i < 3 {"
    , "    i = i + 1"
    , "    out.push(i)"
    , "  }"
    , "  out"
    , "}"
    ]
  inWhileLet <- codes
    [ "module M"
    , "fn run(x: Option[Int]) -> Array[Int] {"
    , "  var out: Array[Int] = []"
    , "  while let Some(v) = x {"
    , "    out.push(v)"
    , "  }"
    , "  out"
    , "}"
    ]
  inLoop <- codes
    [ "module M"
    , "fn run() -> Array[Int] {"
    , "  var out: Array[Int] = []"
    , "  loop {"
    , "    out.push(1)"
    , "  }"
    , "  out"
    , "}"
    ]
  inIfNoElse <- codes
    [ "module M"
    , "fn run(flag: Bool) -> Array[Int] {"
    , "  var out: Array[Int] = []"
    , "  if flag {"
    , "    out.push(1)"
    , "  }"
    , "  out"
    , "}"
    ]
  inIfLetNoElse <- codes
    [ "module M"
    , "fn run(x: Option[Int]) -> Array[Int] {"
    , "  var out: Array[Int] = []"
    , "  if let Some(v) = x {"
    , "    out.push(v)"
    , "  }"
    , "  out"
    , "}"
    ]
  assignedInFor <- codes
    [ "module M"
    , "fn run(items: Array[Int]) -> Array[Int] {"
    , "  var out: Array[Int] = []"
    , "  for x in items {"
    , "    out = out.push(x)"
    , "  }"
    , "  out"
    , "}"
    ]
  usedInIfElse <- codes
    [ "module M"
    , "fn run(flag: Bool) -> Array[Int] {"
    , "  let out: Array[Int] = []"
    , "  if flag { out.push(1) } else { out }"
    , "}"
    ]
  usedInIfLetElse <- codes
    [ "module M"
    , "fn run(x: Option[Int]) -> Array[Int] {"
    , "  let out: Array[Int] = []"
    , "  if let Some(v) = x { out.push(v) } else { out }"
    , "}"
    ]
  userMethodInFor <- codes
    [ "module M"
    , "type Bag = { size: Int }"
    , "trait Fill { fn push(self: &Self, value: Int) -> Int }"
    , "impl Fill for Bag { fn push(self: &Self, value: Int) -> Int { value } }"
    , "fn run(bag: Bag, items: Array[Int]) -> Int {"
    , "  for x in items {"
    , "    bag.push(x)"
    , "  }"
    , "  bag.size"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "discarded push in for body is W3002" (inFor === ["W3002"])
    , counterexample "discarded push in while body is W3002" (inWhile === ["W3002"])
    , counterexample "discarded push in while let body is W3002" (inWhileLet === ["W3002"])
    , counterexample "discarded push in loop body is W3002" (inLoop === ["W3002"])
    , counterexample "discarded push in if without else is W3002" (inIfNoElse === ["W3002"])
    , counterexample "discarded push in if let without else is W3002" (inIfLetNoElse === ["W3002"])
    , counterexample "assigning push back in for is clean" (assignedInFor === [])
    , counterexample "if-else returning push result is clean" (usedInIfElse === [])
    , counterexample "if-let-else returning push result is clean" (usedInIfLetElse === [])
    , counterexample "user-defined push in for is clean" (userMethodInFor === [])
    ]
