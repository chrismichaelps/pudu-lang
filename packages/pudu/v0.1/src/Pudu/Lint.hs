{-| @Program.Lint.Module — typed source findings and verified safe edits. -}
module Pudu.Lint
  ( FixApplicability (..)
  , LintFinding (..)
  , LintFix (..)
  , LintResult (..)
  , LintStats (..)
  , applySafeFixes
  , lintModule
  ) where

import Data.List (sortOn)
import Data.Ord (Down (..))
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Diagnostic
  ( Diagnostic
  , DiagnosticCode
  , Severity (Warning)
  , diagnostic
  , diagnosticCode
  , diagnosticSpan
  , mkDiagnosticCode
  , withHelp
  )
import Pudu.Frontend.Syntax.Located (Located (..), locatedSpan)
import Pudu.Frontend.Syntax.Tree (Expression (..), Literal (..), Module (..))
import Pudu.Frontend.Syntax.Walk (WalkNode (..), declarationNodes)
import Pudu.Source
  ( Source
  , Span
  , sourceText
  , spanEnd
  , spanStart
  , unOffset
  )
import Pudu.Lint.Constants (redundantBooleanComparison)
import Pudu.Lint.Security (Concern (..), declarationConcern, expressionConcern, functionConcern)
import Pudu.Type (TypeInfo, typeAt)
import Pudu.Type.Value (boolType)

data FixApplicability = Safe
  deriving stock (Eq, Ord, Show)

data LintFix = LintFix
  { lintFixStart :: !Int
  , lintFixEnd :: !Int
  , lintFixReplacement :: !Text
  , lintFixApplicability :: !FixApplicability
  }
  deriving stock (Eq, Show)

data LintFinding = LintFinding
  { lintDiagnostic :: !Diagnostic
  , lintRuleName :: !Text
  , lintFix :: !(Maybe LintFix)
  }
  deriving stock (Eq, Show)

newtype LintStats = LintStats
  { lintVisitedExpressions :: Int
  }
  deriving stock (Eq, Show)

data LintResult = LintResult
  { lintFindings :: ![LintFinding]
  , lintStats :: !LintStats
  }
  deriving stock (Eq, Show)

{-| Findings for every declaration, function, and expression of a module, via [[Syntax Walk]]. -}
lintModule :: Source -> TypeInfo -> Module -> LintResult
lintModule source types parsed =
  let nodes = concatMap declarationNodes (moduleDeclarations parsed)
      expressions = [expr | ExpressionNode expr <- nodes]
      findings = concatMap nodeFindings nodes
   in LintResult
        { lintFindings = sortOn findingKey findings
        , lintStats = LintStats (length expressions)
        }
 where
  nodeFindings node = case node of
    DeclarationNode located -> maybe [] (: []) (declarationConcern located >>= findingOf)
    FunctionNode function -> maybe [] (: []) (functionConcern function >>= findingOf)
    BlockNode _ -> []
    ExpressionNode located ->
      maybe [] (: []) (lintExpression source types located)
        <> maybe [] (: []) (expressionConcern located >>= findingOf)

{-| Lint finding for a concern; no fix. -}
findingOf :: Concern -> Maybe LintFinding
findingOf concern = do
  code <- mkDiagnosticCode (concernCode concern)
  base <- diagnostic code Warning (concernSpan concern) (concernMessage concern)
  pure LintFinding
    { lintDiagnostic = withHelp (concernHelp concern) base
    , lintRuleName = concernRule concern
    , lintFix = Nothing
    }

findingKey :: LintFinding -> (Int, Int, DiagnosticCode)
findingKey finding =
  let value = lintDiagnostic finding
   in ( unOffset (spanStart (diagnosticSpan value))
      , unOffset (spanEnd (diagnosticSpan value))
      , diagnosticCode value
      )

{-| Publish a fix only after type and exact source spelling agree. -}
lintExpression :: Source -> TypeInfo -> Located Expression -> Maybe LintFinding
lintExpression source types (Located whole expression) = do
  (operand, literal, operator) <- comparisonCandidate expression
  if typeAt types (locatedSpan operand) /= Just boolType
    then Nothing
    else do
      replacement <- verifiedReplacement source whole operand literal operator
      code <- mkDiagnosticCode redundantBooleanComparison
      base <- diagnostic code Warning whole "comparison with a Boolean literal is redundant"
      pure
        LintFinding
          { lintDiagnostic = withHelp ("replace it with " <> replacement) base
          , lintRuleName = "redundant-boolean-comparison"
          , lintFix = Just LintFix
              { lintFixStart = unOffset (spanStart whole)
              , lintFixEnd = unOffset (spanEnd whole)
              , lintFixReplacement = replacement
              , lintFixApplicability = Safe
              }
          }

comparisonCandidate :: Expression -> Maybe (Located Expression, Located Expression, Text)
comparisonCandidate expression = case expression of
  BinaryExpression left operator right
    | operator == "==", isBoolean True right -> Just (left, right, operator)
    | operator == "==", isBoolean True left -> Just (right, left, operator)
    | operator == "!=", isBoolean False right -> Just (left, right, operator)
    | operator == "!=", isBoolean False left -> Just (right, left, operator)
  _ -> Nothing
 where
  isBoolean expected (Located _ candidate) = case candidate of
    LiteralExpression (BoolValue actual) -> actual == expected
    _ -> False

verifiedReplacement
  :: Source -> Span -> Located Expression -> Located Expression -> Text -> Maybe Text
verifiedReplacement source whole operand literal operator = do
  let operandSpan = locatedSpan operand
      literalSpan = locatedSpan literal
      operandBefore = spanStart operandSpan < spanStart literalSpan
      first = if operandBefore then operandSpan else literalSpan
      second = if operandBefore then literalSpan else operandSpan
  if spanStart whole /= spanStart first || spanEnd whole /= spanEnd second
    then Nothing
    else do
      between <- sourceSlice source (unOffset (spanEnd first)) (unOffset (spanStart second))
      replacement <- sourceSlice source
        (unOffset (spanStart operandSpan)) (unOffset (spanEnd operandSpan))
      literalText <- sourceSlice source
        (unOffset (spanStart literalSpan)) (unOffset (spanEnd literalSpan))
      if Text.strip between == operator
          && Text.strip literalText `elem` ["true", "false"]
          && not (Text.null replacement)
        then Just replacement
        else Nothing

sourceSlice :: Source -> Int -> Int -> Maybe Text
sourceSlice source start end
  | start < 0 || end < start || end > Text.length contents = Nothing
  | otherwise = Just (Text.take (end - start) (Text.drop start contents))
 where
  contents = sourceText source

{-| Apply one compatible batch in linear output construction. -}
applySafeFixes :: Source -> [LintFinding] -> Text
applySafeFixes source findings = stitch 0 selected []
 where
  contents = sourceText source
  selected = compatible
    (sortOn (\edit -> (lintFixStart edit, Down (lintFixEnd edit))) valid)
  valid =
    [ edit
    | finding <- findings
    , Just edit <- [lintFix finding]
    , lintFixApplicability edit == Safe
    , lintFixStart edit >= 0
    , lintFixEnd edit > lintFixStart edit
    , lintFixEnd edit <= Text.length contents
    ]
  compatible edits = choose 0 edits
  choose _ [] = []
  choose available (edit : rest)
    | lintFixStart edit < available = choose available rest
    | otherwise = edit : choose (lintFixEnd edit) rest
  stitch cursor edits chunks = case edits of
    [] -> Text.concat (reverse (Text.drop cursor contents : chunks))
    edit : rest ->
      let unchanged = Text.take (lintFixStart edit - cursor) (Text.drop cursor contents)
       in stitch (lintFixEnd edit) rest
            (lintFixReplacement edit : unchanged : chunks)
