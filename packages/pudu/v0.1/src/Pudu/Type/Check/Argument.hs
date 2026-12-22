{-| @Type.Check.Argument — checks a call's arguments, giving function literals the input types the callee declares. -}
module Pudu.Type.Check.Argument
  ( checkArguments
  ) where

import Control.Monad (foldM, zipWithM_)
import qualified Data.Map.Strict as Map
import Data.Maybe (isNothing)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Expression (..), Function (..), Parameter (..))
import Pudu.Source (Span)
import Pudu.Type.Env (Checker)
import Pudu.Type.Unify (unify, zonk)
import Pudu.Type.Value (Type (..))

{-| The types of a call's arguments, in the order they are written.

    A function literal with an unwritten parameter type is checked after the
    other arguments, with the callee's input types for its own parameters. -}
checkArguments
  :: ((Int, Located Expression) -> Checker Type)
  -> ([Type] -> Span -> Function -> Checker Type)
  -> Type
  -> [Located Expression]
  -> Checker [Type]
checkArguments check checkLiteral calleeType arguments
  | null literals = mapM check positioned
  | otherwise = do
      plain <- foldM (visit check) Map.empty others
      Map.elems <$> foldM (visit checkGiven) plain literals
 where
  positioned = zip [0 ..] arguments
  literals = filter (openLiteral . snd) positioned
  others = filter (not . openLiteral . snd) positioned
  inputs = Map.fromList (zip [0 ..] (calleeInputs calleeType))
  visit how found argument@(index, Located at _) = do
    actual <- how argument
    mapM_ (\input -> learnFrom at input actual) (Map.lookup index inputs)
    pure (Map.insert index actual found)
  checkGiven argument@(index, Located at expression) = case expression of
    LambdaExpression value -> do
      given <- traverse zonk (Map.lookup index inputs)
      checkLiteral (maybe [] calleeInputs given) at value
    _ -> check argument

openLiteral :: Located Expression -> Bool
openLiteral (Located _ expression) = case expression of
  LambdaExpression value -> any (isNothing . parameterType . locatedValue) (functionParameters value)
  _ -> False

calleeInputs :: Type -> [Type]
calleeInputs callee = case callee of
  FunctionTypeValue _ inputs _ -> inputs
  RestrictedType _ inner -> calleeInputs inner
  _ -> []

{-| Fill the open variables of an input type with what an argument shows. A
    disagreement is left for the call itself to report. -}
learnFrom :: Span -> Type -> Type -> Checker ()
learnFrom at input actual = do
  wanted <- zonk input
  shown <- zonk actual
  case (wanted, shown) of
    (_, NeverType) -> pure ()
    (_, ErrorType) -> pure ()
    (VariableType _, _) -> () <$ unify at wanted shown
    (NominalType left lefts, NominalType right rights)
      | left == right -> zipWithM_ (learnFrom at) lefts rights
    (AppliedType left lefts, AppliedType right rights)
      | length lefts == length rights -> learnFrom at left right >> zipWithM_ (learnFrom at) lefts rights
    (TupleTypeValue lefts, TupleTypeValue rights) -> zipWithM_ (learnFrom at) lefts rights
    (ReferenceTypeValue left inner, ReferenceTypeValue right held)
      | left == right -> learnFrom at inner held
    (FunctionTypeValue _ lefts left, FunctionTypeValue _ rights right) ->
      zipWithM_ (learnFrom at) lefts rights >> learnFrom at left right
    _ -> pure ()
