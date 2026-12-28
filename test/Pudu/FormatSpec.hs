{-| @Test.Format — the laws a formatter has to obey to be safe to run -}
module Pudu.FormatSpec (formatProperties) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Format (FormatResult (..), formatSource)
import Pudu.Frontend.Lexer (LexResult (..), lexSource)
import Pudu.Frontend.Token (Token (..), TokenKind (..), Trivia (..), TriviaKind (..))
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, ioProperty, property, (===))

formatProperties :: [(String, IO Property)]
formatProperties =
  [ ("formatting preserves every token", testTokensPreserved)
  , ("formatting is idempotent", testIdempotent)
  , ("formatting preserves every comment", testCommentsPreserved)
  , ("indentation follows brace depth", testIndentation)
  , ("a standalone else line stays aligned with its if or let", testStandaloneElseIndent)
  , ("a wrapped parameter list belongs to its declaration", testWrappedParameters)
  , ("a list written one item to a line keeps its items level", testLeadingCommas)
  , ("a statement opening with a prefix operator starts its own line", testPrefixStatements)
  , ("a wrapping operator that opens a line stays spaced", testLeadingWrap)
  , ("spacing is normalised inside a line", testSpacing)
  , ("if let chains retain their flat spelling", testIfLetSpacing)
  , ("a record construction stays tight and a body does not", testBraces)
  , ("a Set literal keeps its sigil and braces tight", testSetLiteral)
  , ("a macro call keeps its name, bang, and arguments tight", testMacroCalls)
  , ("imports sort with the standard library first", testImportOrder)
  , ("input that does not lex is returned untouched", testUnlexable)
  , ("blank-line runs collapse to one", testBlankLines)
  , ("a loop label is one thing and starts its own line", testLabels)
  , ("a record written as a change to another lines its fields up", testUpdateIndent)
  , ("a function literal holds its bars against its parameters", testLiteralBars)
  , ("a range holds its ends and a pattern holds its fields", testRangeAndPatternSpacing)
  , ("template bounds and conditional types keep spaces around extends and ternary colons", testTemplateSpacing)
  ]

{-| The property that makes the formatter safe to run on anything.

    The token sequence out is the token sequence in — same kinds, same lexemes,
    same order. A formatter that can only change whitespace cannot change what
    a program means, and this is the check that it only changed whitespace. -}
testTokensPreserved :: IO Property
testTokensPreserved = pure $ conjoin (map (ioProperty . check) samples)
 where
  check text = do
    before <- tokensOf text
    formatted <- formatOf text
    after <- tokensOf formatted
    pure
      ( counterexample (Text.unpack ("formatted:\n" <> formatted))
          (after === before)
      )

testIdempotent :: IO Property
testIdempotent = pure $ conjoin (map (ioProperty . check) samples)
 where
  check text = do
    once <- formatOf text
    twice <- formatOf once
    pure (counterexample (Text.unpack once) (twice === once))

{-| `&-` and `&*` continue an operand above them and open a reference anywhere
    else, whether or not a comment stands between. -}
testLeadingWrap :: IO Property
testLeadingWrap = do
  continued <- formatOf "fn f() -> Int {\n  let x = a\n    // note\n    &-1\n  x\n}\n"
  opened <- formatOf "fn f() -> Int {\n  g(\n    &- x\n  )\n}\n"
  statement <- formatOf "fn f() -> () {\n  g()\n  * count = 0\n}\n"
  pure $ conjoin
    [ counterexample (Text.unpack continued) (property ("&- 1" `Text.isInfixOf` continued))
    , counterexample (Text.unpack opened) (property ("&-x" `Text.isInfixOf` opened))
    , counterexample (Text.unpack statement) (property ("*count = 0" `Text.isInfixOf` statement))
    ]

{-| A comment is the one thing in a file the compiler never reads, so nothing
    else would notice if the formatter dropped one. -}
testCommentsPreserved :: IO Property
testCommentsPreserved = pure $ conjoin (map (ioProperty . check) samples)
 where
  check text = do
    before <- commentsOf text
    formatted <- formatOf text
    after <- commentsOf formatted
    pure (counterexample (Text.unpack formatted) (after === before))

{-| A parameter list on its own line opens with `(`, which can also begin a
    statement, so it was read as one and put at the margin — where a reader
    looking for the next declaration finds it instead. A leading `(` that really
    does begin a statement must stay where it is. -}
testWrappedParameters :: IO Property
testWrappedParameters = do
  formatted <- formatOf wrapped
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expectedWrapped)
    )
 where
  wrapped =
    Text.unlines
      [ "module M"
      , "fn aLongName"
      , "(first: Int, second: Int) -> Int {"
      , "let pair = 1"
      , "(pair, second)[0]"
      , "}"
      ]
  expectedWrapped =
    [ "module M"
    , "fn aLongName"
    , "  (first: Int, second: Int) -> Int {"
    , "  let pair = 1"
    , "  (pair, second)[0]"
    , "}"
    ]

{-| A list written one item to a line puts the comma in front of every item
    after the first. Those items sit inside the bracket, one level in and level
    with each other. Read as a continuation of the line above, each carried an
    extra level of its own, which said the first item was their parent. -}
testLeadingCommas :: IO Property
testLeadingCommas = do
  formatted <- formatOf listed
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expectedListed)
    )
 where
  listed =
    Text.unlines
      [ "module M"
      , "fn held() -> Array[Int] {"
      , "[ 1"
      , ", 2"
      , ", 3"
      , "]"
      , "}"
      ]
  expectedListed =
    [ "module M"
    , "fn held() -> Array[Int] {"
    , "  [1"
    , "    , 2"
    , "    , 3"
    , "  ]"
    , "}"
    ]

{-| A line that opens with `*`, `-`, or `&` is a statement of its own: the
    parser reads `*count = 0` on its own line as an assignment through a
    reference, never as the line above multiplied. Indented as a continuation it
    looked like part of the statement before it. A binary operator that cannot
    open an expression still carries the line above on. -}
testPrefixStatements :: IO Property
testPrefixStatements = do
  formatted <- formatOf written
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expected)
    )
 where
  written =
    Text.unlines
      [ "module M"
      , "fn bump(count: &mut Int, step: Int) -> () {"
      , "*count = *count + step"
      , "if *count > 9 { return }"
      , "*count = *count"
      , "+ step"
      , "}"
      ]
  expected =
    [ "module M"
    , "fn bump(count: &mut Int, step: Int) -> () {"
    , "  *count = *count + step"
    , "  if *count > 9 { return }"
    , "  *count = *count"
    , "    + step"
    , "}"
    ]

testIndentation :: IO Property
testIndentation = do
  formatted <- formatOf nested
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expectedNested)
    )
 where
  nested =
    Text.unlines
      [ "module M"
      , "fn run(flag: Bool) -> Int {"
      , "if flag {"
      , "let inner = 1"
      , "inner"
      , "} else {"
      , "0"
      , "}"
      , "}"
      ]
  expectedNested =
    [ "module M"
    , "fn run(flag: Bool) -> Int {"
    , "  if flag {"
    , "    let inner = 1"
    , "    inner"
    , "  } else {"
    , "    0"
    , "  }"
    , "}"
    ]

testStandaloneElseIndent :: IO Property
testStandaloneElseIndent = do
  once <- formatOf written
  twice <- formatOf once
  pure $ conjoin
    [ counterexample (Text.unpack once) (Text.lines once === expected)
    , counterexample "formatting standalone else is idempotent" (twice === once)
    ]
 where
  written =
    Text.unlines
      [ "module M"
      , "fn pick(a: Bool, b: Bool, x: Option[Int]) -> Int {"
      , "let Some(v) = x"
      , "else {"
      , "return 0"
      , "}"
      , "if a {"
      , "v"
      , "}"
      , "else if b {"
      , "1"
      , "}"
      , "else {"
      , "2"
      , "}"
      , "}"
      ]
  expected =
    [ "module M"
    , "fn pick(a: Bool, b: Bool, x: Option[Int]) -> Int {"
    , "  let Some(v) = x"
    , "  else {"
    , "    return 0"
    , "  }"
    , "  if a {"
    , "    v"
    , "  }"
    , "  else if b {"
    , "    1"
    , "  }"
    , "  else {"
    , "    2"
    , "  }"
    , "}"
    ]

testSpacing :: IO Property
testSpacing = do
  formatted <- formatOf messy
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expected)
    )
 where
  messy =
    Text.unlines
      [ "module M"
      , "fn add( a : Int ,b : Int )->Int{a+b}"
      , "fn call() -> Int { add( 1,2 ) }"
      , "fn reach(xs: Array[Int]) -> Int { xs [ 0 ] }"
      ]
  expected =
    [ "module M"
    , "fn add(a: Int, b: Int) -> Int { a + b }"
    , "fn call() -> Int { add(1, 2) }"
    , "fn reach(xs: Array[Int]) -> Int { xs[0] }"
    ]

{-| The bars of a function literal attach to its parameters, and a bar that
    joins two values does not. They are spelled the same, so the difference is
    the only thing worth testing here. -}
testLiteralBars :: IO Property
testLiteralBars = do
  formatted <- formatOf messy
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expected)
    )
 where
  messy =
    Text.unlines
      [ "module M"
      , "fn twice(xs: Array[Int]) -> Array[Int] { xs.map( | x | x*2 ) }"
      , "fn typed() -> Int { ( | x : Int | -> Int { x } )( 1 ) }"
      , "fn none() -> Int { (||7)() }"
      , "fn joined(a: Int, b: Int) -> Int { a|b }"
      , "type Choice = | Left | Right"
      ]
  expected =
    [ "module M"
    , "fn twice(xs: Array[Int]) -> Array[Int] { xs.map(|x| x * 2) }"
    , "fn typed() -> Int { (|x: Int| -> Int { x })(1) }"
    , "fn none() -> Int { (|| 7)() }"
    , "fn joined(a: Int, b: Int) -> Int { a | b }"
    , "type Choice = | Left | Right"
    ]

{-| A range reads as one value, so it holds its ends; a binding that takes a
    record apart holds its fields the way the record construction does, while
    still standing clear of the keyword that opened it. -}
testRangeAndPatternSpacing :: IO Property
testRangeAndPatternSpacing = do
  formatted <- formatOf messy
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expected)
    )
 where
  messy =
    Text.unlines
      [ "module M"
      , "type Point = { x: Int, y: Int }"
      , "fn spans(xs: Array[Int]) -> Int { xs[ 1 .. 3 ].length() + xs[ 2 .. ].length() }"
      , "fn counted() -> Int { ( 1 ..= 4 ).length() }"
      , "fn apart(p: Point) -> Int {"
      , "  let { x , y } = p"
      , "  let [ first , .. rest ] = [1, 2, 3]"
      , "  x + y + first + rest.length()"
      , "}"
      ]
  expected =
    [ "module M"
    , "type Point = { x: Int, y: Int }"
    , "fn spans(xs: Array[Int]) -> Int { xs[1..3].length() + xs[2..].length() }"
    , "fn counted() -> Int { (1..=4).length() }"
    , "fn apart(p: Point) -> Int {"
    , "  let {x, y} = p"
    , "  let [first, ..rest] = [1, 2, 3]"
    , "  x + y + first + rest.length()"
    , "}"
    ]

testIfLetSpacing :: IO Property
testIfLetSpacing = do
  formatted <- formatOf
    "module M\nfn pick(value: Option[Int])->Int{if let Some(found)=value{found}else if let Some(other)=Some(2){other}else{0}}\n"
  pure
    ( counterexample (Text.unpack formatted)
        ( Text.lines formatted
          === [ "module M"
              , "fn pick(value: Option[Int]) -> Int { if let Some(found) = value { found } else if let Some(other) = Some(2) { other } else { 0 } }"
              ]
        )
    )

{-| `User{id: 1}` and `if ready {` look identical at the opening brace, so the
    formatter decides from the shape that follows: a field list means a record
    construction, and the closing brace is spaced to match whichever it
    closes. -}
testBraces :: IO Property
testBraces = do
  formatted <- formatOf source
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expected)
    )
 where
  source =
    Text.unlines
      [ "module M"
      , "type User = {id: Int}"
      , "fn make() -> User { User{id: 1} }"
      , "fn pick(ready: Bool) -> Int { if ready {1} else {0} }"
      , "fn empty() -> Int { 0 }"
      ]
  expected =
    [ "module M"
    , "type User = { id: Int }"
    , "fn make() -> User { User{id: 1} }"
    , "fn pick(ready: Bool) -> Int { if ready { 1 } else { 0 } }"
    , "fn empty() -> Int { 0 }"
    ]

testSetLiteral :: IO Property
testSetLiteral = do
  formatted <- formatOf
    (Text.unlines
      [ "module M"
      , "fn values() -> Set[Int] { # { 3,1, 2,} }"
      , "fn empty() -> Set[Int] { # { } }"
      , "fn contains() -> Bool {2 in# {1,2}}"
      ])
  pure
    ( counterexample (Text.unpack formatted)
        ( Text.lines formatted
          === [ "module M"
              , "fn values() -> Set[Int] { #{3, 1, 2, } }"
              , "fn empty() -> Set[Int] { #{} }"
              , "fn contains() -> Bool { 2 in #{1, 2} }"
              ]
        )
    )

testMacroCalls :: IO Property
testMacroCalls = do
  formatted <- formatOf
    (Text.unlines
      [ "module M"
      , "macro twice(value: expr) = value + value"
      , "fn run() -> Int {"
      , "  swap ! (first,second)"
      , "  let total = timed!( { first + second })"
      , "  twice!(total) + twice !(1)"
      , "}"
      ])
  pure
    ( counterexample (Text.unpack formatted)
        ( Text.lines formatted
          === [ "module M"
              , "macro twice(value: expr) = value + value"
              , "fn run() -> Int {"
              , "  swap!(first, second)"
              , "  let total = timed!({ first + second })"
              , "  twice!(total) + twice!(1)"
              , "}"
              ]
        )
    )

testImportOrder :: IO Property
testImportOrder = do
  formatted <- formatOf source
  pure
    ( counterexample (Text.unpack formatted)
        (take 4 (drop 1 (Text.lines formatted)) === expected)
    )
 where
  source =
    Text.unlines
      [ "module M"
      , "import Own.Thing as T"
      , "import Std.Text as X"
      , "import Std.Char as C"
      , "import Another.One as A"
      , "fn run() -> Int { 1 }"
      ]
  expected =
    [ "import Std.Char as C"
    , "import Std.Text as X"
    , "import Another.One as A"
    , "import Own.Thing as T"
    ]

{-| A formatter that rewrites text it could not read is a formatter that loses
    work, so a file it cannot lex comes back exactly as it went in. -}
testUnlexable :: IO Property
testUnlexable = do
  source <- newSource (SourceName "test") broken
  let result = formatSource source
  pure $ conjoin
    [ counterexample "the text is untouched" (formatText' result === broken)
    , counterexample "and nothing is reported as changed"
        (property (not (formatChanged result)))
    ]
 where
  broken = Text.unlines ["module M", "fn run() -> Str { \"unterminated }"]

testBlankLines :: IO Property
testBlankLines = do
  formatted <- formatOf source
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expected)
    )
 where
  source =
    Text.unlines
      ["module M", "", "", "", "fn one() -> Int { 1 }", "", "", "fn two() -> Int { 2 }"]
  expected =
    ["module M", "", "fn one() -> Int { 1 }", "", "fn two() -> Int { 2 }"]

{-| A label is `@outer`, never `@ outer`, and a line opening with one starts a
    statement rather than continuing the line above. Both were wrong when the
    formatter first met labelled loops in real code. -}
testLabels :: IO Property
testLabels = do
  formatted <- formatOf source
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expected)
    )
 where
  source =
    Text.unlines
      [ "module M"
      , "fn run(grid: Array[Array[Int]]) -> Int {"
      , "var seen = 0"
      , "@rows for row in grid {"
      , "for cell in row {"
      , "if cell < 0 { break @rows }"
      , "if cell == 0 { continue @rows }"
      , "seen = seen + 1"
      , "}"
      , "}"
      , "seen"
      , "}"
      ]
  expected =
    [ "module M"
    , "fn run(grid: Array[Array[Int]]) -> Int {"
    , "  var seen = 0"
    , "  @rows for row in grid {"
    , "    for cell in row {"
    , "      if cell < 0 { break @rows }"
    , "      if cell == 0 { continue @rows }"
    , "      seen = seen + 1"
    , "    }"
    , "  }"
    , "  seen"
    , "}"
    ]

samples :: [Text]
samples =
  [ Text.unlines
      [ "module Sample"
      , "import Std.Text as T"
      , "/// A documented function."
      , "export fn run(a: Int, b: Int) -> Int {"
      , "  let total = a + b"
      , "  // an ordinary comment"
      , "  if total > 10 { total } else { 0 }"
      , "}"
      ]
  , Text.unlines
      [ "module Tight"
      , "type Point = { x: Int, y: Int }"
      , "fn make() -> Point { Point{x: 1, y: 2} }"
      , "fn sum(p: &Point) -> Int { p.x + p.y }"
      ]
  , Text.unlines
      [ "module Sets"
      , "fn values() -> Set[Int] { #{3, 1, 2, 1} }"
      , "fn hasTwo() -> Bool { 2 in #{1, 2, 3} }"
      ]
  , Text.unlines
      [ "module Loops"
      , "fn run(grid: Array[Array[Int]]) -> Int {"
      , "  var seen = 0"
      , "  @rows for row in grid {"
      , "    for cell in row {"
      , "      if cell < 0 { break @rows }"
      , "      seen = seen + 1"
      , "    }"
      , "  }"
      , "  seen"
      , "}"
      ]
  , Text.unlines
      [ "module Matching"
      , "fn describe(value: Option[Int]) -> Int {"
      , "  match value {"
      , "    case Some(n) if n > 0 => n"
      , "    case Some(_) => 0"
      , "    case None => 0 - 1"
      , "  }"
      , "}"
      ]
  , Text.unlines
      [ "module PatternCondition"
      , "fn valueOf(value: Option[Int]) -> Int {"
      , "  if let Some(found) = value { found } else if let Some(other) = Some(2) { other } else { 0 }"
      , "}"
      ]
  , Text.unlines
      [ "module Parenthesised"
      , "type Thing = { v: Int }"
      , "fn run() -> Int {"
      , "  var n = 0"
      , "  for x in (Thing{v: 1}) { n = n + 1 }"
      , "  n"
      , "}"
      ]
  , Text.unlines
      [ "module Numbers"
      , "fn amounts() -> Decimal { 1.50d + 0.25d }"
      , "fn widths() -> UInt8 { 255u8 }"
      , "fn text() -> Str { \"a{1 + 2}b\" }"
      ]
  , Text.unlines
      [ "module Derives"
      , "@json(\"order\") type Order = { @skip cache: Option[Str], id: Int } derives Eq, Hash"
      , "derive Encode for T: Record {"
      , "  fn encode(self: &T) -> Str { \"\" }"
      , "}"
      , "derive impl Eq for Line"
      , "fn count(items: Array[Int]) -> Int {"
      , "  var total = 0"
      , "  comptime for item: Int in items {"
      , "    total = total + item"
      , "  }"
      , "  total"
      , "}"
      ]
  ]

formatOf :: Text -> IO Text
formatOf text = do
  source <- newSource (SourceName "test") text
  pure (formatText' (formatSource source))

{-| Every token's kind and lexeme, with spans erased.

    A span is an offset into the file, and formatting moves offsets by design —
    that is the whole point of it. What must not move is which tokens there are
    and what they say, so the comparison is over the kind's shape and the
    lexeme, not over the positions the lexer recorded inside them. -}
tokensOf :: Text -> IO [(Text, Text)]
tokensOf text = do
  source <- newSource (SourceName "test") text
  pure [(kindLabel (tokenKind token), tokenLexeme token) | token <- lexTokens (lexSource source)]

kindLabel :: TokenKind -> Text
kindLabel kind = case kind of
  Identifier _ -> "identifier"
  IntegerLiteral _ -> "integer"
  FloatLiteral _ -> "float"
  DecimalLiteral _ -> "decimal"
  StringLiteral _ -> "string"
  TemplateLiteral _ -> "template"
  CharLiteral _ -> "char"
  Keyword keyword -> Text.pack ("keyword " <> show keyword)
  Symbol symbol -> Text.pack ("symbol " <> show symbol)
  EndOfFile -> "end"
  Invalid _ -> "invalid"

commentsOf :: Text -> IO [Text]
commentsOf text = do
  source <- newSource (SourceName "test") text
  pure
    [ Text.strip (triviaText trivia)
    | token <- lexTokens (lexSource source)
    , trivia <- tokenLeadingTrivia token
    , triviaKind trivia /= Whitespace
    ]

{-| A record written as a change to another opens with `..`, and that is the
    first of its fields rather than the line above carried on.

    Read as a continuation it sat one level deeper than the fields beside it,
    which says the two are not siblings when they are. The output stayed
    idempotent and kept every token, so neither of the properties above could
    see it — only looking at the shape does. -}
testUpdateIndent :: IO Property
testUpdateIndent = do
  formatted <- formatOf source
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expected)
    )
 where
  source =
    Text.unlines
      [ "module M"
      , "type Thing = { a: Int, b: Int, c: Int }"
      , "fn widen(base: Thing) -> Thing {"
      , "Thing {"
      , "..base,"
      , "b: 20,"
      , "c: 30"
      , "}"
      , "}"
      ]
  expected =
    [ "module M"
    , "type Thing = { a: Int, b: Int, c: Int }"
    , "fn widen(base: Thing) -> Thing {"
    , "  Thing {"
    , "    ..base,"
    , "    b: 20,"
    , "    c: 30"
    , "  }"
    , "}"
    ]

testTemplateSpacing :: IO Property
testTemplateSpacing = do
  formatted <- formatOf source
  pure
    ( counterexample (Text.unpack formatted)
        (Text.lines formatted === expected)
    )
 where
  source =
    Text.unlines
      [ "module M"
      , "template Element[T] { T extends Array[infer E] ? E: Never }"
      , "template OwnerOf[T extends{owner: infer O extends{id: Int}}] { O }"
      , "template Pair[T extends(Int, Str)] { T }"
      , "fn pair(a: Result[Int, Str], b: Result[Int, Str]) -> Result[Box, Str] { Ok(Box{first: a?, second: b?}) }"
      , "fn run(x: Result[Int, Str]) -> Result[Int, Str] { Ok(text() ? + x ?) }"
      ]
  expected =
    [ "module M"
    , "template Element[T] { T extends Array[infer E] ? E : Never }"
    , "template OwnerOf[T extends { owner: infer O extends { id: Int } }] { O }"
    , "template Pair[T extends (Int, Str)] { T }"
    , "fn pair(a: Result[Int, Str], b: Result[Int, Str]) -> Result[Box, Str] { Ok(Box{first: a?, second: b?}) }"
    , "fn run(x: Result[Int, Str]) -> Result[Int, Str] { Ok(text()? + x?) }"
    ]
