{-| @Test.Type.Check.DataSpec — records, variants, tuples, maps, and sets type checking -}
module Pudu.Type.Check.DataSpec
  ( colorProgram
  , dataProperties
  , testAliasConstruction
  , testDiscardedResult
  , testKeyedTypes
  , testNamedVariants
  , testPreludeData
  , testRecords
  , testTupleIndex
  , testVariants
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (CompileResult (..))
import Pudu.Diagnostic
  ( diagnosticHelp
  , diagnosticMessage
  , diagnosticSpan
  )
import Pudu.Source (spanEnd, spanStart, unOffset)
import Pudu.Type.Check.Common
  ( codes
  , codesOf
  , codesOfExpression
  , compile
  , typeOf
  )
import Test.QuickCheck (Property, conjoin, counterexample, (===))

dataProperties :: [(String, IO Property)]
dataProperties =
  [ ("maps and sets are typed by what they hold", testKeyedTypes)
  , ("a tuple is indexed by a literal position", testTupleIndex)
  , ("a discarded collection result is reported", testDiscardedResult)
  , ("records check fields on construction and access", testRecords)
  , ("sum constructors and patterns type their payloads", testVariants)
  , ("wired-in Option and Result carry their constructors", testPreludeData)
  , ("a variant may name its payload", testNamedVariants)
  , ("a record is constructed through a type alias", testAliasConstruction)
  ]

colorProgram :: [Text]
colorProgram = ["module M", "type Color = | Red | Green | Blue"]

testTupleIndex :: IO Property
testTupleIndex = do
  firstMember <- typeOf "(1, \"x\")[0]"
  secondMember <- typeOf "(1, \"x\")[1]"
  computed <- codes
    ["module M", "fn run() -> Int {", "  var index = 1", "  (1, \"x\")[index]", "}"]
  beyond <- codesOfExpression "(1, \"x\")[5]"
  negative <- codesOfExpression "(1, \"x\")[-1]"
  arrayIndex <- typeOf "[1, 2][1]"
  pure $ conjoin
    [ counterexample "the first member has the first type" (firstMember === "Int")
    , counterexample "the second member has the second type" (secondMember === "Str")
    , counterexample "a computed position is E3027" (computed === ["E3027"])
    , counterexample "a position beyond the tuple is E3027" (beyond === ["E3027"])
    , counterexample "a negative position is E3027" (negative === ["E3027"])
    , counterexample "an array is still indexed by any expression" (arrayIndex === "Int")
    ]

testKeyedTypes :: IO Property
testKeyedTypes = do
  mapType <- typeOf "mapOf([(\"a\", 1)])"
  setType <- typeOf "setOf([1, 2])"
  lookupType <- typeOf "mapOf([(\"a\", 1)]).get(\"a\")"
  keysType <- typeOf "mapOf([(\"a\", 1)]).keys()"
  entriesType <- typeOf "mapOf([(\"a\", 1)]).entries()"
  membersType <- typeOf "setOf([1]).toArray()"
  unknownMap <- codesOfExpression "mapOf([(\"a\", 1)]).shout()"
  unknownSet <- codesOfExpression "setOf([1]).shout()"
  badKey <- codesOfExpression "mapOf([(\"a\", 1)]).get(1)"
  literalSetType <- typeOf "#{3, 1, 2}"
  membershipType <- typeOf "2 in #{1, 2, 3}"
  absentType <- typeOf "4 in #{1, 2, 3}"
  wrongMember <- codesOfExpression "1 in #{\"one\", \"two\"}"
  wrongContainer <- codesOfExpression "2 in [1, 2, 3]"
  contextualEmpty <- codes
    [ "module M"
    , "fn run() -> Set[Int] { #{} }"
    ]
  let ambiguousSource = Text.unlines
        [ "module M"
        , "fn run() -> Int {"
        , "  let values = #{}"
        , "  0"
        , "}"
        ]
  ambiguousResult <- compile ambiguousSource
  let ambiguousEmpty = codesOf ambiguousResult
      emptyStart = Text.length (fst (Text.breakOn "#{}" ambiguousSource))
      emptySetContract = case compileDiagnostics ambiguousResult of
        [diagnostic] -> conjoin
          [ diagnosticMessage diagnostic === "an empty Set needs an element type"
          , diagnosticHelp diagnostic
              === Just "annotate it, for example: let values: Set[Int] = #{}"
          , unOffset (spanStart (diagnosticSpan diagnostic)) === emptyStart
          , unOffset (spanEnd (diagnosticSpan diagnostic)) === emptyStart + 3
          ]
        diagnostics ->
          counterexample ("expected one E3037, found " <> show diagnostics) False
  nestedArray <- codes
    [ "module M"
    , "fn run() -> Int {"
    , "  let values = [#{}]"
    , "  0"
    , "}"
    ]
  nestedConstructor <- codes
    [ "module M"
    , "fn run() -> Int {"
    , "  let values = Some(#{})"
    , "  0"
    , "}"
    ]
  contextualNested <- codes
    [ "module M"
    , "fn take(values: Set[Int]) -> Int { values.size() }"
    , "fn run() -> Int { take(#{}) }"
    ]
  iteratedLiteral <- codes
    [ "module M"
    , "fn run() -> Int {"
    , "  var total = 0"
    , "  for value in #{1, 2, 3} { total = total + value }"
    , "  total"
    , "}"
    ]
  pure $ conjoin
    [ counterexample "a map is typed by key and value" (mapType === "Map[Str, Int]")
    , counterexample "a set is typed by its member" (setType === "Set[Int]")
    , counterexample "a lookup answers with an option" (lookupType === "Option[Int]")
    , counterexample "keys answer as an array" (keysType === "Array[Str]")
    , counterexample "entries answer as an array of pairs" (entriesType === "Array[(Str, Int)]")
    , counterexample "members answer as an array" (membersType === "Array[Int]")
    , counterexample "an unknown map method is E3005" (unknownMap === ["E3005"])
    , counterexample "an unknown set method is E3005" (unknownSet === ["E3005"])
    , counterexample "a key of the wrong type is E3001" (badKey === ["E3001"])
    , counterexample "a Set literal is typed by its members" (literalSetType === "Set[Int]")
    , counterexample "membership answers Bool" (membershipType === "Bool")
    , counterexample "membership type does not depend on presence" (absentType === "Bool")
    , counterexample "membership checks its candidate" (wrongMember === ["E3001"])
    , counterexample "membership is Set-only" (wrongContainer === ["E3001"])
    , counterexample "context determines an empty Set" (contextualEmpty === [])
    , counterexample "an unconstrained empty Set is E3037" (ambiguousEmpty === ["E3037"])
    , counterexample "E3037 explains and spans the literal exactly" emptySetContract
    , counterexample "a nested array cannot leak an empty Set variable" (nestedArray === ["E3037"])
    , counterexample "a constructor cannot leak an empty Set variable" (nestedConstructor === ["E3037"])
    , counterexample "a surrounding call may determine a nested empty Set" (contextualNested === [])
    , counterexample "for still consumes its own in separator" (iteratedLiteral === [])
    ]

testRecords :: IO Property
testRecords = do
  built <- codes
    [ "module M"
    , "type User = { id: Int, name: Str }"
    , "fn run() -> User { User{id: 1, name: \"a\"} }"
    ]
  wrongField <- codes
    [ "module M"
    , "type User = { id: Int, name: Str }"
    , "fn run() -> User { User{id: \"a\", name: \"a\"} }"
    ]
  missingField <- codes
    [ "module M"
    , "type User = { id: Int, name: Str }"
    , "fn run() -> User { User{id: 1} }"
    ]
  unknownField <- codes
    [ "module M"
    , "type User = { id: Int, name: Str }"
    , "fn run() -> User { User{id: 1, name: \"a\", extra: 2} }"
    ]
  access <- codes
    [ "module M"
    , "type User = { id: Int, name: Str }"
    , "fn run(user: User) -> Str { user.name }"
    ]
  unknownAccess <- codes
    [ "module M"
    , "type User = { id: Int, name: Str }"
    , "fn run(user: User) -> Str { user.missing }"
    ]
  -- A chain whose first call fails reports it once. Each later call used to
  -- check the chain before it twice, so four calls reported it eight times.
  unknownChain <- codes
    [ "module M"
    , "type Box = { value: Int }"
    , "fn run() -> Int {"
    , "  let made = Box{value: 1}.first().second().third().fourth()"
    , "  0"
    , "}"
    ]
  fieldCall <- codes
    [ "module M"
    , "type Holder = { apply: fn(Int) -> Int }"
    , "fn run(held: Holder) -> Int { held.apply(3) }"
    ]
  wrongFieldCall <- codes
    [ "module M"
    , "type Holder = { apply: fn(Int) -> Int }"
    , "fn run(held: Holder) -> Str { held.apply(3) }"
    ]
  pure $ conjoin
    [ built === []
    , counterexample "an unknown member early in a chain is reported once" (unknownChain === ["E3005"])
    , counterexample "a function held in a field is called" (fieldCall === [])
    , counterexample "a field call is typed by the function the field holds" (wrongFieldCall === ["E3001"])
    , wrongField === ["E3001"]
    , missingField === ["E3008"]
    , unknownField === ["E3005"]
    , access === []
    , unknownAccess === ["E3005"]
    ]

testVariants :: IO Property
testVariants = do
  constructed <- codes
    [ "module M"
    , "type Outcome = | Ok(Int) | Err(Str)"
    , "fn run() -> Outcome { Ok(1) }"
    ]
  wrongPayload <- codes
    [ "module M"
    , "type Outcome = | Ok(Int) | Err(Str)"
    , "fn run() -> Outcome { Ok(\"a\") }"
    ]
  matched <- codes
    [ "module M"
    , "type Outcome = | Ok(Int) | Err(Str)"
    , "fn run(value: Outcome) -> Int {"
    , "  match value {"
    , "    case Ok(inner) => inner"
    , "    case Err(_) => 0"
    , "  }"
    , "}"
    ]
  wrongArm <- codes
    [ "module M"
    , "type Outcome = | Ok(Int) | Err(Str)"
    , "fn run(value: Outcome) -> Int {"
    , "  match value {"
    , "    case Ok(inner) => inner"
    , "    case Err(reason) => reason"
    , "  }"
    , "}"
    ]
  qualified <- codes
    [ "module M"
    , "type Outcome = | Ok(Int) | Err(Str)"
    , "fn run(value: Outcome) -> Int {"
    , "  match value {"
    , "    case Outcome.Ok(inner) => inner"
    , "    case Outcome.Err(_) => 0"
    , "  }"
    , "}"
    ]
  missingQualified <- codes
    [ "module M"
    , "type First = | Shared(Int) | Empty"
    , "type Second = | Other(Int)"
    , "fn run(value: First) -> Int {"
    , "  if let Second.Shared(inner) = value { inner } else { 0 }"
    , "}"
    ]
  missingNamedQualified <- codes
    [ "module M"
    , "type First = | Shared{ value: Int } | Empty"
    , "type Second = | Other{ value: Int }"
    , "fn run(subject: First) -> Int {"
    , "  if let Second.Shared{value} = subject { value } else { 0 }"
    , "}"
    ]
  pure $ conjoin
    [ constructed === []
    , wrongPayload === ["E3001"]
    , matched === []
    , counterexample "arms unify to one type" (wrongArm === ["E3001"])
    , counterexample "a valid type-qualified pattern keeps its owner" (qualified === [])
    , counterexample "a missing type-qualified positional variant is E3034"
        (missingQualified === ["E3034"])
    , counterexample "a missing type-qualified named variant is one E3034"
        (missingNamedQualified === ["E3034"])
    ]

testNamedVariants :: IO Property
testNamedVariants = do
  let shape =
        [ "module M"
        , "type Shape = Circle{ radius: Int } | Rect{ width: Int, height: Int } | Point"
        ]
  built <- codes (shape <> ["fn run() -> Shape { Circle{radius: 2} }"])
  matched <- codes (shape <>
    [ "fn run(s: Shape) -> Int {"
    , "  match s {"
    , "    case Circle{radius} => radius"
    , "    case Rect{width, height} => width * height"
    , "    case Point => 0"
    , "  }"
    , "}"
    ])
  missingField <- codes (shape <> ["fn run() -> Shape { Rect{width: 3} }"])
  unknownField <- codes (shape <> ["fn run() -> Shape { Circle{diameter: 2} }"])
  wrongFieldType <- codes (shape <> ["fn run() -> Shape { Circle{radius: \"big\"} }"])
  positional <- codes (shape <> ["fn run() -> Shape { Point{x: 1} }"])
  incomplete <- codes (shape <>
    [ "fn run(s: Shape) -> Int {"
    , "  match s { case Circle{radius} => radius case Point => 0 }"
    , "}"
    ])
  testedField <- codes (shape <>
    [ "fn run(s: Shape) -> Int {"
    , "  match s {"
    , "    case Circle{radius: 0} => 0"
    , "    case Rect{width, height} => width * height"
    , "    case Point => 0"
    , "  }"
    , "}"
    ])
  repeated <- codes (shape <>
    [ "fn run(s: Shape) -> Int {"
    , "  match s {"
    , "    case Circle{radius} => radius"
    , "    case Circle{radius} => radius"
    , "    case Rect{width, height} => width * height"
    , "    case Point => 0"
    , "  }"
    , "}"
    ])
  plainRecord <- codes
    [ "module M"
    , "type Boxed = { value: Int }"
    , "fn run(b: Boxed) -> Int { match b { case Boxed{value} => value } }"
    ]
  generic <- codes
    [ "module M"
    , "type Chain[T] = Node{ item: T } | End"
    , "fn run() -> Int {"
    , "  let chain = Node{item: 7}"
    , "  match chain { case Node{item} => item case End => 0 }"
    , "}"
    ]
  calledBare <- codes (shape <> ["fn run() -> Shape { Circle(5) }"])
  calledQualified <- codes (shape <> ["fn run() -> Shape { Shape.Circle(5) }"])
  let positionalShape = ["module M", "type Figure = Round(Int) | Spot"]
  qualifiedCall <- codes (positionalShape <> ["fn run() -> Figure { Figure.Round(5) }"])
  qualifiedCallMismatch <- codes (positionalShape <> ["fn run() -> Int { Figure.Round(5) }"])
  qualifiedUnitMismatch <- codes (positionalShape <> ["fn run() -> Str { Figure.Spot }"])
  qualifiedValueMismatch <- codes (positionalShape <> ["fn run() -> Int {", "  let make = Figure.Round", "  make(1)", "}"])
  unapplied <- codes (shape <>
    [ "fn run() -> Int {"
    , "  var make = Circle"
    , "  0"
    , "}"
    ])
  matchedByPosition <- codes (shape <>
    [ "fn run(s: Shape) -> Int {"
    , "  match s { case Circle(r) => r case Rect(w, h) => w * h case Point => 0 }"
    , "}"
    ])
  positionalVariant <- codes
    [ "module M"
    , "type Wrapped = Wrap(Int) | Empty"
    , "fn run() -> Wrapped { Wrap(5) }"
    ]
  pure $ conjoin
    [ counterexample "a named variant is constructed by its field names" (built === [])
    , counterexample "a named variant is matched by its field names" (matched === [])
    , counterexample "a missing field is reported" (missingField === ["E3008"])
    , counterexample "a field the variant does not declare is reported"
        (unknownField === ["E3008", "E3005"])
    , counterexample "a field is checked against its declared type"
        (wrongFieldType === ["E3001"])
    , counterexample "a variant with no names is not a record" (positional === ["E3007"])
    , counterexample "naming one variant leaves the others to cover"
        (incomplete === ["E5001"])
    , counterexample "a named field that tests does not cover its variant"
        (testedField === ["E5001"])
    , counterexample "a variant named twice is unreachable the second time"
        (repeated === ["W5001"])
    , counterexample "a record type's own pattern covers it" (plainRecord === [])
    , counterexample "a generic variant is instantiated where it is written"
        (generic === [])
    , counterexample "a named variant is not called" (calledBare === ["E3034"])
    , counterexample "a named variant is not called through its type"
        (calledQualified === ["E3034"])
    , counterexample "a positional variant may be qualified by its type" (qualifiedCall === [])
    , counterexample "a variant qualified by its type is that type, so a call is checked"
        (qualifiedCallMismatch === ["E3001"])
    , counterexample "and so is a unit variant" (qualifiedUnitMismatch === ["E3001"])
    , counterexample "and so is the constructor as a value" (qualifiedValueMismatch === ["E3001"])
    , counterexample "a named variant is not a value" (unapplied === ["E3034"])
    , counterexample "a named variant is not matched by position"
        (matchedByPosition === ["E3034", "E3034"])
    , counterexample "a variant that names nothing is still a constructor"
        (positionalVariant === [])
    ]

testPreludeData :: IO Property
testPreludeData = do
  option <- typeOf "Some(1)"
  none <- codesOfExpression "None"
  result <- typeOf "Ok(1)"
  wrongPayload <- codes
    [ "module M"
    , "fn run() -> Option[Int] { Some(\"text\") }"
    ]
  generic <- codes
    [ "module M"
    , "type Wrapper[T] = | Wrap(T) | Empty"
    , "fn run() -> Int {"
    , "  match Wrap(1) {"
    , "    case Wrap(value) => value"
    , "    case Empty => 0"
    , "  }"
    , "}"
    ]
  shadowed <- codes
    [ "module M"
    , "type Mine = | Ok(Str) | Err(Str)"
    , "fn run() -> Mine { Ok(\"text\") }"
    ]
  unimported <- compile $ Text.unlines
    [ "module M"
    , "fn run(parsed: Result[Int, Str]) -> Int { Result.unwrapOr(parsed, 0) }"
    ]
  throughType <- compile $ Text.unlines
    [ "module M"
    , "fn run(value: Int) -> Int { Int.toInt32(value) }"
    ]
  localResult <- compile $ Text.unlines
    [ "module M"
    , "type Result[T, E] = | Ok(T) | Err(E)"
    , "fn run() -> Result[Int, Str] { Result.Missing(1) }"
    ]
  let helpsOf compiled = map diagnosticHelp (compileDiagnostics compiled)
  pure $ conjoin
    [ counterexample "Some builds an Option" (option === "Option[Int]")
    , counterexample "None needs no declaration" (none === [])
    , counterexample "Ok builds a Result" (Text.isPrefixOf "Result[Int" result === True)
    , counterexample "a constructor checks its payload" (wrongPayload === ["E3001"])
    , counterexample "a generic sum instantiates per use" (generic === [])
    , counterexample "a module may declare its own Ok" (shadowed === [])
    , counterexample "a member through Result is E3034"
        (codesOf unimported === ["E3034"])
    , counterexample "a type named like a module advises importing the module"
        ( helpsOf unimported
            === [Just "Std.Result is a module; to call its functions, import it under this name: import Std.Result as Result"]
        )
    , counterexample "a local Result sum keeps its variant help"
        (conjoin [codesOf localResult === ["E3034"],
          helpsOf localResult === [Just "check the variant name against the type declaration"]])
    , counterexample "a type with no module keeps the variant help"
        ( helpsOf throughType
            === [ Just
                    ( "a type is written before a dot only to name a variant it declares; "
                        <> "a method is called on the value rather than through its type"
                    )
                ]
        )
    ]

testDiscardedResult :: IO Property
testDiscardedResult = do
  discarded <- codes
    ["module M", "fn run() -> Int {", "  var out = [1]", "  out.push(2)", "  5", "}"]
  assigned <- codes
    ["module M", "fn run() -> Int {", "  var out = [1]", "  out = out.push(2)", "  5", "}"]
  asked <- codes
    ["module M", "fn run() -> Int {", "  let out = [1]", "  out.contains(2)", "  5", "}"]
  reversedResult <- codes
    ["module M", "fn run() -> Int {", "  let out = [1]", "  out.reverse()", "  5", "}"]
  userMethod <- codes
    [ "module M"
    , "type Bag = { size: Int }"
    , "trait Fill { fn push(self: &Self, value: Int) -> Int }"
    , "impl Fill for Bag { fn push(self: &Self, value: Int) -> Int { value } }"
    , "fn run(bag: Bag) -> Int {"
    , "  bag.push(2)"
    , "  5"
    , "}"
    ]
  splitLine <- codes
    ["module M", "fn g(a: Int) -> Int { a }", "fn run(a: Int) -> Int {", "  g(a)", "  -a + 1", "}"]
  arithmetic <- codes ["module M", "fn run(a: Int) -> Int {", "  a * 2", "  a", "}"]
  joined <- codes ["module M", "fn g(a: Int) -> Int { a }", "fn run(a: Int) -> Int {", "  g(a) - a", "}"]
  pure $ conjoin
    [ counterexample "a value split from a line starting with - is W3004" (splitLine === ["W3004"])
    , counterexample "discarded arithmetic is W3004" (arithmetic === ["W3004"])
    , counterexample "the joined expression is not warned about" (joined === [])
    , counterexample "a discarded push is W3002" (discarded === ["W3002"])
    , counterexample "assigning the result back is correct" (assigned === [])
    , counterexample "discarding an answer is not warned about" (asked === [])
    , counterexample "a discarded reverse is W3002" (reversedResult === ["W3002"])
    , counterexample "a user method of the same name is not warned about" (userMethod === [])
    ]

-- Aliases expand transparently, so an alias of a record constructs that record.
testAliasConstruction :: IO Property
testAliasConstruction = do
  let prelude =
        [ "module M"
        , "type A = { a: Int }"
        , "type B = A"
        , "type Wrap[T] = { value: T }"
        , "type W = Wrap[Int]"
        , "type V[T] = Wrap[T]"
        , "type N = Int"
        ]
  plain <- codes (prelude <> ["fn run() -> A { B{a: 1} }"])
  applied <- codes (prelude <> ["fn run() -> Wrap[Int] { W{value: 2} }"])
  generic <- codes (prelude <> ["fn run() -> Wrap[Bool] { V{value: true} }"])
  wrongArgument <- codes (prelude <> ["fn run() -> Wrap[Int] { W{value: \"x\"} }"])
  missing <- codes (prelude <> ["fn run() -> Wrap[Int] { W{} }"])
  notRecord <- codes (prelude <> ["fn run() -> Int { N{a: 1} }"])
  pure $ conjoin
    [ counterexample "an alias of a record constructs the record" (plain === [])
    , counterexample "an alias of an applied generic fixes its arguments" (applied === [])
    , counterexample "a generic alias is instantiated where it is written" (generic === [])
    , counterexample "fields are checked against the alias's arguments" (wrongArgument === ["E3001"])
    , counterexample "every field is still required" (missing === ["E3008"])
    , counterexample "an alias of a non-record is not a record" (notRecord === ["E3007"])
    ]
