{-| @Test.Type.Check.NeverSpec — a declared `Never` admits only a value that
    never arrives (including nested `Array[Never]`, `Option[Never]`, tuples,
    record fields, call arguments, and bare `return`), while a `Never` value
    still fits any expectation. -}
module Pudu.Type.Check.NeverSpec
  ( neverProperties
  ) where

import qualified Data.Text as Text
import Pudu.Type.Check.Common (codes, compile, diagnosticContract)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

neverProperties :: [(String, IO Property)]
neverProperties =
  [ ("a declared Never refuses a value that arrives", testDeclaredNever)
  , ("a nested Never refuses inhabited values", testNestedNever)
  , ("a Never value fits any declared type", testNeverFits)
  , ("a refused Never names both types at the value", testNeverDiagnostic)
  , ("panic is a function from text that never answers", testPanicType)
  ]

testPanicType :: IO Property
testPanicType = do
  asInt <- codes (inside "let x: Int = panic")
  asValue <- codes (inside "let stop: fn(Str) -> Never = panic")
  called <- codes ["module M", "fn run(ok: Bool) -> Int { if ok { 1 } else { panic(\"no\") } }"]
  notText <- codes (inside "panic(5)")
  missing <- codes (inside "panic()")
  pure $ conjoin
    [ counterexample "panic is no integer" (asInt === ["E3001"])
    , counterexample "panic is a function value" (asValue === [])
    , counterexample "a call fits any result" (called === [])
    , counterexample "the message is text" (notText === ["E3001"])
    , counterexample "a message is required" (length missing === 1)
    ]
 where
  inside line = ["module M", "fn run() -> Int {", "  " <> line, "  0", "}"]

testDeclaredNever :: IO Property
testDeclaredNever = do
  topLevel <- codes ["module M", "const STOP: Never = 1"]
  local <- codes ["module M", "fn run() -> Int {", "  let stop: Never = 1", "  0", "}"]
  body <- codes ["module M", "fn stop() -> Never {", "  1", "}"]
  expressionBody <- codes ["module M", "fn stop() -> Never = \"text\""]
  returned <- codes ["module M", "fn stop() -> Never {", "  return 1", "}"]
  bare <- codes ["module M", "fn stop() -> Never {", "  return", "}"]
  recField <- codes ["module M", "type Box = { v: Never }", "fn run() -> Int {", "  let _ = Box{ v: 1 }", "  0", "}"]
  callArg <- codes ["module M", "fn take(x: Never) -> Int { 0 }", "fn run() -> Int {", "  take(1)", "}"]
  assignVar <- codes ["module M", "fn diverge() -> Never { loop {} }", "fn run() -> Int {", "  var x: Never = diverge()", "  x = 1", "  0", "}"]
  assignField <- codes ["module M", "type Box = { mut v: Never }", "fn diverge() -> Never { loop {} }", "fn run() -> Int {", "  var b = Box{ v: diverge() }", "  b.v = 1", "  0", "}"]
  defaultParam <- codes ["module M", "fn run(x: Never = 1) -> Int { 0 }"]
  pure $ conjoin
    [ counterexample "top-level const binding" (topLevel === ["E3001"])
    , counterexample "local binding" (local === ["E3001"])
    , counterexample "block body" (body === ["E3001"])
    , counterexample "expression body" (expressionBody === ["E3001"])
    , counterexample "return with a value" (returned === ["E3001"])
    , counterexample "bare return" (bare === ["E3001"])
    , counterexample "record field" (recField === ["E3001"])
    , counterexample "call argument" (callArg === ["E3001"])
    , counterexample "variable assignment" (assignVar === ["E3001"])
    , counterexample "field assignment" (assignField === ["E3001"])
    , counterexample "default parameter" (defaultParam === ["E3001"])
    ]

testNestedNever :: IO Property
testNestedNever = do
  arrElem <- codes ["module M", "fn run() -> Int {", "  let xs: Array[Never] = [1]", "  0", "}"]
  optElem <- codes ["module M", "fn run() -> Int {", "  let o: Option[Never] = Some(1)", "  0", "}"]
  tupElem <- codes ["module M", "fn run() -> Int {", "  let t: (Int, Never) = (1, 2)", "  0", "}"]
  fnRet <- codes ["module M", "fn idInt(x: Int) -> Int { x }", "fn run() -> Int {", "  let f: fn(Int) -> Never = idInt", "  0", "}"]
  fnParamRefuse <- codes ["module M", "fn takesNever(x: Never) -> Int { 1 }", "fn run() -> Int {", "  let f: fn(Int) -> Int = takesNever", "  0", "}"]
  fnParamAccept <- codes ["module M", "fn takesInt(x: Int) -> Int { x }", "fn run() -> Int {", "  let f: fn(Never) -> Int = takesInt", "  0", "}"]
  emptyArr <- codes ["module M", "fn run() -> Int {", "  let xs: Array[Never] = []", "  0", "}"]
  noneOpt <- codes ["module M", "fn run() -> Int {", "  let o: Option[Never] = None", "  0", "}"]
  pure $ conjoin
    [ counterexample "Array[Never] refuses [1]" (arrElem === ["E3001"])
    , counterexample "Option[Never] refuses Some(1)" (optElem === ["E3001"])
    , counterexample "(Int, Never) refuses (1, 2)" (tupElem === ["E3001"])
    , counterexample "fn(Int) -> Never refuses fn(Int) -> Int" (fnRet === ["E3001"])
    , counterexample "fn(Int) -> Int refuses fn(Never) -> Int" (fnParamRefuse === ["E3001"])
    , counterexample "fn(Never) -> Int accepts fn(Int) -> Int" (fnParamAccept === [])
    , counterexample "Array[Never] accepts []" (emptyArr === [])
    , counterexample "Option[Never] accepts None" (noneOpt === [])
    ]

testNeverFits :: IO Property
testNeverFits = do
  diverging <- codes ["module M", "fn stop() -> Never {", "  panic(\"stop\")", "}"]
  forwarded <- codes ["module M", "fn stop() -> Never {", "  panic(\"stop\")", "}", "fn again() -> Never {", "  stop()", "}"]
  bound <- codes ["module M", "fn run() -> Int {", "  let stop: Never = panic(\"stop\")", "  0", "}"]
  asInt <- codes ["module M", "fn run() -> Int {", "  let n: Int = panic(\"stop\")", "  n", "}"]
  joined <- codes ["module M", "fn pick(flag: Bool) -> Int {", "  if flag { 1 } else { panic(\"stop\") }", "}"]
  early <- codes ["module M", "fn pick(flag: Bool) -> Int {", "  let n = if flag { return 1 } else { 2 }", "  n", "}"]
  arrNeverToInt <- codes ["module M", "fn run() -> Int {", "  let xs: Array[Int] = [panic(\"stop\")]", "  0", "}"]
  pure $ conjoin
    [ counterexample "a diverging body" (diverging === [])
    , counterexample "a call to a Never function" (forwarded === [])
    , counterexample "a Never binding of a diverging value" (bound === [])
    , counterexample "a diverging value as Int" (asInt === [])
    , counterexample "a diverging branch joins" (joined === [])
    , counterexample "a returning branch joins" (early === [])
    , counterexample "Array[Int] accepts [panic(...)]" (arrNeverToInt === [])
    ]

testNeverDiagnostic :: IO Property
testNeverDiagnostic = do
  let source = Text.unlines ["module M", "fn run() -> Int {", "  let stop: Never = 42", "  0", "}"]
  result <- compile source
  pure (diagnosticContract source "42" "E3001" "expected Never, found Int" (Just "change the value, or change the declared type it must match") result)
