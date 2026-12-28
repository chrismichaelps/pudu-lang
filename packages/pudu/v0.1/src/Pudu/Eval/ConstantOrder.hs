{-| @Eval.ConstantOrder — the order a module's constants are worked out in.

    A constant is worked out after the constants its initializer reaches, by
    name or through the functions and methods it names. Names are collected
    generously, so an order may respect a dependency that is not there. A group
    whose members reach each other keeps the order it was written in, and a
    constant that truly needs itself is refused when it is read. -}
module Pudu.Eval.ConstantOrder (initializationOrder) where

import Data.Graph (flattenSCC, stronglyConnCompR)
import Data.List (sortOn)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Eval.Capture (expressionNames, reachableNames)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Declaration (..), Expression, Function (..), Impl (..))

{-| The constants of a module still to be worked out, in the order to do it.
    `known` names those that already have a value. -}
initializationOrder :: Set Text -> [Located Declaration] -> [(Text, Located Expression)]
initializationOrder known declarations
  | not (any namesLater (zip pending (drop 1 (scanr (Set.insert . fst) Set.empty pending)))) = pending
  | otherwise = concatMap written (stronglyConnCompR nodes)
 where
  pending =
    [ (name, value)
    | Located _ (BindingDeclaration _ _ (Located _ name) _ value _) <- declarations
    , Set.notMember name known
    ]
  constants = Set.fromList (map fst pending)
  reached = Map.fromList [(name, constants `Set.intersection` through callables (expressionNames value)) | (name, value) <- pending]
  callables = callableNames declarations
  namesLater ((name, _), later) =
    not (Set.disjoint later (Map.findWithDefault Set.empty name reached))
  nodes =
    [ ((position, value), name, Set.toList (Map.findWithDefault Set.empty name reached))
    | (position, (name, value)) <- zip [0 :: Int ..] pending
    ]
  written group =
    [(name, value) | ((_, value), name, _) <- sortOn placeOf (flattenSCC group)]
  placeOf ((position, _), _, _) = position

{-| What each function and method of a module names, by the name it is called by. -}
callableNames :: [Located Declaration] -> Map Text (Set Text)
callableNames declarations =
  Map.fromListWith (<>)
    [ (locatedValue (functionName function), reachableNames function)
    | Located _ declaration <- declarations
    , function <- functionsOf declaration
    ]
 where
  functionsOf declaration = case declaration of
    FunctionDeclaration function -> [function]
    ImplDeclaration value -> map locatedValue (implFunctions value)
    _ -> []

{-| Names, and all that the callables among them name in turn. -}
through :: Map Text (Set Text) -> Set Text -> Set Text
through callables = go Set.empty . Set.toList
 where
  go seen names = case names of
    [] -> seen
    name : rest
      | Set.member name seen -> go seen rest
      | otherwise -> go (Set.insert name seen) (foldMap Set.toList (Map.lookup name callables) <> rest)
