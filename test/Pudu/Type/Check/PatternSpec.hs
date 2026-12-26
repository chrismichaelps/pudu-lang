{-| @Test.Type.Check.PatternSpec — match exhaustiveness, reachability, and borrow pattern matching -}
module Pudu.Type.Check.PatternSpec
  ( patternProperties
  , testExhaustiveness
  , testUnsettledCoverage
  , testTupleCoverage
  , testSequenceCoverage
  , testNestedConstructorNamespaces
  , testMatchThroughBorrow
  , testAlternativeBindings
  ) where

import qualified Pudu.Compiler.Program.Common as Program
import Pudu.Type.Check.Common
  ( codes
  , codesOfExpression
  , typeOf
  , compile
  , diagnosticContract
  )
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Type.Check.DataSpec (colorProgram)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

patternProperties :: [(String, IO Property)]
patternProperties =
  [ ("a match reads through a borrow", testMatchThroughBorrow)
  , ("matches are checked for coverage and reachability", testExhaustiveness)
  , ("a match on a literal without a written type is checked for coverage", testUnsettledCoverage)
  , ("tuple coverage retains correlated Option combinations", testTupleCoverage)
  , ("array coverage follows the lengths sequence patterns name", testSequenceCoverage)
  , ("nested coverage follows canonical constructor owners", testNestedConstructorNamespaces)
  , ("alternative patterns share names at one compatible type", testAlternativeBindings)
  ]

testAlternativeBindings :: IO Property
testAlternativeBindings = do
  shared <- codes (program "Option[(Int, Int)]" "Some((n, 1)) | Some((n, 2))" "n")
  nested <- codes (program "Option[(Int, Int)]" "Some((n, 1 | 2))" "n")
  mismatch <- codes (program "Option[(Int, Int)]" "Some((n, 1)) | Some((m, 2))" "0")
  let mismatchSource = Text.unlines (program "Option[(Int, Int)]" "Some((n, 1)) | Some((m, 2))" "0")
  mismatchDiagnostic <- compile mismatchSource
  firstDuplicate <- codes (program "Option[(Int, Int)]" "Some((n, n)) | Some((n, 2))" "n")
  laterDuplicate <- codes (program "Option[(Int, Int)]" "Some((n, 1)) | Some((n, n))" "n")
  incompatible <- codes
    [ "module M", "type Choice = Number(Int) | Text(Str)"
    , "fn run(value: Choice) -> Int {"
    , "  match value { case Number(n) | Text(n) => 0 }", "}" ]
  missing <- codes (program "Option[Int]" "Some(n) | Missing(n)" "n")
  escaped <- codes
    [ "module M", "fn run(value: Option[Int]) -> Int {"
    , "  match value { case Some(n) | Some(n) => n case None => 0 }"
    , "  n", "}" ]
  pure $ conjoin
    [ counterexample "a shared name is declared once" (shared === [])
    , counterexample "nested alternatives retain enclosing bindings" (nested === [])
    , counterexample "different name sets are refused" (mismatch === ["E2019"])
    , diagnosticContract mismatchSource "Some((m, 2))" "E2019"
        "pattern alternatives bind different names"
        (Just "bind the same names in every alternative") mismatchDiagnostic
    , counterexample "duplicates in the first branch remain errors" (firstDuplicate === ["E2001"])
    , counterexample "duplicates in a later branch remain errors" (laterDuplicate === ["E2001"])
    , counterexample "corresponding payload types must unify" (incompatible === ["E3001"])
    , counterexample "later constructor paths are resolved" (missing === ["E2010"])
    , counterexample "shared names do not escape their match" (escaped === ["E2010"])
    ]
 where
  program kind pattern' result =
    [ "module M", "fn run(value: " <> kind <> ") -> Int {"
    , "  match value { case " <> pattern' <> " => " <> result <> " case _ => 0 }", "}" ]

testUnsettledCoverage :: IO Property
testUnsettledCoverage = do
  integer <- run "70" ["case 1 => 0", "case 2 => 5"]
  float <- run "0.5" ["case 0.0 => 0", "case 1.0 => 5"]
  range <- run "70" ["case 0..=11 => 0"]
  alternative <- run "70" ["case 1 | 2..=5 => 0"]
  guarded <- run "70" ["case n if n > 10 => 0"]
  pair <- run "(70, 1)" ["case (1, _) => 0", "case (_, 1) => 5"]
  answered <- codes
    [ "module M", "fn run() -> Int {", "  let subject = 70"
    , "  match subject { case 1 => 0 }", "}" ]
  wildcard <- run "70" ["case 1 => 0", "case _ => 5"]
  binding <- run "70" ["case 1 => 0", "case n => 5"]
  misspelled <- run "70" ["case Missing(n) => 0"]
  let source = Text.unlines (program "70" ["case 1 => 0"])
  diagnostic <- compile source
  pure $ conjoin
    [ counterexample "integer literals leave values" (integer === ["E5001"])
    , counterexample "float literals leave values" (float === ["E5001"])
    , counterexample "a range leaves values" (range === ["E5001"])
    , counterexample "alternatives leave values" (alternative === ["E5001"])
    , counterexample "a guarded binding does not cover" (guarded === ["E5001"])
    , counterexample "a pair of literals leaves values" (pair === ["E5001"])
    , counterexample "a match checked against a type is covered too" (answered === ["E5001"])
    , counterexample "a wildcard covers the rest" (wildcard === [])
    , counterexample "a binding covers the rest" (binding === [])
    , counterexample "an unknown constructor is reported once" (misspelled === ["E2010"])
    , diagnosticContract source "match subject" "E5001"
        "match does not cover every value"
        (Just "add a wildcard case for the values the arms do not name") diagnostic
    ]
 where
  run subject arms = codes (program subject arms)
  program subject arms =
    [ "module M", "fn run() -> Int {", "  let subject = " <> subject
    , "  let answer = match subject {" ] <> arms <> ["  }", "  answer", "}"]

testExhaustiveness :: IO Property
testExhaustiveness = do
  complete <- codes (colorProgram <>
    [ "fn run(c: Color) -> Int {"
    , "  match c {"
    , "    case Red => 1"
    , "    case Green => 2"
    , "    case Blue => 3"
    , "  }"
    , "}"
    ])
  missing <- codes (colorProgram <>
    [ "fn run(c: Color) -> Int {"
    , "  match c {"
    , "    case Red => 1"
    , "    case Green => 2"
    , "  }"
    , "}"
    ])
  wildcard <- codes (colorProgram <>
    [ "fn run(c: Color) -> Int {"
    , "  match c {"
    , "    case Red => 1"
    , "    case _ => 0"
    , "  }"
    , "}"
    ])
  guarded <- codes (colorProgram <>
    [ "fn run(c: Color) -> Int {"
    , "  match c {"
    , "    case Red => 1"
    , "    case Green => 2"
    , "    case other if true => 3"
    , "  }"
    , "}"
    ])
  option <- codes ["module M", "fn run(value: Option[Int]) -> Int { match value { case Some(v) => v } }"]
  openDomain <- codes ["module M", "fn run(value: Int) -> Int { match value { case 1 => 1 } }"]
  unreachable <- codes (colorProgram <>
    [ "fn run(c: Color) -> Int {"
    , "  match c {"
    , "    case _ => 0"
    , "    case Red => 1"
    , "  }"
    , "}"
    ])
  payloadTested <- codes ["module M", "fn run(value: Option[Int]) -> Int { match value { case Some(1) => 1 case None => 0 } }"]
  repeatedName <- codes (colorProgram <>
    [ "fn run(c: Color) -> Int {"
    , "  match c {"
    , "    case Red => 1"
    , "    case Red => 2"
    , "    case Green => 3"
    , "    case Blue => 4"
    , "  }"
    , "}"
    ])
  repeatedLiteral <- codes
    [ "module M"
    , "fn run(n: Int) -> Int { match n { case 1 => 1 case 1 => 2 case _ => 0 } }"
    ]
  repeatedAlternative <- codes (colorProgram <>
    [ "fn run(c: Color) -> Int {"
    , "  match c {"
    , "    case Red | Green => 1"
    , "    case Red => 2"
    , "    case Blue => 3"
    , "  }"
    , "}"
    ])
  widerAlternative <- codes (colorProgram <>
    [ "fn run(c: Color) -> Int {"
    , "  match c {"
    , "    case Red | Green => 1"
    , "    case Green | Blue => 2"
    , "  }"
    , "}"
    ])
  distinctPayloads <- codes
    [ "module M"
    , "fn run(value: Option[Int]) -> Int {"
    , "  match value { case Some(1) => 1 case Some(2) => 2 case Some(n) => n case None => 0 }"
    , "}"
    ]
  capturedWrite <- codes
    [ "module M"
    , "fn run() -> Int {"
    , "  var seen = 0"
    , "  let bump = fn() -> Int {"
    , "    seen = 9"
    , "    1"
    , "  }"
    , "  let _ran = bump()"
    , "  seen"
    , "}"
    ]
  ownWrite <- codes
    [ "module M"
    , "fn run() -> Int {"
    , "  let counted = fn() -> Int {"
    , "    var inner = 0"
    , "    inner = 5"
    , "    inner"
    , "  }"
    , "  counted()"
    , "}"
    ]
  outerWrite <- codes
    [ "module M"
    , "fn run() -> Int {"
    , "  var seen = 0"
    , "  seen = 9"
    , "  seen"
    , "}"
    ]
  derefWrite <- codes
    [ "module M"
    , "fn bump(score: &mut Int) -> () {"
    , "  *score = *score + 1"
    , "}"
    ]
  fieldWrite <- codes
    [ "module M"
    , "type Tally = { mut count: Int }"
    , "fn run() -> Int {"
    , "  var tally = Tally{count: 1}"
    , "  tally.count = 2"
    , "  tally.count"
    , "}"
    ]
  elementWrite <- codes
    [ "module M"
    , "fn run() -> Int {"
    , "  var items = [1, 2]"
    , "  items[0] = 5"
    , "  items[0]"
    , "}"
    ]
  nestedBooleans <- codes
    [ "module M"
    , "fn run(value: Result[Bool, Int]) -> Int {"
    , "  match value { case Err(_) => 0 case Ok(true) => 1 case Ok(false) => 2 }"
    , "}"
    ]
  nestedVariants <- codes
    [ "module M"
    , "fn run(value: Result[Option[Int], Int]) -> Int {"
    , "  match value { case Err(_) => 0 case Ok(None) => 1 case Ok(Some(_)) => 2 }"
    , "}"
    ]
  nestedHalfBoolean <- codes
    [ "module M"
    , "fn run(value: Result[Bool, Int]) -> Int {"
    , "  match value { case Err(_) => 0 case Ok(true) => 1 }"
    , "}"
    ]
  nestedHalfVariant <- codes
    [ "module M"
    , "fn run(value: Result[Option[Int], Int]) -> Int {"
    , "  match value { case Err(_) => 0 case Ok(None) => 1 }"
    , "}"
    ]
  nestedLiteral <- codes
    [ "module M"
    , "fn run(value: Result[Int, Int]) -> Int {"
    , "  match value { case Err(_) => 0 case Ok(1) => 1 }"
    , "}"
    ]
  guardTakesNothing <- codes (colorProgram <>
    [ "fn run(c: Color) -> Int {"
    , "  match c {"
    , "    case Red if false => 0"
    , "    case Red => 1"
    , "    case Green => 2"
    , "    case Blue => 3"
    , "  }"
    , "}"
    ])
  pure $ conjoin
    [ counterexample "every constructor covered" (complete === [])
    , counterexample "a missing constructor is reported" (missing === ["E5001"])
    , counterexample "a wildcard covers the rest" (wildcard === [])
    , counterexample "a guarded arm does not cover" (guarded === ["E5001"])
    , counterexample "Option must cover None" (option === ["E5001"])
    , counterexample "an open domain needs a wildcard" (openDomain === ["E5001"])
    , counterexample "two booleans under one constructor cover it"
        (nestedBooleans === [])
    , counterexample "two variants under one constructor cover it"
        (nestedVariants === [])
    , counterexample "one of two booleans does not" (nestedHalfBoolean === ["E5001"])
    , counterexample "one of two variants does not" (nestedHalfVariant === ["E5001"])
    , counterexample "a literal payload covers nothing" (nestedLiteral === ["E5001"])
    , counterexample "a write to a captured name is refused" (capturedWrite === ["E3076"])
    , counterexample "a closure writes its own bindings" (ownWrite === [])
    , counterexample "a write outside any closure is untouched" (outerWrite === [])
    , counterexample "a write through an exclusive reference is accepted" (derefWrite === [])
    , counterexample "a write to a mut field of a var is accepted" (fieldWrite === [])
    , counterexample "a write to an element of a var array is accepted" (elementWrite === [])
    , counterexample "an arm after a wildcard is unreachable" (unreachable === ["W5001"])
    , counterexample "a tested payload does not cover its constructor"
        (payloadTested === ["E5001"])
    , counterexample "a repeated constructor is unreachable" (repeatedName === ["W5001"])
    , counterexample "a repeated literal is unreachable" (repeatedLiteral === ["W5001"])
    , counterexample "a name an earlier alternative took is unreachable"
        (repeatedAlternative === ["W5001"])
    , counterexample "an alternative naming something new is reachable"
        (widerAlternative === [])
    , counterexample "distinct payload tests do not subsume each other"
        (distinctPayloads === [])
    , counterexample "a guarded arm leaves its pattern for a later one"
        (guardTakesNothing === [])
    ]

testMatchThroughBorrow :: IO Property
testMatchThroughBorrow = do
  borrowed <- codes
    [ "module M"
    , "fn ask(value: &Option[Int]) -> Bool {"
    , "  match value {"
    , "    case Some(_) => true"
    , "    case None => false"
    , "  }"
    , "}"
    ]
  owned <- codes
    [ "module M"
    , "fn ask(value: Option[Int]) -> Bool {"
    , "  match value {"
    , "    case Some(_) => true"
    , "    case None => false"
    , "  }"
    , "}"
    ]
  stillExhaustive <- codes
    [ "module M"
    , "fn ask(value: &Option[Int]) -> Bool {"
    , "  match value {"
    , "    case Some(_) => true"
    , "  }"
    , "}"
    ]
  charCode <- typeOf "'a'.code()"
  unknownChar <- codesOfExpression "'a'.isDigit()"
  pure $ conjoin
    [ counterexample "a borrowed subject matches" (borrowed === [])
    , counterexample "an owned subject still matches" (owned === [])
    , counterexample "exhaustiveness is still checked through the borrow"
        (stillExhaustive === ["E5001"])
    , counterexample "a character answers for its code" (charCode === "Int")
    , counterexample "a character has no other method" (unknownChar === ["E3005"])
    ]

{-| Complete products must check, but independent coverage of their columns
    must never stand in for coverage of every combination. -}
testTupleCoverage :: IO Property
testTupleCoverage = do
  complete <- codes (coverageProgram "(Option[Int], Option[Int])"
    ["(Some(_), Some(_))", "(Some(_), None)", "(None, Some(_))", "(None, None)"])
  grouped <- codes (coverageProgram "(Option[Int], Option[Int])"
    ["(Some(_), _)", "(None, Some(_))", "(None, None)"])
  diagonal <- codes (coverageProgram "(Option[Int], Option[Int])"
    ["(Some(_), Some(_))", "(None, None)"])
  guarded <- codes (coverageProgram "(Option[Int], Option[Int])"
    ["(Some(_), _)", "(None, Some(_))", "(None, None) if true"])
  payload <- codes (coverageProgram "(Option[Int], Option[Int])"
    ["(Some(1), _)", "(None, _)"])
  booleans <- codes (coverageProgram "(Bool, Bool)"
    ["(true, true)", "(true, false)", "(false, true)", "(false, false)"])
  diagonalBool <- codes (coverageProgram "(Bool, Bool)" ["(true, true)", "(false, false)"])
  nested <- codes (coverageProgram "((Option[Int], Bool), Option[Int])"
    ["((Some(_), _), _)", "((None, true), _)", "((None, false), _)"])
  alternatives <- codes (coverageProgram "(Bool, Bool)" ["(true | false, true)", "(_, false)"])
  let source = Text.unlines (coverageProgram "(Option[Int], Option[Int])"
        ["(Some(_), _)", "(None, Some(_))"])
  missing <- compile source
  pure $ conjoin
    [ counterexample "all four combinations" (complete === [])
    , counterexample "grouped wildcard covers all combinations" (grouped === [])
    , counterexample "diagonal leaves two combinations" (diagonal === ["E5001"])
    , counterexample "guarded last combination remains missing" (guarded === ["E5001"])
    , counterexample "open payload test leaves values" (payload === ["E5001"])
    , counterexample "boolean product" (booleans === [])
    , counterexample "boolean diagonal remains incomplete" (diagonalBool === ["E5001"])
    , counterexample "nested tuple product" (nested === [])
    , counterexample "alternatives specialize without losing their row" (alternatives === [])
    , diagnosticContract source "match value" "E5001"
        "match on (Option[Int], Option[Int]) does not cover every value"
        (Just "add a wildcard case for the values the arms do not name") missing
    ]

{-| An array match is decided by the lengths its sequence patterns name: up to
    one past the longest fixed pattern, and as long as the widest `..` pattern. -}
testSequenceCoverage :: IO Property
testSequenceCoverage = do
  emptyOrMore <- codes (coverageProgram "Array[Int]" ["[]", "[_, ..]"])
  lastOrEmpty <- codes (coverageProgram "Array[Int]" ["[..front, last]", "[]"])
  byLength <- codes (coverageProgram "Array[Int]" ["[]", "[_]", "[_, _]", "[_, _, _, ..]"])
  elements <- codes (coverageProgram "Array[Option[Int]]" ["[Some(_), ..]", "[None, ..]", "[]"])
  borrowed <- codes (coverageProgram "&Array[Int]" ["[]", "[_, ..rest]"])
  fixedOnly <- codes (coverageProgram "Array[Int]" ["[]", "[_]"])
  restOnly <- codes (coverageProgram "Array[Int]" ["[_, ..]"])
  gap <- codes (coverageProgram "Array[Int]" ["[]", "[_, _, ..]"])
  missingElement <- codes (coverageProgram "Array[Option[Int]]" ["[Some(_), ..]", "[]"])
  literal <- codes (coverageProgram "Array[Int]" ["[1, ..]", "[]"])
  guarded <- codes (coverageProgram "Array[Int]" ["[x] if x > 0", "[]", "[_, _, ..]"])
  pure $ conjoin
    [ counterexample "empty and one-or-more cover every array" (emptyOrMore === [])
    , counterexample "a suffix pattern and empty cover every array" (lastOrEmpty === [])
    , counterexample "fixed lengths and a longer rest cover every array" (byLength === [])
    , counterexample "element variants under a rest cover every array" (elements === [])
    , counterexample "a borrowed array is covered the same way" (borrowed === [])
    , counterexample "fixed lengths leave longer arrays" (fixedOnly === ["E5001"])
    , counterexample "one-or-more leaves the empty array" (restOnly === ["E5001"])
    , counterexample "a skipped length is missing" (gap === ["E5001"])
    , counterexample "a missing element variant is missing" (missingElement === ["E5001"])
    , counterexample "a literal element covers nothing" (literal === ["E5001"])
    , counterexample "a guarded length does not cover" (guarded === ["E5001"])
    ]

coverageProgram :: Text -> [Text] -> [Text]
coverageProgram subject patterns =
  ["module M", "fn run(value: " <> subject <> ") -> Int {", "  match value {"]
    <> ["    case " <> held <> " => 0" | held <- patterns]
    <> ["  }", "}"]

{-| An unrelated dependency's constructors must neither remove nor supply
    coverage for the canonical type actually carried by an Option. -}
testNestedConstructorNamespaces :: IO Property
testNestedConstructorNamespaces = do
  complete <- Program.codes "test-fixtures/exhaustnamespace/UsesJsonCoverage.pudu"
  reverseOrder <- Program.codes "test-fixtures/exhaustnamespace/UsesJsonCoverageReversed.pudu"
  directValue <- Program.runEntry "test-fixtures/exhaustnamespace/UsesJsonCoverage.pudu"
  indirectValue <- Program.runEntry "test-fixtures/exhaustnamespace/UsesJsonCoverageReversed.pudu"
  missing <- Program.codes "test-fixtures/exhaustnamespace/RejectsJsonCoverage.pudu"
  missingMessages <- Program.messages "test-fixtures/exhaustnamespace/RejectsJsonCoverage.pudu"
  genericProduct <- codes
    [ "module M"
    , "type Pair[T] = Empty | Both(T, T)"
    , "fn run(value: Pair[Bool]) -> Int {"
    , "  match value {"
    , "    case Empty => 0"
    , "    case Both(true, _) => 1"
    , "    case Both(false, true) => 2"
    , "    case Both(false, false) => 3"
    , "  }"
    , "}"
    ]
  genericDiagonal <- codes
    [ "module M"
    , "type Pair[T] = Empty | Both(T, T)"
    , "fn run(value: Pair[Bool]) -> Int {"
    , "  match value {"
    , "    case Empty => 0"
    , "    case Both(true, true) => 1"
    , "    case Both(false, false) => 2"
    , "  }"
    , "}"
    ]
  nestedTuple <- codes
    [ "module M"
    , "fn run(value: Option[(Bool, Bool)]) -> Int {"
    , "  match value {"
    , "    case None => 0"
    , "    case Some((true, _)) => 1"
    , "    case Some((false, true)) => 2"
    , "    case Some((false, false)) => 3"
    , "  }"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "Json cannot remove nested Option coverage" (complete === [])
    , counterexample "dependency order cannot select another constructor owner" (reverseOrder === [])
    , counterexample "every local Atom/Value branch and Json executes" (directValue === Just "\"10:true\"")
    , counterexample "indirect Json loading preserves runtime output" (indirectValue === directValue)
    , counterexample "Json cannot supply a missing local Text branch" (missing === ["E5001"])
    , counterexample "missing nested branch retains constructor diagnostic"
        (missingMessages === ["match on Option does not cover Some"])
    , counterexample "generic positional product is instantiated before coverage" (genericProduct === [])
    , counterexample "generic product correlation remains exact" (genericDiagonal === ["E5001"])
    , counterexample "a tuple payload is checked at its actual instantiated type" (nestedTuple === [])
    ]
