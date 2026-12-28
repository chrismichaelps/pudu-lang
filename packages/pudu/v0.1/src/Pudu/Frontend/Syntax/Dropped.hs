{-| @Program.Syntax.Dropped — writes a value nobody reads as a statement.

    The value of a statement, of a loop body, of an `if` without `else`, and of
    the body of a function declared `-> ()` is dropped. Dropping an `if` or a
    `match` drops each branch, so the branches need not have one type. The
    branches are rewritten to end in statements, which leaves `()` as the type
    of every one and gives the later phases nothing new to know. -}
module Pudu.Frontend.Syntax.Dropped
  ( dropped
  , droppedBody
  , droppedResult
  ) where

import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , Expression (..)
  , FunctionBody (..)
  , MatchArm (..)
  , Statement (..)
  , TypeSyntax (..)
  )

{-| An expression whose value is dropped. Its branches are; it stands where it
    stood. -}
dropped :: Located Expression -> Located Expression
dropped (Located at value) = Located at $ case value of
  IfExpression condition consequent (Just alternative) ->
    IfExpression condition (emptied consequent) (Just (dropped alternative))
  IfLetExpression pattern' subject consequent (Just alternative) ->
    IfLetExpression pattern' subject (emptied consequent) (Just (dropped alternative))
  MatchExpression subject arms -> MatchExpression subject (map arm arms)
  BlockExpression block -> BlockExpression (emptied block)
  _ -> value
 where
  arm (Located armAt held) = Located armAt held{armBody = armResult armAt (armBody held)}
  {-| The block takes the arm's span: types are recorded by span, and the body
      keeps its own. -}
  armResult armAt body
    | isBranching (locatedValue body) || isUnit (locatedValue body) = dropped body
    | otherwise = Located armAt (BlockExpression (Located armAt (Block [statement body] Nothing)))

{-| A block whose value is dropped, with nothing left as its result. -}
emptied :: Located Block -> Located Block
emptied held@(Located at block) = case blockResult block of
  Just result | not (isUnit (locatedValue result)) ->
    Located at (Block (blockStatements block <> [statement (dropped result)]) Nothing)
  _ -> held

{-| A block whose value the construct around it already drops. -}
droppedResult :: Located Block -> Located Block
droppedResult = fmap (\block -> block{blockResult = dropped <$> blockResult block})

{-| The body of a function. One declared `-> ()` drops what a call, a
    conditional or a match at its end answers; any other expression there is
    left to disagree with the declared type. -}
droppedBody :: Maybe (Located TypeSyntax) -> Located FunctionBody -> Located FunctionBody
droppedBody declared held@(Located at body) = case (locatedValue <$> declared, body) of
  (Just UnitType, BlockBody block)
    | Just result <- blockResult (locatedValue block), drops (locatedValue result) ->
        Located at (BlockBody (emptied block))
  (Just UnitType, ExpressionBody value)
    | drops (locatedValue value) -> Located at (BlockBody (emptied (Located at (Block [] (Just value)))))
  _ -> held
 where
  drops value = isBranching value || case value of
    CallExpression _ _ -> True
    AwaitExpression _ -> True
    _ -> False

statement :: Located Expression -> Located Statement
statement held = Located (locatedSpan held) (ExpressionStatement held)

{-| The forms whose value is one of their branches'. -}
isBranching :: Expression -> Bool
isBranching value = case value of
  IfExpression {} -> True
  IfLetExpression {} -> True
  MatchExpression {} -> True
  BlockExpression {} -> True
  _ -> False

isUnit :: Expression -> Bool
isUnit value = case value of
  TupleExpression [] -> True
  InvalidExpression -> True
  _ -> False
