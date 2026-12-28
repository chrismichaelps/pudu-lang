{-| @Pudu.Eval.Compile.Layout.Module — where a compiled body keeps its locals -}
module Pudu.Eval.Compile.Layout
  ( boundNames
  , slotLayout
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Eval.Capture (reachableNames)
import Pudu.Frontend.Expand.Substitute (patternNames)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree

{-| Admit fixed positions for binders whose lifetimes never overlap via nested
    shadowing and whose reads follow their introduction and lexical scope.
    Disjoint sibling scopes (such as separate `match` arms or `if`/`else`
    branches) safely share a slot for the same spelling, while nested shadowing
    and uncertain captures retain name lookup. -}
slotLayout :: [Text] -> FunctionBody -> Maybe (Map Text Int)
slotLayout parameters body
  | null parameters && null placed = Nothing
  | Set.size parameterSet /= length parameters = Nothing
  | not (Set.disjoint slottedSet framedSet) = Nothing
  | not (noNestedShadow parameterSet found) = Nothing
  | not (validAccesses slottedSet parameterSet found) = Nothing
  | otherwise = Just (Map.fromList (zip (uniqueOrder (parameters <> placed)) [0 ..]))
 where
  found = bodyBinders body
  inventory = flattenBinders found
  declared = [name | Declared name <- inventory]
  placed = declared <> [name | Matched name <- inventory]
  framedNames = [name | Framed name <- inventory]
  parameterSet = Set.fromList parameters
  slottedSet = Set.fromList (parameters <> placed)
  framedSet = Set.fromList framedNames

  uniqueOrder = go Set.empty
   where
    go _ [] = []
    go seen (n : rest)
      | Set.member n seen = go seen rest
      | otherwise = n : go (Set.insert n seen) rest

{-| Every name a body binds itself, however it is bound. -}
boundNames :: FunctionBody -> Set Text
boundNames body = Set.fromList
  [ name
  | binder <- flattenBinders (bodyBinders body)
  , Just name <- [nameBound binder]
  ]
 where
  nameBound binder = case binder of
    Declared name -> Just name
    Matched name -> Just name
    Framed name -> Just name
    _ -> Nothing

bodyBinders :: FunctionBody -> [Binder]
bodyBinders body = case body of
  BlockBody block -> fromBlock block
  ExpressionBody expression -> fromExpression expression

{-| Reject nested shadowing where a binder reintroduces a name already active
    in an enclosing scope, while allowing disjoint sibling scopes to reuse
    the same name. -}
noNestedShadow :: Set Text -> [Binder] -> Bool
noNestedShadow active entries = case entries of
  [] -> True
  entry : rest -> case entry of
    Scoped nested -> noNestedShadow active nested && noNestedShadow active rest
    Used _ -> noNestedShadow active rest
    Declared name -> not (Set.member name active) && noNestedShadow (Set.insert name active) rest
    Matched name -> not (Set.member name active) && noNestedShadow (Set.insert name active) rest
    Framed name -> not (Set.member name active) && noNestedShadow (Set.insert name active) rest

{-| A name a body binds: by `let`, or by a pattern the compiled code matches
    (a `match` arm, an `if let`, a loop's, or a destructuring `let`), each of
    which takes a slot; or by an unrolled loop, which is read by name. -}
data Binder = Declared Text | Matched Text | Framed Text | Used Text | Scoped [Binder]

flattenBinders :: [Binder] -> [Binder]
flattenBinders = walk []
 where
  walk pending entries = case entries of
    [] -> case pending of
      [] -> []
      next : rest -> walk rest next
    Scoped nested : rest -> walk (rest : pending) nested
    Used _ : rest -> walk pending rest
    binder : rest -> binder : walk pending rest

validAccesses :: Set Text -> Set Text -> [Binder] -> Bool
validAccesses eligible = walk
 where
  walk _ [] = True
  walk active (entry : rest) = case entry of
    Scoped nested -> walk active nested && walk active rest
    Used name ->
      (Set.notMember name eligible || Set.member name active) && walk active rest
    Declared name -> bound name
    Matched name -> bound name
    Framed name -> bound name
   where
    bound name = walk (Set.insert name active) rest

fromBlock :: Located Block -> [Binder]
fromBlock (Located _ block) =
  [Scoped (concatMap fromStatement (blockStatements block) <> foldMap fromExpression (blockResult block))]

fromStatement :: Located Statement -> [Binder]
fromStatement (Located _ statement) = case statement of
  DeclarationStatement (Located _ (BindingDeclaration _ _ name _ value _)) ->
    fromExpression value <> [Declared (locatedValue name)]
  DeclarationStatement _ -> []
  ExpressionStatement expression -> fromExpression expression
  ReturnStatement value -> foldMap fromExpression value
  BreakStatement _ value -> foldMap fromExpression value
  ContinueStatement _ -> []
  LetElseStatement pattern' subject fallback ->
    fromExpression subject <> fromBlock fallback <> matched pattern'
  LetPatternStatement _ pattern' _ subject -> fromExpression subject <> matched pattern'
  InvalidStatement -> []

fromExpression :: Located Expression -> [Binder]
fromExpression (Located _ expression) = case expression of
  UnaryExpression _ operand -> fromExpression operand
  BinaryExpression left _ right -> fromExpression left <> fromExpression right
  CallExpression callee arguments -> fromExpression callee <> concatMap fromExpression arguments
  MemberExpression target _ -> fromExpression target
  IndexExpression target index -> fromExpression target <> fromExpression index
  MultiIndexExpression target indices -> foldMap fromExpression (target : indices)
  RangeExpression lower _ upper -> foldMap fromExpression lower <> foldMap fromExpression upper
  TryExpression target -> fromExpression target
  AwaitExpression target -> fromExpression target
  TupleExpression members -> concatMap fromExpression members
  ArrayExpression members -> concatMap fromExpression members
  SetExpression members -> concatMap fromExpression members
  UnsafeExpression _ body -> fromBlock body
  MacroCall _ arguments -> concatMap fromExpression arguments
  ScopeExpression body -> fromBlock body
  TypeApplication target _ -> fromExpression target
  RecordExpression _ fields -> concatMap fromField fields
  RecordUpdateExpression _ source fields -> fromExpression source <> concatMap fromField fields
  BlockExpression block -> fromBlock block
  IfExpression condition thenBlock elseBranch ->
    fromExpression condition <> fromBlock thenBlock <> foldMap fromExpression elseBranch
  IfLetExpression pattern' subject thenBlock elseBranch ->
    fromExpression subject <> [Scoped (matched pattern' <> fromBlock thenBlock)]
      <> foldMap fromExpression elseBranch
  MatchExpression subject arms -> fromExpression subject <> concatMap fromArm arms
  WhileExpression _ condition body -> fromExpression condition <> fromBlock body
  WhileLetExpression _ pattern' subject body ->
    fromExpression subject <> [Scoped (matched pattern' <> fromBlock body)]
  LoopExpression _ body -> fromBlock body
  ForExpression _ binder iterated body ->
    fromExpression iterated <> [Scoped (matched binder <> fromBlock body)]
  {-| The element binds one slot like a pattern with one name; the source and
      body are read for the bindings they declare. -}
  ComptimeForExpression loop ->
    fromExpression (comptimeForSource loop)
      <> [Scoped (Framed (locatedValue (comptimeForElement loop))
          : fromBlock (comptimeForBody loop))]
  LiteralExpression _ -> []
  NameExpression (first :| _) -> [Used first]
  LambdaExpression function -> map Used (Set.toAscList (reachableNames function))
  InvalidExpression -> []
 where
  fromField (Located _ field) = case fieldInitValue field of
    Just value -> fromExpression value
    Nothing -> [Used (locatedValue (fieldInitName field))]
  fromArm (Located _ arm) =
    [Scoped (matched (armPattern arm) <> foldMap fromExpression (armGuard arm)
      <> fromExpression (armBody arm))]

matched :: Located Pattern -> [Binder]
matched = map Matched . patternNames
