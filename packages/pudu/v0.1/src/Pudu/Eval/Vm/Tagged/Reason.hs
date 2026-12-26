{-| @Eval.Vm.Tagged.Reason — Layer 0: syntactic scans of a region. Which outer
    names it reads, which names it assigns, and, when the VM declines it, the
    first construct that explains why. The scans run before planning and never
    evaluate anything. -}
module Pudu.Eval.Vm.Tagged.Reason
  ( aliasedNames
  , assignedNames
  , expressionAssigns
  , convertName
  , convertedTo
  , fallbackReason
  , patternBinders
  , readsOf
  , rootName
  , readsOfBlock
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import Data.Maybe (isJust, listToMaybe, mapMaybe)
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..), Declaration (..), Expression (..), FieldInit (..), FieldPattern (..), MatchArm (..)
  , Pattern (..), Statement (..), TypeSyntax (..) )
import Pudu.FloatKernel (FloatKernel (KernelFma), floatKernelName, floatKernels)
import Pudu.IntegerLiteral (IntegerKind, integerKindOf)
import Pudu.NumericMethod (NumericMethod (..), numericMethodName)

readsOf :: Located Expression -> Set Text
readsOf (Located _ expression) = case expression of
  NameExpression (name :| []) -> Set.singleton name
  UnaryExpression _ operand -> readsOf operand
  TryExpression value -> readsOf value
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
    LetPatternStatement _ pattern _ rhs ->
      (acc <> Set.difference (readsOf rhs) bound, patternBinders pattern <> bound)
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

-- | What a walk collects from each assignment and from each binding's value.
data Visit m = Visit
  { onAssign :: Located Expression -> Text -> Located Expression -> m
  , onBinding :: Located Expression -> m
  }

-- | Every name the block assigns, as a whole, by field, or by index, at any depth.
assignedNames :: Located Block -> Set Text
assignedNames = walkBlock assigning

-- | Every name the expression assigns, at any depth of its subexpressions.
expressionAssigns :: Located Expression -> Set Text
expressionAssigns = walkExpression assigning

assigning :: Visit (Set Text)
assigning = Visit (\target _ _ -> foldMap Set.singleton (rootName target)) (const Set.empty)

{-| The pairs a block may make share storage, as (holder, source): a whole
    assignment of a name, field or element to a name, and a binding that
    copies a whole name, which holds itself. The caller keeps the pairs whose
    holder is an aggregate; across a loop's back edge either side can be
    written after the other was read. -}
aliasedNames :: Located Block -> Set (Text, Text)
aliasedNames = walkBlock (Visit sharedByAssign sharedByBinding)
 where
  sharedByAssign target operator right
    | operator == "=", Located _ (NameExpression (holder :| [])) <- target, Just source <- rootName right =
        Set.singleton (holder, source)
    | otherwise = Set.empty
  sharedByBinding (Located _ (NameExpression (source :| []))) = Set.singleton (source, source)
  sharedByBinding _ = Set.empty

walkBlock :: Monoid m => Visit m -> Located Block -> m
walkBlock visit (Located _ block) =
  foldMap statement (blockStatements block) <> foldMap (walkExpression visit) (blockResult block)
 where
  statement (Located _ stmt) = case stmt of
    ExpressionStatement expression -> walkExpression visit expression
    ReturnStatement (Just expression) -> walkExpression visit expression
    DeclarationStatement (Located _ (BindingDeclaration _ _ _ _ rhs _)) -> onBinding visit rhs <> walkExpression visit rhs
    LetPatternStatement _ _ _ rhs -> onBinding visit rhs <> walkExpression visit rhs
    _ -> mempty

walkExpression :: Monoid m => Visit m -> Located Expression -> m
walkExpression visit (Located _ expression) = case expression of
  BinaryExpression target operator@"=" right -> onAssign visit target operator right <> go right
  BinaryExpression left _ right -> go left <> go right
  UnaryExpression _ operand -> go operand
  TryExpression value -> go value
  CallExpression callee arguments -> foldMap go (callee : arguments)
  MemberExpression target _ -> go target
  IndexExpression target index -> go target <> go index
  MultiIndexExpression target indices -> foldMap go (target : indices)
  TupleExpression items -> foldMap go items
  ArrayExpression items -> foldMap go items
  RecordExpression _ fields -> foldMap (foldMap go . fieldInitValue . locatedValue) fields
  BlockExpression inner -> block inner
  IfExpression condition thenBlock elseBranch -> go condition <> block thenBlock <> foldMap go elseBranch
  IfLetExpression _ scrutinee inner elseBranch -> go scrutinee <> block inner <> foldMap go elseBranch
  MatchExpression scrutinee arms ->
    go scrutinee <> foldMap (\(Located _ arm) -> foldMap go (armGuard arm) <> go (armBody arm)) arms
  WhileExpression _ condition body -> go condition <> block body
  LoopExpression _ body -> block body
  WhileLetExpression _ _ subject body -> go subject <> block body
  ForExpression _ _ iterated body -> go iterated <> block body
  RangeExpression low _ high -> foldMap go low <> foldMap go high
  _ -> mempty
 where
  go = walkExpression visit
  block = walkBlock visit

rootName :: Located Expression -> Maybe Text
rootName (Located _ expression) = case expression of
  NameExpression (name :| []) -> Just name
  MemberExpression target _ -> rootName target
  IndexExpression target _ -> rootName target
  _ -> Nothing

-- | The kind a callee written `convertInteger[T]` converts to.
convertedTo :: Expression -> Maybe IntegerKind
convertedTo callee = case callee of
  TypeApplication (Located _ (NameExpression name)) [Located _ (NamedType (ModuleName (target :| [])) [])]
    | name == convertName :| [] -> integerKindOf target
  _ -> Nothing

-- | The name the built-in conversion is bound to.
convertName :: Text
convertName = "convertInteger"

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
    ReturnStatement answer -> answer >>= expressionReason
    BreakStatement (Just _) _ -> Just "labelled break"
    BreakStatement _ (Just _) -> Just "break with a value"
    ContinueStatement (Just _) -> Just "labelled continue"
    BreakStatement Nothing Nothing -> Nothing
    ContinueStatement Nothing -> Nothing
    _ -> Just "a statement form the VM does not lower"

expressionReason :: Located Expression -> Maybe Text
expressionReason (Located _ expression) = case expression of
  CallExpression (Located _ (NameExpression (name :| []))) arguments
    | name `Set.notMember` loweredNames -> firstOf arguments `orElse` Just ("call to " <> name)
    | otherwise -> firstOf arguments
  CallExpression (Located _ (MemberExpression target (Located _ method))) arguments ->
    case firstOf (target : arguments) of
      Just inner -> Just inner
      Nothing
        | method `elem` loweredMethods -> Nothing
        | otherwise -> Just ("method " <> method)
  CallExpression (Located _ (RecordExpression _ [])) arguments -> firstOf arguments
  CallExpression (Located _ callee) arguments
    | isJust (convertedTo callee) -> firstOf arguments
    | otherwise -> Just "call through a computed callee"
  MacroCall (Located _ name) _ -> Just ("macro " <> name <> "!")
  LambdaExpression _ -> Just "closure"
  TryExpression value -> expressionReason value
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
  loweredNames = Set.fromList (["Some", "charFromCode"] <> map floatKernelName (filter (/= KernelFma) floatKernels))
  loweredNumbers = map numericMethodName (filter (`notElem` [IntPow, IntToTextRadix, FloatToTextFixed]) [minBound .. maxBound])
  loweredMethods = loweredNumbers <> ["length", "isEmpty", "at", "first", "last", "size", "get", "containsKey", "insert", "remove", "push", "pop", "set", "toInt", "code"] :: [Text]

orElse :: Maybe a -> Maybe a -> Maybe a
orElse first second = maybe second Just first
