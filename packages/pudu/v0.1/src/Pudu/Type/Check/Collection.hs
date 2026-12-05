{-| @Type.Check.Collection — collection checks that wait for context -}
module Pudu.Type.Check.Collection
  ( requireConcreteSetLiteral
  ) where

import qualified Pudu.Frontend.Syntax.Tree as Tree
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , ComptimeFor (..)
  , Expression (..)
  , FieldInit (..)
  , MatchArm (..)
  )
import Pudu.Source (Span)
import Pudu.Type.Env (Checker, lookupRecordedExpression, report)
import Pudu.Type.Unify (zonk)
import Pudu.Type.Value (Type (..), nominalName)

{-| Refuse every unresolved empty Set below an expression boundary, after the
    boundary has supplied every available constraint. The checker records the
    type variable at each literal span during inference; looking it up here
    preserves contextual forms such as `take(#{})` while catching nested forms
    such as `[#{\}]` that would otherwise leak a metavariable. -}
requireConcreteSetLiteral :: Span -> Tree.Expression -> Type -> Checker ()
requireConcreteSetLiteral spanValue expression inferred =
  mapM_ requireConcrete (emptySets (Located spanValue expression))
 where
  requireConcrete (Located literalSpan _) = do
    recorded <- lookupRecordedExpression literalSpan
    resolved <- zonk (maybe inferred id recorded)
    case resolved of
      NominalType identity [VariableType _]
        | nominalName identity == "Set" ->
            report "E3037" literalSpan
              "an empty Set needs an element type"
              (Just "annotate it, for example: let values: Set[Int] = #{}")
      _ -> pure ()

emptySets :: Located Expression -> [Located Expression]
emptySets located@(Located _ expression) = case expression of
  SetExpression [] -> [located]
  SetExpression members -> descend members
  UnaryExpression _ operand -> descend [operand]
  BinaryExpression left _ right -> descend [left, right]
  CallExpression callee arguments -> descend (callee : arguments)
  MemberExpression target _ -> descend [target]
  IndexExpression target index -> descend [target, index]
  MultiIndexExpression target indices -> descend (target : indices)
  RangeExpression lower _ upper -> descend (maybe [] pure lower <> maybe [] pure upper)
  TryExpression target -> descend [target]
  AwaitExpression target -> descend [target]
  TupleExpression members -> descend members
  ArrayExpression members -> descend members
  MacroCall _ arguments -> descend arguments
  UnsafeExpression _ block -> blockEmptySets block
  ScopeExpression block -> blockEmptySets block
  TypeApplication target _ -> descend [target]
  RecordExpression _ fields ->
    descend [value | Located _ field <- fields, Just value <- [fieldInitValue field]]
  RecordUpdateExpression _ source fields ->
    descend (source : [value | Located _ field <- fields, Just value <- [fieldInitValue field]])
  BlockExpression block -> blockEmptySets block
  IfExpression condition thenBlock elseBranch ->
    descend (condition : maybe [] pure elseBranch) <> blockEmptySets thenBlock
  IfLetExpression _ subject thenBlock elseBranch ->
    descend (subject : maybe [] pure elseBranch) <> blockEmptySets thenBlock
  MatchExpression subject arms ->
    descend (subject : concatMap armExpressions arms)
  WhileExpression _ condition body -> descend [condition] <> blockEmptySets body
  WhileLetExpression _ _ subject body -> descend [subject] <> blockEmptySets body
  LoopExpression _ body -> blockEmptySets body
  ForExpression _ _ source body -> descend [source] <> blockEmptySets body
  ComptimeForExpression loop ->
    descend [comptimeForSource loop] <> blockEmptySets (comptimeForBody loop)
  LiteralExpression _ -> []
  NameExpression _ -> []
  {-| A literal's body is ordinary expression, and an empty set written inside
      one is as unresolved as one written outside it. -}
  LambdaExpression function -> case Tree.functionBody function of
    Just (Located _ (Tree.ExpressionBody body)) -> descend [body]
    Just (Located _ (Tree.BlockBody block)) -> blockEmptySets block
    Nothing -> []
  InvalidExpression -> []
 where
  descend = concatMap emptySets

{-| A block's statements are searched beside its result, because an empty set
    written in one is as unresolved as one written in the other. -}
blockEmptySets :: Located Block -> [Located Expression]
blockEmptySets (Located _ block) =
  concatMap statementEmptySets (blockStatements block)
    <> maybe [] emptySets (blockResult block)

statementEmptySets :: Located Tree.Statement -> [Located Expression]
statementEmptySets (Located _ statement) = case statement of
  Tree.DeclarationStatement (Located _ (Tree.BindingDeclaration _ _ _ _ value _)) -> emptySets value
  Tree.DeclarationStatement _ -> []
  Tree.ExpressionStatement value -> emptySets value
  Tree.ReturnStatement value -> maybe [] emptySets value
  Tree.BreakStatement _ value -> maybe [] emptySets value
  Tree.ContinueStatement _ -> []
  Tree.LetElseStatement _ subject fallback -> emptySets subject <> blockEmptySets fallback
  Tree.LetPatternStatement _ _ _ subject -> emptySets subject
  Tree.InvalidStatement -> []

armExpressions :: Located MatchArm -> [Located Expression]
armExpressions (Located _ arm) = maybe [] pure (armGuard arm) <> [armBody arm]
