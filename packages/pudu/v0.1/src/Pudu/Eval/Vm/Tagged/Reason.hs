{-| @Eval.Vm.Tagged.Reason — Layer 0: syntactic scans of a region. Which outer
    names it reads, which names it assigns, and, when the VM declines it, the
    first construct that explains why. The scans run before planning and never
    evaluate anything. -}
module Pudu.Eval.Vm.Tagged.Reason
  ( assignedNames
  , expressionAssigns
  , fallbackReason
  , patternBinders
  , readsOf
  , readsOfBlock
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import Data.Maybe (listToMaybe, mapMaybe)
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..), Declaration (..), Expression (..), FieldInit (..), FieldPattern (..), MatchArm (..)
  , Pattern (..), Statement (..) )

readsOf :: Located Expression -> Set Text
readsOf (Located _ expression) = case expression of
  NameExpression (name :| []) -> Set.singleton name
  UnaryExpression _ operand -> readsOf operand
  BinaryExpression left _ right -> readsOf left <> readsOf right
  CallExpression callee arguments ->
    let receiver = case callee of
          Located _ (MemberExpression target _) -> readsOf target
          _ -> Set.empty
     in receiver <> foldMap readsOf arguments
  MemberExpression target _ -> readsOf target
  IndexExpression target index -> readsOf target <> readsOf index
  MultiIndexExpression target indices -> foldMap readsOf (target : indices)
  TupleExpression items -> foldMap readsOf items
  ArrayExpression items -> foldMap readsOf items
  RecordExpression _ fields -> foldMap fieldReads fields
  BlockExpression block -> readsOfBlock block
  IfExpression condition thenBlock elseBranch ->
    readsOf condition <> readsOfBlock thenBlock <> foldMap readsOf elseBranch
  IfLetExpression pattern scrutinee block elseBranch ->
    readsOf scrutinee <> Set.difference (readsOfBlock block) (patternBinders pattern) <> foldMap readsOf elseBranch
  MatchExpression scrutinee arms -> readsOf scrutinee <> foldMap armReads arms
  WhileExpression _ condition body -> readsOf condition <> readsOfBlock body
  LoopExpression _ body -> readsOfBlock body
  WhileLetExpression _ pattern subject body -> readsOf subject <> Set.difference (readsOfBlock body) (patternBinders pattern)
  ForExpression _ binder iterated body ->
    readsOf iterated <> Set.difference (readsOfBlock body) (patternBinders binder)
  RangeExpression low _ high -> foldMap readsOf low <> foldMap readsOf high
  _ -> Set.empty
 where
  fieldReads (Located spanValue field) = case fieldInitValue field of
    Just value -> readsOf value
    Nothing -> readsOf (Located spanValue (NameExpression (locatedValue (fieldInitName field) :| [])))
  armReads (Located _ arm) =
    Set.difference
      (foldMap readsOf (armGuard arm) <> readsOf (armBody arm))
      (patternBinders (armPattern arm))

readsOfBlock :: Located Block -> Set Text
readsOfBlock (Located _ block) =
  let (found, bound) = foldl step (Set.empty, Set.empty) (blockStatements block)
      final = maybe Set.empty (\result -> Set.difference (readsOf result) bound) (blockResult block)
   in found <> final
 where
  step (acc, bound) (Located _ statement) = case statement of
    ExpressionStatement expression -> (acc <> Set.difference (readsOf expression) bound, bound)
    ReturnStatement (Just expression) -> (acc <> Set.difference (readsOf expression) bound, bound)
    DeclarationStatement (Located _ (BindingDeclaration _ _ (Located _ name) _ rhs _)) ->
      (acc <> Set.difference (readsOf rhs) bound, Set.insert name bound)
    _ -> (acc, bound)

-- | Every name a pattern binds.
patternBinders :: Located Pattern -> Set Text
patternBinders (Located _ pattern) = case pattern of
  BindingPattern (Located _ name) -> Set.singleton name
  TuplePattern items -> foldMap patternBinders items
  ConstructorPattern _ items -> foldMap patternBinders items
  AlternativePattern items -> foldMap patternBinders items
  ArrayPattern before _ after -> foldMap patternBinders (before <> after)
  RecordPattern _ fields _ -> foldMap (fieldBinders . locatedValue) fields
  _ -> Set.empty

fieldBinders :: FieldPattern -> Set Text
fieldBinders field = case fieldPatternValue field of
  Just nested -> patternBinders nested
  Nothing -> Set.singleton (locatedValue (fieldPatternName field))

-- | Every name the block assigns, as a whole, by field, or by index, at any depth.
assignedNames :: Located Block -> Set Text
assignedNames (Located _ block) =
  foldMap statementAssigns (blockStatements block) <> foldMap expressionAssigns (blockResult block)
 where
  statementAssigns (Located _ statement) = case statement of
    ExpressionStatement expression -> expressionAssigns expression
    ReturnStatement (Just expression) -> expressionAssigns expression
    DeclarationStatement (Located _ (BindingDeclaration _ _ _ _ rhs _)) -> expressionAssigns rhs
    _ -> Set.empty

-- | Every name the expression assigns, at any depth of its subexpressions.
expressionAssigns :: Located Expression -> Set Text
expressionAssigns (Located _ expression) = case expression of
  BinaryExpression target operator right
    | operator `elem` assignmentOperators -> foldMap Set.singleton (rootName target) <> expressionAssigns right
  BinaryExpression left _ right -> expressionAssigns left <> expressionAssigns right
  UnaryExpression _ operand -> expressionAssigns operand
  CallExpression callee arguments -> foldMap expressionAssigns (callee : arguments)
  MemberExpression target _ -> expressionAssigns target
  IndexExpression target index -> expressionAssigns target <> expressionAssigns index
  MultiIndexExpression target indices -> foldMap expressionAssigns (target : indices)
  TupleExpression items -> foldMap expressionAssigns items
  ArrayExpression items -> foldMap expressionAssigns items
  RecordExpression _ fields -> foldMap (foldMap expressionAssigns . fieldInitValue . locatedValue) fields
  BlockExpression inner -> assignedNames inner
  IfExpression condition thenBlock elseBranch ->
    expressionAssigns condition <> assignedNames thenBlock <> foldMap expressionAssigns elseBranch
  IfLetExpression _ scrutinee inner elseBranch ->
    expressionAssigns scrutinee <> assignedNames inner <> foldMap expressionAssigns elseBranch
  MatchExpression scrutinee arms ->
    expressionAssigns scrutinee
      <> foldMap (\(Located _ arm) -> foldMap expressionAssigns (armGuard arm) <> expressionAssigns (armBody arm)) arms
  WhileExpression _ condition body -> expressionAssigns condition <> assignedNames body
  LoopExpression _ body -> assignedNames body
  WhileLetExpression _ _ subject body -> expressionAssigns subject <> assignedNames body
  ForExpression _ _ iterated body -> expressionAssigns iterated <> assignedNames body
  RangeExpression low _ high -> foldMap expressionAssigns low <> foldMap expressionAssigns high
  _ -> Set.empty
 where
  assignmentOperators = ["=", "+=", "-=", "*=", "/=", "%="] :: [Text]

rootName :: Located Expression -> Maybe Text
rootName (Located _ expression) = case expression of
  NameExpression (name :| []) -> Just name
  MemberExpression target _ -> rootName target
  IndexExpression target _ -> rootName target
  _ -> Nothing

{-| Why a region stays off the VM: the first binding whose value it does not
    carry, else the first construct in the body it does not lower. -}
fallbackReason :: [(Text, Bool)] -> Located Block -> Text
fallbackReason bindings body = case [name | (name, carried) <- bindings, not carried] of
  name : _ -> "binding " <> name <> " holds a value the VM does not carry"
  [] -> maybe "a construct the VM does not lower" id (blockReason body)

blockReason :: Located Block -> Maybe Text
blockReason (Located _ block) =
  listToMaybe (mapMaybe statementReason (blockStatements block) <> mapMaybe expressionReason (maybe [] pure (blockResult block)))
 where
  statementReason (Located _ statement) = case statement of
    ExpressionStatement expression -> expressionReason expression
    DeclarationStatement (Located _ (BindingDeclaration _ _ _ _ rhs _)) -> expressionReason rhs
    ReturnStatement _ -> Just "return from the enclosing function"
    BreakStatement (Just _) _ -> Just "labelled break"
    BreakStatement _ (Just _) -> Just "break with a value"
    ContinueStatement (Just _) -> Just "labelled continue"
    BreakStatement Nothing Nothing -> Nothing
    ContinueStatement Nothing -> Nothing
    _ -> Just "a statement form the VM does not lower"

expressionReason :: Located Expression -> Maybe Text
expressionReason (Located _ expression) = case expression of
  CallExpression (Located _ (NameExpression (name :| []))) arguments
    | name /= "Some" -> firstOf arguments `orElse` Just ("call to " <> name)
    | otherwise -> firstOf arguments
  CallExpression (Located _ (MemberExpression target (Located _ method))) arguments ->
    case firstOf (target : arguments) of
      Just inner -> Just inner
      Nothing
        | method `elem` loweredMethods -> Nothing
        | otherwise -> Just ("method " <> method)
  CallExpression (Located _ (RecordExpression _ [])) arguments -> firstOf arguments
  CallExpression _ _ -> Just "call through a computed callee"
  MacroCall (Located _ name) _ -> Just ("macro " <> name <> "!")
  LambdaExpression _ -> Just "closure"
  TryExpression _ -> Just "the ? operator"
  AwaitExpression _ -> Just "await"
  RecordUpdateExpression {} -> Just "record update"
  SetExpression _ -> Just "set literal"
  UnsafeExpression {} -> Just "unsafe block"
  ScopeExpression _ -> Just "scope block"
  WhileExpression (Just _) _ _ -> Just "labelled loop"
  LoopExpression (Just _) _ -> Just "labelled loop"
  ForExpression (Just _) _ _ _ -> Just "labelled loop"
  WhileLetExpression (Just _) _ _ _ -> Just "labelled loop"
  UnaryExpression _ operand -> expressionReason operand
  BinaryExpression left _ right -> firstOf [left, right]
  MemberExpression target _ -> expressionReason target
  IndexExpression target index -> firstOf [target, index]
  TupleExpression items -> firstOf items
  ArrayExpression items -> firstOf items
  BlockExpression inner -> blockReason inner
  IfExpression condition thenBlock elseBranch ->
    expressionReason condition `orElse` blockReason thenBlock `orElse` (elseBranch >>= expressionReason)
  IfLetExpression _ scrutinee inner elseBranch ->
    expressionReason scrutinee `orElse` blockReason inner `orElse` (elseBranch >>= expressionReason)
  MatchExpression scrutinee arms -> firstOf (scrutinee : map (armBody . locatedValue) arms)
  WhileExpression Nothing condition body -> expressionReason condition `orElse` blockReason body
  LoopExpression Nothing body -> blockReason body
  WhileLetExpression Nothing _ subject body -> expressionReason subject `orElse` blockReason body
  ForExpression Nothing _ iterated body -> expressionReason iterated `orElse` blockReason body
  _ -> Nothing
 where
  firstOf = listToMaybe . mapMaybe expressionReason
  loweredMethods = ["length", "isEmpty", "size", "get", "containsKey", "insert", "remove", "push", "pop", "set"] :: [Text]

orElse :: Maybe a -> Maybe a -> Maybe a
orElse first second = maybe second Just first
