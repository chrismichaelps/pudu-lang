{-| @Program.Parser.Expression.Control — parses the branching and looping forms -}
module Pudu.Frontend.Parser.Expression.Control
  ( ExpressionParsers (..)
  , parseComptimeFor
  , parseFor
  , parseIf
  , parseLabelled
  , parseLoop
  , parseMatch
  , parseWhile
  , patternCanFail
  , patternTestsValue
  ) where

import Data.Text (Text)
import Pudu.Frontend.Parser.Declaration.Generic (parseWhereClause)
import Pudu.Frontend.Parser.Expression.Recovery (labelWithoutLoop, mergedOrLeft)
import Pudu.Frontend.Parser.Name (expectValueIdentifier)
import Pudu.Frontend.Parser.Pattern (parsePattern)
import Pudu.Frontend.Parser.State
  ( BlockParser
  , Parser
  , advanceToken
  , budgetExhausted
  , expectKeyword
  , expectSymbol
  , isSymbol
  , matchKeyword
  , peekKind
  , currentSpan
  , emitParseError
  , expectIdentifier
  , peekToken
  , withMatchGuard
  )
import Pudu.Frontend.Parser.Type (parseTypeSyntax)
import Pudu.Frontend.Syntax.Dropped (droppedResult)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block
  , ComptimeFor (..)
  , Expression (..)
  , FieldPattern (..)
  , MatchArm (..)
  , Pattern (..)
  )
import Pudu.Frontend.Token
  ( Keyword (KwCase, KwElse, KwFor, KwIf, KwIn, KwLet, KwLoop, KwWhile)
  , Token (..)
  , TokenKind (..)
  )

{-| @Control.ExpressionParsers — the two ways this module reads an expression.

    Control forms contain expressions and expressions contain control forms, so
    one of the two directions has to be a capability rather than an import. The
    expression parser hands its own entry points in, exactly as it already hands
    in the block parser, and the module cycle never forms.

    The two differ in one rule: a scrutinee refuses a record construction,
    because `if READY { ... }` would otherwise be ambiguous with the block that
    follows it. -}
data ExpressionParsers = ExpressionParsers
  { expressionOf :: BlockParser -> Parser (Located Expression)
  , scrutineeOf :: BlockParser -> Parser (Located Expression)
  , expressionAt :: BlockParser -> Int -> Parser (Located Expression)
  }

{-| A block standing where an expression is wanted, which is what an `else`
    branch and a match arm both are. -}
blockExpression :: BlockParser -> Parser (Located Expression)
blockExpression blockParser = do
  block <- blockParser
  pure (Located (locatedSpan block) (BlockExpression block))


parseIf :: ExpressionParsers -> BlockParser -> Parser (Located Expression)
parseIf parsers blockParser = do
  keyword <- advanceToken
  patternCondition <- matchKeyword KwLet
  case patternCondition of
    Just _ -> parseIfLet parsers blockParser keyword
    Nothing -> parseBooleanIf parsers blockParser keyword

parseBooleanIf
  :: ExpressionParsers -> BlockParser -> Token -> Parser (Located Expression)
parseBooleanIf parsers blockParser keyword = do
  condition <- scrutineeOf parsers blockParser
  case locatedValue condition of
    InvalidExpression ->
      pure (Located (mergedOrLeft (tokenSpan keyword) (locatedSpan condition)) InvalidExpression)
    _ -> do
      thenBlock <- blockParser
      elseExpression <- parseElse parsers blockParser
      let final = maybe (locatedSpan thenBlock) locatedSpan elseExpression
      pure (Located (mergedOrLeft (tokenSpan keyword) final)
        (IfExpression condition (onlyBranch elseExpression thenBlock) elseExpression))

-- | The branch of an `if` without `else` has its value dropped.
onlyBranch :: Maybe (Located Expression) -> Located Block -> Located Block
onlyBranch alternative branch = maybe (droppedResult branch) (const branch) alternative

parseIfLet
  :: ExpressionParsers -> BlockParser -> Token -> Parser (Located Expression)
parseIfLet parsers blockParser keyword = do
  pattern' <- parsePattern
  case locatedValue pattern' of
    InvalidPattern -> pure ()
    value | patternCanFail value -> pure ()
    _ ->
      emitParseError "E1056" (locatedSpan pattern') "if let pattern always matches"
        (Just "use let for an unconditional binding, or choose a pattern that can fail")
  _ <- expectSymbol "=" "between the pattern and its value"
  subject <- scrutineeOf parsers blockParser
  thenBlock <- blockParser
  elseExpression <- parseElse parsers blockParser
  let final = maybe (locatedSpan thenBlock) locatedSpan elseExpression
  pure
    ( Located (mergedOrLeft (tokenSpan keyword) final)
        (IfLetExpression pattern' subject (onlyBranch elseExpression thenBlock) elseExpression)
    )

patternCanFail :: Pattern -> Bool
patternCanFail pattern' = case pattern' of
  WildcardPattern -> False
  BindingPattern _ -> False
  LiteralPattern _ -> True
  RangePattern{} -> True
  TuplePattern members -> any (patternCanFail . locatedValue) members
  {-| A sequence pattern names a length, and a sequence has whatever length it
      has. Even `[..rest]`, which names none, is written to be a sequence and
      fails against anything else. -}
  ArrayPattern{} -> True
  ConstructorPattern{} -> True
  RecordPattern path fields _ ->
    maybe (any fieldCanFail fields) (const True) path
  AlternativePattern alternatives -> all (patternCanFail . locatedValue) alternatives
  InvalidPattern -> True
 where
  fieldCanFail (Located _ field) =
    maybe False (patternCanFail . locatedValue) (fieldPatternValue field)

{-| Whether a pattern asks a question a plain `let` has no way to answer.

    A `let` that takes a value apart has nowhere to go when the pattern does not
    apply, so a pattern that tests a tag, a literal, or a range belongs in
    `let ... else`, which does. A sequence's length is the one exception: it is
    checked where the binding runs and reported there, exactly as reading past
    the end of the same sequence already is, and requiring a fallback for it
    would mean writing one at every `let [first, ..rest] = items`.

    Reported at parse time rather than at typing, because the answer is the
    pattern's own shape and the reader is looking at it. -}
patternTestsValue :: Pattern -> Bool
patternTestsValue pattern' = case pattern' of
  WildcardPattern -> False
  BindingPattern _ -> False
  LiteralPattern _ -> True
  RangePattern{} -> True
  TuplePattern members -> any (patternTestsValue . locatedValue) members
  ArrayPattern prefix _ suffix -> any (patternTestsValue . locatedValue) (prefix <> suffix)
  ConstructorPattern{} -> True
  RecordPattern path fields _ ->
    maybe (any fieldTestsValue fields) (const True) path
  AlternativePattern _ -> True
  InvalidPattern -> False
 where
  fieldTestsValue (Located _ field) =
    maybe False (patternTestsValue . locatedValue) (fieldPatternValue field)

parseElse :: ExpressionParsers -> BlockParser -> Parser (Maybe (Located Expression))
parseElse parsers blockParser = do
  elseKeyword <- matchKeyword KwElse
  case elseKeyword of
    Nothing -> pure Nothing
    Just _ -> do
      kind <- peekKind
      case kind of
        Keyword KwIf -> Just <$> expressionAt parsers blockParser 0
        _ | isSymbol "{" kind -> Just <$> blockExpression blockParser
        _ -> do
          spanValue <- currentSpan
          emitParseError "E1042" spanValue "expected if or block after else"
            (Just "add if or a block after else")
          pure (Just (Located spanValue InvalidExpression))

{-| Postfix continuation is line-sensitive per [[grammar/pudu]]: a line-initial
    `(` or `[` starts a new statement, while a line-initial `.`, `?`, or
    `.await` continues a fluent chain. -}
{-| `match` scrutinizes one expression and requires at least one `case` arm.
    Arms are separated by line breaks like every other construct. -}
parseMatch :: ExpressionParsers -> BlockParser -> Parser (Located Expression)
parseMatch parsers blockParser = do
  keyword <- advanceToken
  scrutinee <- scrutineeOf parsers blockParser
  _ <- expectSymbol "{" "to start the match arms"
  arms <- parseArms parsers blockParser []
  closing <- expectSymbol "}" "to close the match arms"
  case arms of
    [] ->
      emitParseError "E1051" (tokenSpan closing) "match requires at least one case arm"
        (Just "add a case arm, or replace the match with an if expression")
    _ -> pure ()
  pure
    ( Located (mergedOrLeft (tokenSpan keyword) (tokenSpan closing))
        (MatchExpression scrutinee arms)
    )

parseArms :: ExpressionParsers -> BlockParser -> [Located MatchArm] -> Parser [Located MatchArm]
parseArms parsers blockParser reversed = do
  kind <- peekKind
  exhausted <- budgetExhausted
  if isSymbol "}" kind || kind == EndOfFile || exhausted
    then pure (reverse reversed)
    else do
      before <- peekToken
      arm <- parseArm parsers blockParser
      after <- peekToken
      if before == after
        then advanceToken >> pure (reverse reversed)
        else parseArms parsers blockParser (arm : reversed)

parseArm :: ExpressionParsers -> BlockParser -> Parser (Located MatchArm)
parseArm parsers blockParser = do
  keyword <- expectKeyword KwCase "to start a match arm"
  pattern' <- parsePattern
  guard <- parseGuard parsers blockParser
  _ <- expectSymbol "=>" "before the arm body"
  body <- parseArmBody parsers blockParser
  pure
    ( Located (mergedOrLeft (tokenSpan keyword) (locatedSpan body))
        MatchArm{armPattern = pattern', armGuard = guard, armBody = body}
    )

parseGuard :: ExpressionParsers -> BlockParser -> Parser (Maybe (Located Expression))
parseGuard parsers blockParser = do
  guardKeyword <- matchKeyword KwIf
  case guardKeyword of
    Nothing -> pure Nothing
    Just _ -> Just <$> withMatchGuard (expressionOf parsers blockParser)

parseArmBody :: ExpressionParsers -> BlockParser -> Parser (Located Expression)
parseArmBody parsers blockParser = do
  kind <- peekKind
  if isSymbol "{" kind
    then blockExpression blockParser
    else expressionOf parsers blockParser

{-| Parse a labelled loop.

    A label is written `@name` before the loop it names, and `break @name`
    leaves that loop from inside any number of nested ones. The sigil is what
    makes `break @outer value` readable at all: with bare names, `break outer`
    could equally be a label or the value `outer`, and no lookahead settles it,
    so a reader would have to know which loops were labelled to know what the
    statement did.

    Only a loop may be labelled. Naming anything else would promise a `break`
    that has nowhere to go. -}
parseLabelled :: ExpressionParsers -> BlockParser -> Parser (Located Expression)
parseLabelled parsers blockParser = do
  sigil <- advanceToken
  name <- expectIdentifier "after @ to name the loop"
  let label = Just name
      start = tokenSpan sigil
  kind <- peekKind
  case kind of
    Keyword KwLoop -> extend start <$> parseLoop parsers blockParser label
    Keyword KwWhile -> extend start <$> parseWhile parsers blockParser label
    Keyword KwFor -> extend start <$> parseFor parsers blockParser label
    _ -> do
      token <- peekToken
      labelWithoutLoop token
 where
  extend start (Located here value) = Located (mergedOrLeft start here) value

{-| `while`, `loop`, and `for` are expressions whose bodies are blocks. `loop`
    takes the type of what its `break` statements carry; the other two are `()`,
    because a loop with a condition can finish without ever reaching a `break`
    and would then have no value to give. Typing enforces that, not parsing. -}
parseWhile :: ExpressionParsers -> BlockParser -> Maybe (Located Text) -> Parser (Located Expression)
parseWhile parsers blockParser label = do
  keyword <- advanceToken
  patternCondition <- matchKeyword KwLet
  case patternCondition of
    Just _ -> parseWhileLet parsers blockParser label keyword
    Nothing -> parseBooleanWhile parsers blockParser label keyword

parseBooleanWhile
  :: ExpressionParsers -> BlockParser -> Maybe (Located Text) -> Token
  -> Parser (Located Expression)
parseBooleanWhile parsers blockParser label keyword = do
  condition <- scrutineeOf parsers blockParser
  body <- blockParser
  pure
    ( Located (mergedOrLeft (tokenSpan keyword) (locatedSpan body))
        (WhileExpression label condition (droppedResult body))
    )

{-| `while let PATTERN = EXPRESSION BLOCK` repeats while a refutable pattern
    matches. The subject is read again before each turn, which is what makes the
    loop finish: a subject read once would either match forever or never. -}
parseWhileLet
  :: ExpressionParsers -> BlockParser -> Maybe (Located Text) -> Token
  -> Parser (Located Expression)
parseWhileLet parsers blockParser label keyword = do
  pattern' <- parsePattern
  case locatedValue pattern' of
    InvalidPattern -> pure ()
    value | patternCanFail value -> pure ()
    _ ->
      emitParseError "E1058" (locatedSpan pattern') "while let pattern always matches"
        (Just "use while with a condition, or choose a pattern that can fail")
  _ <- expectSymbol "=" "between the pattern and its value"
  subject <- scrutineeOf parsers blockParser
  body <- blockParser
  pure
    ( Located (mergedOrLeft (tokenSpan keyword) (locatedSpan body))
        (WhileLetExpression label pattern' subject (droppedResult body))
    )

parseLoop :: ExpressionParsers -> BlockParser -> Maybe (Located Text) -> Parser (Located Expression)
parseLoop _ blockParser label = do
  keyword <- advanceToken
  body <- blockParser
  pure
    ( Located (mergedOrLeft (tokenSpan keyword) (locatedSpan body))
        (LoopExpression label (droppedResult body))
    )

parseFor :: ExpressionParsers -> BlockParser -> Maybe (Located Text) -> Parser (Located Expression)
parseFor parsers blockParser label = do
  keyword <- advanceToken
  binder <- parsePattern
  _ <- expectKeyword KwIn "between the pattern and the iterated expression"
  iterated <- scrutineeOf parsers blockParser
  body <- blockParser
  pure
    ( Located (mergedOrLeft (tokenSpan keyword) (locatedSpan body))
        (ForExpression label binder iterated (droppedResult body))
    )

{-| `comptime for element: Type in list where Bounds { body }`. The element is
    a binding with its type written down rather than a general pattern:
    unrolling needs one type per element, and the typed binding states it.
    The source is read as a scrutinee for the same reason a `for` iterable
    is — a record construction before the `where` would be ambiguous with the
    body that follows it. -}
parseComptimeFor :: ExpressionParsers -> BlockParser -> Parser (Located Expression)
parseComptimeFor parsers blockParser = do
  start <- advanceToken
  _ <- expectKeyword KwFor "after comptime to open a compile-time loop"
  element <- expectValueIdentifier "for the loop element"
  _ <- expectSymbol ":" "after the loop element"
  elementType <- parseTypeSyntax
  _ <- expectKeyword KwIn "between the element type and the iterated list"
  source <- scrutineeOf parsers blockParser
  constraints <- parseWhereClause
  body <- blockParser
  pure
    ( Located (mergedOrLeft (tokenSpan start) (locatedSpan body))
        ( ComptimeForExpression
            ComptimeFor
              { comptimeForElement = element
              , comptimeForType = elementType
              , comptimeForSource = source
              , comptimeForConstraints = constraints
              , comptimeForBody = droppedResult body
              }
        )
    )
