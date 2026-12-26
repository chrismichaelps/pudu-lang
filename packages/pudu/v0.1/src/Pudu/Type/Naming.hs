{-| @Type.Naming.Module — names the unsolved variables of the types shown together -}
module Pudu.Type.Naming (tidyVariables) where

import Data.List (nub)
import qualified Data.Map.Strict as Map
import Pudu.Type.Value (Type (..), TypeVar (..), renderType)

{-| Rename the unsolved variables of types a reader sees together, so the first
    one reads `a`, the next `b`, and a variable in two of them keeps one name.
    A name a declared parameter already has is passed over. -}
tidyVariables :: [Type] -> [Type]
tidyVariables types
  | null variables = types
  | otherwise = map rename types
 where
  leaves = concatMap leavesOf types
  variables = nub [variable | VariableType variable <- leaves]
  taken = [name | RigidType name <- leaves]
  free = [variable | variable <- map (VariableType . TypeVar) [0 ..], renderType variable `notElem` taken]
  names = Map.fromList (zip variables free)
  rename value = case value of
    VariableType variable -> Map.findWithDefault value variable names
    NominalType owner arguments -> NominalType owner (map rename arguments)
    TupleTypeValue members -> TupleTypeValue (map rename members)
    FunctionTypeRequiring asynchronous inputs required result ->
      FunctionTypeRequiring asynchronous (map rename inputs) required (rename result)
    ReferenceTypeValue mutable target -> ReferenceTypeValue mutable (rename target)
    AppliedType head' arguments -> AppliedType (rename head') (map rename arguments)
    RestrictedType capabilities inner -> RestrictedType capabilities (rename inner)
    _ -> value

{-| The variables and declared parameters of a type, in the order it is read. -}
leavesOf :: Type -> [Type]
leavesOf value = case value of
  NominalType _ arguments -> concatMap leavesOf arguments
  TupleTypeValue members -> concatMap leavesOf members
  FunctionTypeRequiring _ inputs _ result -> concatMap leavesOf (inputs <> [result])
  ReferenceTypeValue _ target -> leavesOf target
  AppliedType head' arguments -> concatMap leavesOf (head' : arguments)
  RestrictedType _ inner -> leavesOf inner
  VariableType _ -> [value]
  RigidType _ -> [value]
  _ -> []
