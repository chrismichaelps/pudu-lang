{-| @Type.Interface.Derived — which traits the types of a program derive -}
module Pudu.Type.Interface.Derived (derivedTraits) where

import Data.List (unsnoc)
import Data.List.NonEmpty (NonEmpty (..))
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (isJust)
import Data.Set (Set)
import qualified Data.Set as Set
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Frontend.Syntax.Tree (Declaration (..), Impl (..), TypeSyntax (..))
import Pudu.Source (spanOrigin)
import Pudu.Type.Interface (TypeInterface, interfaceDeclarations)
import Pudu.Type.Value (NominalId (..), canonicalNominal)

{-| A generated implementation carries the request it came from and names its
    trait and target in full, wherever the strategy is declared. -}
derivedTraits :: [TypeInterface] -> Map NominalId (Set ModuleName)
derivedTraits interfaces = Map.fromListWith Set.union
  [ (target, Set.singleton home)
  | value <- interfaces
  , Located at (ImplDeclaration implementation) <- interfaceDeclarations value
  , isJust (spanOrigin at)
  , Just target <- [named (implTarget implementation)]
  , Just NominalId{nominalModule = Just home} <- [named (implTrait implementation)]
  ]
 where
  named (Located _ syntax) = case syntax of
    NamedType (ModuleName (first :| rest)) _
      | Just (owner, name) <- unsnoc (first : rest), root : path <- owner ->
          Just (canonicalNominal (ModuleName (root :| path)) name)
    _ -> Nothing
