{-| @Test.Frontend.ParserExpression.PrecedenceSpec — binary precedence, associativity, and line-leading continuation -}
module Pudu.Frontend.ParserExpression.PrecedenceSpec
  ( precedenceProperties
  , testBinaryVocabulary
  , testLineLeadingOperators
  , testPrecedence
  , testPrecedenceBands
  , testReferencePairs
  ) where

import Data.Text (Text)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

import Pudu.Frontend.ParserExpression.Common
  ( codes
  , diagnosticOffsets
  , firstOf
  , helps
  , parse
  , remainingOf
  , shape
  , validShape
  )
import Pudu.Frontend.Token (SymbolKind (..), TokenKind (..))

precedenceProperties :: [(String, IO Property)]
precedenceProperties =
  [ ("binary precedence and associativity are explicit", testPrecedence)
  , ("closed binary vocabulary parses exhaustively", testBinaryVocabulary)
  , ("a reference to a prefixed operand opens an expression", testReferencePairs)
  , ("every precedence band binds as the grammar states", testPrecedenceBands)
  , ("an operator that cannot begin an expression continues the line above", testLineLeadingOperators)
  ]

testReferencePairs :: IO Property
testReferencePairs = do
  pairs <- traverse parse ["&-a", "&*a", "f(&-a, &*b)", "[&-a]", "a &- &-b", "x[..&-a]"]
  spelled <- traverse parse ["&(-a)", "&(*a)", "f(&(-a), &(*b))", "[&(-a)]", "a &- &(-b)", "x[..&(-a)]"]
  between <- traverse parse ["a &- b", "a&-b", "a &* b", "a &*b"]
  missing <- parse "&+a"
  pure $ conjoin
    [ counterexample "the short spelling is the long one" (map validShape pairs === map validShape spelled)
    , counterexample "between operands it wraps" (map validShape between === ["(a&-b)", "(a&-b)", "(a&*b)", "(a&*b)"])
    , counterexample "no operand has a plus prefix" (codes missing === ["E1040"])
    ]

testLineLeadingOperators :: IO Property
testLineLeadingOperators = do
  let continuingOperators =
        [ "=", "||", "|", "&&", "==", "!=", "<", "<=", ">", ">="
        , "in"
        , "^", "<<", ">>", "+", "&+", "&-", "+|", "-|"
        , "/", "%", "&*", "*|"
        ]
  continued <- traverse (\operator -> parse ("a\n" <> operator <> " b")) continuingOperators
  let expected = map (\operator -> "(a" <> operator <> "b)") continuingOperators
  trailing <- parse "a +\nb"
  {-| A range is prefix-capable too: `..end` is a range with no start. -}
  prefixed <- traverse parse ["a\n- b", "a\n& b", "a\n* b", "a\n.. b", "a\n..= b"]
  mixed <- traverse parse
    [ "a\n+ b\n- c", "a\n== b\n& c", "a\n/ b\n* c", "a == b\n+ c\n- d" ]
  delimited <- traverse parse
    [ "(a\n+ b\n- c)"
    , "f(a\n+ b\n- c)"
    , "values[a\n+ b\n- c]"
    , "[a\n+ b\n- c]"
    , "(a\n+ b\n- nested(c), d)"
    , "(a\n+ b\n- c\n& d\n* e)"
    ]
  unindented <- parse "a\n+ b"
  deeplyIndented <- parse "a\n        + b"
  pure $ conjoin
    [ counterexample "operators with no prefix form join the line above"
        (map validShape continued === expected)
    , counterexample "a trailing operator still continues"
        (validShape trailing === "(a+b)")
    , counterexample "an operator that can begin an expression is left for the next statement"
        (map (shape . firstOf) prefixed === ["a", "a", "a", "a", "a"])
    , counterexample "and the operator itself is still waiting in the stream"
        (map remainingOf prefixed
          === [ Symbol SymMinus, Symbol SymAmpersand, Symbol SymStar
              , Symbol SymRangeExclusive, Symbol SymRangeInclusive
              ])
    , counterexample "a prefix spelling after a leading-operator chain is refused once"
        (map codes mixed === replicate 4 ["E1055"])
    , counterexample "the ambiguous operator remains available to the statement parser"
        (map remainingOf mixed
          === [Symbol SymMinus, Symbol SymAmpersand, Symbol SymStar, Symbol SymMinus])
    , counterexample "delimited ambiguity produces exactly one diagnostic"
        (map codes delimited === replicate 6 ["E1055"])
    , counterexample "group, call, index, array, and tuple owners still receive their delimiter"
        (map remainingOf delimited === replicate 6 EndOfFile)
    , counterexample "the diagnostic points at the ambiguous operator"
        (map diagnosticOffsets mixed === [[6], [7], [6], [11]])
    , counterexample "the diagnostic explains the two explicit spellings"
        ( map helps mixed
          === [ ["end the preceding line with - to continue, or wrap this prefix expression in parentheses to start a new statement"]
              , ["end the preceding line with & to continue, or wrap this prefix expression in parentheses to start a new statement"]
              , ["end the preceding line with * to continue, or wrap this prefix expression in parentheses to start a new statement"]
              , ["end the preceding line with - to continue, or wrap this prefix expression in parentheses to start a new statement"]
              ]
        )
    , counterexample "delimited help does not promise an impossible statement"
        ( map helps delimited
          === [ ["end the preceding line with - to continue, or rewrite the enclosing expression so this prefix expression is not adjacent to the chain"]
              , ["end the preceding line with - to continue, or rewrite the enclosing expression so this prefix expression is not adjacent to the chain"]
              , ["end the preceding line with - to continue, or rewrite the enclosing expression so this prefix expression is not adjacent to the chain"]
              , ["end the preceding line with - to continue, or rewrite the enclosing expression so this prefix expression is not adjacent to the chain"]
              , ["end the preceding line with - to continue, or rewrite the enclosing expression so this prefix expression is not adjacent to the chain"]
              , ["end the preceding line with - to continue, or rewrite the enclosing expression so this prefix expression is not adjacent to the chain"]
              ]
        )
    , counterexample "indentation does not decide it"
        (validShape unindented === validShape deeplyIndented)
    ]

testPrecedence :: IO Property
testPrecedence = do
  assignment <- parse "a = b = c"
  subtraction <- parse "a - b - c"
  mixed <- parse "a + b * c"
  membership <- parse "a in b == c"
  bitwiseOr <- parse "a | b == c"
  bitwiseAnd <- parse "a & b == c"
  bitwiseFamily <- parse "a | b ^ c & d"
  logicalOverBitwise <- parse "a || b | c"
  pure $ conjoin
    [ validShape assignment === "(a=(b=c))"
    , validShape subtraction === "((a-b)-c)"
    , validShape mixed === "(a+(b*c))"
    , validShape membership === "((ainb)==c)"
    , counterexample "every bitwise operator binds tighter than equality"
        (map validShape [bitwiseOr, bitwiseAnd] === ["((a|b)==c)", "((a&b)==c)"])
    , counterexample "or, exclusive or, and and nest in that order"
        (validShape bitwiseFamily === "(a|(b^(c&d)))")
    , counterexample "the logical operators stay below the bitwise ones"
        (validShape logicalOverBitwise === "(a||(b|c))")
    ]

testBinaryVocabulary :: IO Property
testBinaryVocabulary = do
  let operators = ["=", "||", "&&", "==", "!=", "<", "<=", ">", ">=", "in", "..", "..=",
        "<<", ">>", "^", "|", "+", "-", "&+", "&-", "+|", "-|", "*", "/", "%", "&*", "*|"]
  results <- traverse (\operator -> parse ("a " <> operator <> " b")) operators
  pure (map validShape results === map (\operator -> "(a" <> operator <> "b)") operators)

testPrecedenceBands :: IO Property
testPrecedenceBands = do
  let bands :: [Text]
      bands = ["*", "+", "<<", "&", "^", "|", "<", "==", "&&", "||"]
      chaining = filter (`notElem` comparisons) bands
      comparisons = ["<", "<=", ">", ">=", "in", "==", "!="]
      adjacent = zip bands (drop 1 bands)
  tighter <- traverse (\(t, l) -> parse ("a " <> t <> " b " <> l <> " c")) adjacent
  let expected = ["((a" <> t <> "b)" <> l <> "c)" | (t, l) <- adjacent]
  associativity <- traverse (\op -> parse ("a " <> op <> " b " <> op <> " c")) chaining
  let leftAssociative = ["((a" <> op <> "b)" <> op <> "c)" | op <- chaining]
  chained <- traverse parse ["a < b < c", "a <= b > c", "a < b in c", "a == b == c", "a == b != c"]
  grouped <- traverse parse ["(a < b) == c", "a < b && b < c"]
  assignment <- parse "a = b = c"
  unaryBinding <- parse "-a * -b"
  postfixBinding <- parse "-f(a)"
  pure $ conjoin
    [ counterexample "each band binds tighter than the next"
        (map validShape tighter === expected)
    , counterexample "every chaining binary band is left-associative"
        (map validShape associativity === leftAssociative)
    , counterexample "a second comparison from the same level is refused"
        (map codes chained === replicate 5 ["E1076"])
    , counterexample "the refusal points at the second operator"
        (map diagnosticOffsets chained === [[6], [7], [6], [7], [7]])
    , counterexample "and names the two spellings that are meant"
        (map helps (take 1 chained)
          === [["join the comparisons with &&, as in a < b && b < c, or parenthesize one of them"]])
    , counterexample "a parenthesized or joined comparison is not a chain"
        (map validShape grouped === ["((a<b)==c)", "((a<b)&&(b<c))"])
    , counterexample "assignment is right-associative"
        (validShape assignment === "(a=(b=c))")
    , counterexample "a prefix operator binds tighter than every binary one"
        (validShape unaryBinding === "((-a)*(-b))")
    , counterexample "and looser than every postfix one"
        (validShape postfixBinding === "(-f(a))")
    ]
