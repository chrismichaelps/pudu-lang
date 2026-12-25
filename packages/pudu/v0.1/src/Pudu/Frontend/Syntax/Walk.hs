{-| @Program.Syntax.Walk — expressions of a declaration, explicit work stack -}
module Pudu.Frontend.Syntax.Walk
  ( WalkNode (..)
  , declarationExpressions
  , declarationNodes
  , declarationBlocks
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

data WalkNode
  = DeclarationNode !(Located Declaration)
  | FunctionNode !Function
  | BlockNode !(Located Block)
  | ExpressionNode !(Located Expression)

{-| Declarations, functions, blocks and expressions of a declaration,
    outermost first. -}
declarationNodes :: Located Declaration -> [WalkNode]
declarationNodes declaration = walk [DeclarationWork declaration]
 where
  walk pending = case pending of
    [] -> []
    work : remaining -> case work of
      DeclarationWork located@(Located _ value) -> DeclarationNode located : walk (declarationWork value <> remaining)
      FunctionWork function -> FunctionNode function : walk (functionWork function <> remaining)
      StatementWork (Located _ statement) -> walk (statementWork statement <> remaining)
      BlockWork located@(Located _ block) -> BlockNode located : walk (blockWork block <> remaining)
      ExpressionWork located@(Located _ expression) -> ExpressionNode located : walk (expressionWork expression <> remaining)

{-| Expressions of a declaration, outermost first. -}
declarationExpressions :: Located Declaration -> [Located Expression]
declarationExpressions declaration = [expr | ExpressionNode expr <- declarationNodes declaration]

{-| Blocks of a declaration, outermost first. -}
declarationBlocks :: Located Declaration -> [Located Block]
declarationBlocks declaration = [block | BlockNode block <- declarationNodes declaration]

declarationWork :: Declaration -> [Work]
declarationWork declaration = case declaration of
  BindingDeclaration _ _ _ _ value _ -> [ExpressionWork value]
  FunctionDeclaration function -> [FunctionWork function]
  TypeDeclaration {} -> []
  TraitDeclaration trait -> map (FunctionWork . locatedValue) (traitMembers trait)
  ImplDeclaration implementation -> map (FunctionWork . locatedValue) (implFunctions implementation)
  {-| Derive members are walked as functions; a derive request holds none. -}
  DeriveDeclaration value -> map (FunctionWork . locatedValue) (deriveFunctions value)
  DeriveImplDeclaration _ -> []
  MacroDeclaration macroValue -> [ExpressionWork (macroBody macroValue)]
  ForeignDeclaration {} -> []
  InvalidDeclaration -> []
  AttributeDeclaration {} -> []
  TemplateDeclaration {} -> []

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
  MultiIndexExpression receiver indices -> map ExpressionWork (receiver : indices)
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
