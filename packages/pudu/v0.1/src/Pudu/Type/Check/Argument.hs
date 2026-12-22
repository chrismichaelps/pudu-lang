{-| @Type.Check.Argument — checks a call's arguments, giving function literals the input types the callee declares. -}
module Pudu.Type.Check.Argument
  ( checkArguments
  ) where

import Control.Monad (foldM)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (isNothing)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Expression (..), Function (..), Parameter (..))
import Pudu.Source (Span)
import Pudu.Type.Env (Checker)
import Pudu.Type.Unify (zonk)
import Pudu.Type.Value (Type (..), TypeVar (..))

{-| The types of a call's arguments, in the order they are written.

    A function literal with an unwritten parameter type is checked after the
    other arguments, with the callee's input types as hints for its own
    parameters. What the other arguments show about those types is kept apart:
    nothing is unified before the call itself is. -}
checkArguments
  :: ((Int, Located Expression) -> Checker Type)
  -> ([Type] -> Span -> Function -> Checker Type)
  -> Type
  -> [Located Expression]
  -> Checker [Type]
checkArguments check checkLiteral calleeType arguments
  | null literals = mapM check positioned
  | otherwise = do
      plain <- foldM (visit (const check)) (Map.empty, Map.empty) others
      Map.elems . fst <$> foldM (visit checkGiven) plain literals
 where
  positioned = zip [0 ..] arguments
  literals = filter (openLiteral . snd) positioned
  others = filter (not . openLiteral . snd) positioned
  inputs = Map.fromList (zip [0 ..] (calleeInputs calleeType))
  visit how (found, shown) argument@(index, _) = do
    actual <- how shown argument
    input <- traverse zonk (Map.lookup index inputs)
    held <- zonk actual
    pure (Map.insert index actual found, maybe shown (\wanted -> showing shown wanted held) input)
  checkGiven shown argument@(index, Located at expression) = case expression of
    LambdaExpression value -> do
      given <- traverse zonk (Map.lookup index inputs)
      checkLiteral (maybe [] (map (withShown shown) . calleeInputs) given) at value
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

{-| What the arguments checked so far show about the callee's open types, by
    the number of each. -}
type Shown = Map Int Type

{-| Add what one argument shows of its input type. The first argument to show a
    type decides, and a disagreement is left for the call to report. -}
showing :: Shown -> Type -> Type -> Shown
showing shown wanted actual = case (wanted, actual) of
  (_, NeverType) -> shown
  (_, ErrorType) -> shown
  (VariableType (TypeVar identity), _) -> Map.insertWith (\_ first -> first) identity actual shown
  (NominalType left lefts, NominalType right rights)
    | left == right -> each lefts rights
  (AppliedType left lefts, AppliedType right rights)
    | length lefts == length rights -> each (left : lefts) (right : rights)
  (TupleTypeValue lefts, TupleTypeValue rights) -> each lefts rights
  (ReferenceTypeValue left inner, ReferenceTypeValue right held)
    | left == right -> showing shown inner held
  (FunctionTypeValue _ lefts left, FunctionTypeValue _ rights right) ->
    each (lefts <> [left]) (rights <> [right])
  _ -> shown
 where
  each lefts rights = foldl' (\known (left, right) -> showing known left right) shown (zip lefts rights)

withShown :: Shown -> Type -> Type
withShown shown typeValue = case typeValue of
  VariableType (TypeVar identity) -> Map.findWithDefault typeValue identity shown
  NominalType name arguments -> NominalType name (map continue arguments)
  AppliedType applied arguments -> AppliedType (continue applied) (map continue arguments)
  TupleTypeValue members -> TupleTypeValue (map continue members)
  FunctionTypeRequiring asynchronous inputs required result ->
    FunctionTypeRequiring asynchronous (map continue inputs) required (continue result)
  ReferenceTypeValue exclusive target -> ReferenceTypeValue exclusive (continue target)
  RestrictedType capabilities inner -> RestrictedType capabilities (continue inner)
  _ -> typeValue
 where
  continue = withShown shown
