{-| @Program.Syntax.Rewrite — rebuilds a tree by one step at each node.

    A pass that replaces expressions states what it does to one expression and
    asks for the children of every other. Each syntax form is named here once,
    without a default case, so a form added to the tree does not compile until
    its children are stated.

    What a form binds is stated here as well, and reaches exactly the parts the
    binding covers: the value of a `let` is outside the name it introduces. -}
module Pudu.Frontend.Syntax.Rewrite
  ( Rewriter (..)
  , rewriteChildren
  , rewriteDeclaration
  , rewriteFunction
  , rewriteFunctionBody
  , traverseLocated
  ) where

import Data.Text (Text)
import Pudu.Frontend.Syntax.Located (Located (..), locatedValue)
import Pudu.Frontend.Syntax.Pattern (patternBindings)
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , ComptimeFor (..)
  , Declaration (..)
  , Derive (..)
  , Expression (..)
  , FieldInit (..)
  , Function (..)
  , FunctionBody (..)
  , Impl (..)
  , MatchArm (..)
  , Parameter (..)
  , Pattern
  , Statement (..)
  , Trait (..)
  , TypeSyntax
  )

{-| What a pass does to each part. `onExpression` meets every expression and
    calls `rewriteChildren` to go inside one; `onFunction` meets every
    function, a lambda included; `under` answers the step for what the named
    bindings cover. -}
data Rewriter f = Rewriter
  { onExpression :: Located Expression -> f (Located Expression)
  , onType :: Located TypeSyntax -> f (Located TypeSyntax)
  , onPattern :: Located Pattern -> f (Located Pattern)
  , onFunction :: Function -> f Function
  , under :: [Text] -> Rewriter f
  }

rewriteDeclaration :: Applicative f => Rewriter f -> Located Declaration -> f (Located Declaration)
rewriteDeclaration rewriter located@(Located at declaration) = case declaration of
  BindingDeclaration visibility kind name annotation value attributes ->
    (\annotation' value' -> Located at (BindingDeclaration visibility kind name annotation' value' attributes))
      <$> traverse (onType rewriter) annotation <*> onExpression rewriter value
  FunctionDeclaration function -> Located at . FunctionDeclaration <$> onFunction rewriter function
  TraitDeclaration trait ->
    (\members -> Located at (TraitDeclaration trait{traitMembers = members})) <$> functions (traitMembers trait)
  ImplDeclaration value ->
    (\members -> Located at (ImplDeclaration value{implFunctions = members})) <$> functions (implFunctions value)
  DeriveDeclaration value ->
    (\members -> Located at (DeriveDeclaration value{deriveFunctions = members})) <$> functions (deriveFunctions value)
  TypeDeclaration _ -> pure located
  DeriveImplDeclaration _ -> pure located
  MacroDeclaration _ -> pure located
  ForeignDeclaration {} -> pure located
  AttributeDeclaration {} -> pure located
  TemplateDeclaration _ -> pure located
  InvalidDeclaration -> pure located
 where
  functions = traverse (traverseLocated (onFunction rewriter))

{-| A function's parameter types and defaults, its result, then its body. A
    default reads the parameters before it. -}
rewriteFunction :: Applicative f => Rewriter f -> Function -> f Function
rewriteFunction rewriter function =
  (\parameters result body -> function{functionParameters = parameters, functionReturn = result, functionBody = body})
    <$> sequenceUnder parameterNames (traverseLocated . parameter) rewriter (functionParameters function)
    <*> traverse (onType rewriter) (functionReturn function)
    <*> traverse (rewriteFunctionBody (under rewriter (concatMap parameterNames (functionParameters function))))
      (functionBody function)
 where
  parameterNames (Located _ value) = [locatedValue (parameterName value)]
  parameter inner value =
    (\written initial -> value{parameterType = written, parameterDefault = initial})
      <$> traverse (onType inner) (parameterType value)
      <*> traverse (onExpression inner) (parameterDefault value)

{-| Rewrite each item under the names the items before it bind. -}
sequenceUnder :: Applicative f => (a -> [Text]) -> (Rewriter f -> a -> f a) -> Rewriter f -> [a] -> f [a]
sequenceUnder _ _ _ [] = pure []
sequenceUnder names step rewriter (item : rest) =
  (:) <$> step rewriter item <*> sequenceUnder names step (under rewriter (names item)) rest

rewriteFunctionBody :: Applicative f => Rewriter f -> Located FunctionBody -> f (Located FunctionBody)
rewriteFunctionBody rewriter = traverseLocated $ \body -> case body of
  BlockBody block -> BlockBody <$> rewriteBlock rewriter block
  ExpressionBody expression -> ExpressionBody <$> onExpression rewriter expression

rewriteBlock :: Applicative f => Rewriter f -> Located Block -> f (Located Block)
rewriteBlock rewriter = traverseLocated $ \block ->
  Block <$> sequenceUnder statementNames (traverseLocated . rewriteStatement) rewriter (blockStatements block)
    <*> traverse (onExpression (under rewriter (concatMap statementNames (blockStatements block)))) (blockResult block)

{-| The names a statement binds for the rest of its block. -}
statementNames :: Located Statement -> [Text]
statementNames (Located _ statement) = case statement of
  DeclarationStatement (Located _ (BindingDeclaration _ _ name _ _ _)) -> [locatedValue name]
  LetElseStatement pattern' _ _ -> patternNames pattern'
  LetPatternStatement _ pattern' _ _ -> patternNames pattern'
  _ -> []

patternNames :: Located Pattern -> [Text]
patternNames = map locatedValue . patternBindings

rewriteStatement :: Applicative f => Rewriter f -> Statement -> f Statement
rewriteStatement rewriter statement = case statement of
  DeclarationStatement declaration -> DeclarationStatement <$> rewriteDeclaration rewriter declaration
  ExpressionStatement value -> ExpressionStatement <$> expression value
  ReturnStatement value -> ReturnStatement <$> traverse expression value
  BreakStatement label value -> BreakStatement label <$> traverse expression value
  ContinueStatement _ -> pure statement
  LetElseStatement pattern' subject fallback ->
    LetElseStatement <$> onPattern rewriter pattern' <*> expression subject <*> rewriteBlock rewriter fallback
  LetPatternStatement kind pattern' annotation subject ->
    LetPatternStatement kind <$> onPattern rewriter pattern' <*> traverse (onType rewriter) annotation <*> expression subject
  InvalidStatement -> pure statement
 where
  expression = onExpression rewriter

{-| Rewrite what an expression directly holds, in source order, and keep the
    expression's own form and span. -}
rewriteChildren :: Applicative f => Rewriter f -> Located Expression -> f (Located Expression)
rewriteChildren rewriter = traverseLocated $ \value -> case value of
  LiteralExpression _ -> pure value
  NameExpression _ -> pure value
  UnaryExpression operator operand -> UnaryExpression operator <$> expression operand
  BinaryExpression left operator right ->
    (\left' right' -> BinaryExpression left' operator right') <$> expression left <*> expression right
  CallExpression callee arguments -> CallExpression <$> expression callee <*> expressions arguments
  MemberExpression target member -> (\target' -> MemberExpression target' member) <$> expression target
  IndexExpression target index -> IndexExpression <$> expression target <*> expression index
  MultiIndexExpression target indices -> MultiIndexExpression <$> expression target <*> expressions indices
  RangeExpression lower inclusive upper ->
    (\lower' upper' -> RangeExpression lower' inclusive upper') <$> traverse expression lower <*> traverse expression upper
  TryExpression operand -> TryExpression <$> expression operand
  AwaitExpression operand -> AwaitExpression <$> expression operand
  TupleExpression members -> TupleExpression <$> expressions members
  ArrayExpression members -> ArrayExpression <$> expressions members
  SetExpression members -> SetExpression <$> expressions members
  UnsafeExpression capabilities body -> UnsafeExpression capabilities <$> block body
  MacroCall name arguments -> MacroCall name <$> expressions arguments
  ScopeExpression body -> ScopeExpression <$> block body
  LambdaExpression function -> LambdaExpression <$> onFunction rewriter function
  TypeApplication operand arguments -> TypeApplication <$> expression operand <*> traverse (onType rewriter) arguments
  RecordExpression path fields -> RecordExpression path <$> traverse field fields
  RecordUpdateExpression path source fields ->
    RecordUpdateExpression path <$> expression source <*> traverse field fields
  BlockExpression body -> BlockExpression <$> block body
  IfExpression condition yes no -> IfExpression <$> expression condition <*> block yes <*> traverse expression no
  IfLetExpression pattern' subject yes no ->
    IfLetExpression <$> matched pattern' <*> expression subject <*> within (patternNames pattern') yes <*> traverse expression no
  MatchExpression subject arms -> MatchExpression <$> expression subject <*> traverse (traverseLocated arm) arms
  WhileExpression label condition body -> WhileExpression label <$> expression condition <*> block body
  WhileLetExpression label pattern' subject body ->
    WhileLetExpression label <$> matched pattern' <*> expression subject <*> within (patternNames pattern') body
  LoopExpression label body -> LoopExpression label <$> block body
  ForExpression label pattern' values body ->
    ForExpression label <$> matched pattern' <*> expression values <*> within (patternNames pattern') body
  ComptimeForExpression loop ->
    (\source body -> ComptimeForExpression loop{comptimeForSource = source, comptimeForBody = body})
      <$> expression (comptimeForSource loop) <*> within [locatedValue (comptimeForElement loop)] (comptimeForBody loop)
  InvalidExpression -> pure value
 where
  expression = onExpression rewriter
  expressions = traverse expression
  matched = onPattern rewriter
  block = rewriteBlock rewriter
  within = rewriteBlock . under rewriter
  field = traverseLocated $ \written ->
    (\value -> written{fieldInitValue = value}) <$> traverse expression (fieldInitValue written)
  arm written =
    (\pattern' guard body -> written{armPattern = pattern', armGuard = guard, armBody = body})
      <$> matched (armPattern written)
      <*> traverse (onExpression covered) (armGuard written)
      <*> onExpression covered (armBody written)
   where
    covered = under rewriter (patternNames (armPattern written))

traverseLocated :: Functor f => (a -> f b) -> Located a -> f (Located b)
traverseLocated step (Located at value) = Located at <$> step value
