{-| @Program.Syntax.Walk — every expression a declaration holds, in source
    order, found with an explicit work stack so deep nesting costs no
    recursion depth. -}
module Pudu.Frontend.Syntax.Walk
  ( declarationExpressions
  ) where

import Data.Maybe (mapMaybe, maybeToList)
import Pudu.Frontend.Syntax.Located (Located (..), locatedValue)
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
  , Macro (..)
  , MatchArm (..)
  , Parameter (..)
  , Statement (..)
  , Trait (..)
  )

data Work
  = DeclarationWork !(Located Declaration)
  | FunctionWork !Function
  | StatementWork !(Located Statement)
  | BlockWork !(Located Block)
  | ExpressionWork !(Located Expression)

{-| Each expression the declaration holds, outermost first. -}
declarationExpressions :: Located Declaration -> [Located Expression]
declarationExpressions declaration = walk [DeclarationWork declaration]
 where
  walk pending = case pending of
    [] -> []
    work : remaining -> case work of
      DeclarationWork (Located _ value) -> walk (declarationWork value <> remaining)
      FunctionWork function -> walk (functionWork function <> remaining)
      StatementWork (Located _ statement) -> walk (statementWork statement <> remaining)
      BlockWork (Located _ block) -> walk (blockWork block <> remaining)
      ExpressionWork located@(Located _ expression) -> located : walk (expressionWork expression <> remaining)

declarationWork :: Declaration -> [Work]
declarationWork declaration = case declaration of
  BindingDeclaration _ _ _ _ value _ -> [ExpressionWork value]
  FunctionDeclaration function -> [FunctionWork function]
  TypeDeclaration {} -> []
  TraitDeclaration trait -> map (FunctionWork . locatedValue) (traitMembers trait)
  ImplDeclaration implementation -> map (FunctionWork . locatedValue) (implFunctions implementation)
  {-| Derive members walk like ordinary members: the loop unrolls them, so a
      finding inside one is a finding in every instantiation. A request
      carries no functions. -}
  DeriveDeclaration value -> map (FunctionWork . locatedValue) (deriveFunctions value)
  DeriveImplDeclaration _ -> []
  MacroDeclaration macroValue -> [ExpressionWork (macroBody macroValue)]
  ForeignDeclaration {} -> []
  InvalidDeclaration -> []
  AttributeDeclaration {} -> []

functionWork :: Function -> [Work]
functionWork function =
  mapMaybe (fmap ExpressionWork . parameterDefault . locatedValue) (functionParameters function)
    <> maybeToList (bodyWork <$> functionBody function)
 where
  bodyWork (Located _ body) = case body of
    BlockBody block -> BlockWork block
    ExpressionBody expression -> ExpressionWork expression

blockWork :: Block -> [Work]
blockWork block =
  map StatementWork (blockStatements block)
    <> maybeToList (ExpressionWork <$> blockResult block)

statementWork :: Statement -> [Work]
statementWork statement = case statement of
  DeclarationStatement declaration -> [DeclarationWork declaration]
  ExpressionStatement expression -> [ExpressionWork expression]
  ReturnStatement expression -> maybeToList (ExpressionWork <$> expression)
  BreakStatement _ expression -> maybeToList (ExpressionWork <$> expression)
  ContinueStatement {} -> []
  LetElseStatement _ expression fallback -> [ExpressionWork expression, BlockWork fallback]
  LetPatternStatement _ _ _ expression -> [ExpressionWork expression]
  InvalidStatement -> []

expressionWork :: Expression -> [Work]
expressionWork expression = case expression of
  LiteralExpression {} -> []
  NameExpression {} -> []
  UnaryExpression _ operand -> [ExpressionWork operand]
  BinaryExpression left _ right -> [ExpressionWork left, ExpressionWork right]
  CallExpression callee arguments -> ExpressionWork callee : map ExpressionWork arguments
  MemberExpression receiver _ -> [ExpressionWork receiver]
  IndexExpression receiver index -> [ExpressionWork receiver, ExpressionWork index]
  RangeExpression lower _ upper -> map ExpressionWork (maybeToList lower <> maybeToList upper)
  TryExpression operand -> [ExpressionWork operand]
  AwaitExpression operand -> [ExpressionWork operand]
  TupleExpression members -> map ExpressionWork members
  ArrayExpression members -> map ExpressionWork members
  SetExpression members -> map ExpressionWork members
  UnsafeExpression _ body -> [BlockWork body]
  MacroCall _ arguments -> map ExpressionWork arguments
  ScopeExpression body -> [BlockWork body]
  LambdaExpression function -> [FunctionWork function]
  TypeApplication operand _ -> [ExpressionWork operand]
  RecordExpression _ fields -> fieldWork fields
  RecordUpdateExpression _ original fields -> ExpressionWork original : fieldWork fields
  BlockExpression block -> [BlockWork block]
  IfExpression condition yes no ->
    [ExpressionWork condition, BlockWork yes] <> maybeToList (ExpressionWork <$> no)
  IfLetExpression _ value yes no ->
    [ExpressionWork value, BlockWork yes] <> maybeToList (ExpressionWork <$> no)
  MatchExpression value arms -> ExpressionWork value : concatMap armWork arms
  WhileExpression _ condition body -> [ExpressionWork condition, BlockWork body]
  WhileLetExpression _ _ value body -> [ExpressionWork value, BlockWork body]
  LoopExpression _ body -> [BlockWork body]
  ForExpression _ _ values body -> [ExpressionWork values, BlockWork body]
  ComptimeForExpression loop ->
    [ExpressionWork (comptimeForSource loop), BlockWork (comptimeForBody loop)]
  InvalidExpression -> []

fieldWork :: [Located FieldInit] -> [Work]
fieldWork = mapMaybe (fmap ExpressionWork . fieldInitValue . locatedValue)

armWork :: Located MatchArm -> [Work]
armWork (Located _ arm) =
  maybeToList (ExpressionWork <$> armGuard arm) <> [ExpressionWork (armBody arm)]
