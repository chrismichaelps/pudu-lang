{-| @Compiler.Reach.Module — what a module's check can observe, as the key it is stored under

    A check reads the modules it imports and the owners of the bare names it
    mentions, and each of those is read under its own imports and names. What
    a check can observe is therefore everything reachable by those two reads,
    and a program that differs anywhere else gives the same result.

    Implementations need no read of their own. A consumer is given those of the
    traits it imports, and the ownership rule places every implementation in
    the module of its trait or of its type: a module nobody reaches can only
    implement an imported trait for a type the consumer cannot name. -}
module Pudu.Compiler.Reach
  ( Unit (..)
  , observedKeys
  ) where

import Data.ByteString (ByteString)
import Data.Graph (flattenSCC, stronglyConnComp)
import qualified Data.IntMap.Strict as IntMap
import Data.IntMap.Strict (IntMap)
import qualified Data.IntSet as IntSet
import Data.IntSet (IntSet)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import qualified Data.Set as Set
import Pudu.Compiler.Cache (graphFingerprint)
import Pudu.Compiler.ComptimeDependencies (readsSource)
import Pudu.Compiler.Vocabulary (Words, foldWords, impliedWords, introducedBy)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameSegments, moduleNameText)
import Pudu.Frontend.Syntax.Tree
  ( Declaration (..)
  , Impl (..)
  , Import (..)
  , Module (..)
  , Trait (..)
  , TypeDeclarationValue (..)
  , TypeSyntax (..)
  )

{-| One module of a program, as its importers and its key see it. -}
data Unit = Unit
  { unitAuthored :: !Module
  {-| The module after templates and derive requests are expanded, which may
      introduce names and imports its text does not hold. -}
  , unitExpanded :: !Module
  {-| The words of its text, or nothing when they are not known, which is read
      as mentioning every name. -}
  , unitWords :: !(Maybe Words)
  , unitInterface :: !ByteString
  , unitSource :: !ByteString
  }

{-| Each module's key: the settings its diagnostics depend on, then the name
    and content of every module its check can observe. A dependency contributes
    its interface, or its whole text when expansion or folding can run it. -}
observedKeys :: ByteString -> Map ModuleName Unit -> Map ModuleName ByteString
observedKeys settings program = Map.fromDistinctAscList
  [(name, keyOf index) | (index, (name, _)) <- numbered]
 where
  numbered = zip [0 ..] (Map.toAscList program)
  units = IntMap.fromDistinctAscList numbered
  indices = Map.fromDistinctAscList [(name, index) | (index, (name, _)) <- numbered]
  everything = IntMap.keysSet units

  keyOf index =
    let sourced = IntMap.findWithDefault IntSet.empty index executed
        content member (name, unit) =
          ( moduleNameText name
          , if IntSet.member member sourced then unitSource unit else unitInterface unit
          )
        observed = IntMap.restrictKeys units (IntMap.findWithDefault everything index reached)
     in graphFingerprint (("", settings) : [content member unit | (member, unit) <- IntMap.toAscList observed])

  imports = IntMap.map importedBy units
  importedBy (_, unit) = IntSet.fromList
    [ index
    | value <- [unitAuthored unit, unitExpanded unit]
    , Located _ imported <- moduleImports value
    , Just index <- [Map.lookup (locatedValue (importModule imported)) indices]
    ]

  owners = IntMap.fromListWith IntSet.union
    [ (word, IntSet.singleton index)
    | (index, (_, unit)) <- numbered
    , word <- introducedBy (unitExpanded unit)
    ]
  namedBy (_, unit) = case unitWords unit of
    Nothing -> everything
    Just held -> foldWords
      (\word found -> maybe found (IntSet.union found) (IntMap.lookup word owners))
      IntSet.empty held
  visibleToAll = IntSet.unions
    (IntSet.fromList [index | (index, (name, unit)) <- numbered, name == indexingModule || not (lawful (unitExpanded unit))]
      : [IntMap.findWithDefault IntSet.empty word owners | word <- impliedWords])

  reads' = IntMap.intersectionWith (\imported unit -> IntSet.unions [imported, namedBy unit, visibleToAll]) imports units
  reached = gathered IntSet.singleton reads'
  importedFrom = gathered IntSet.singleton imports
  executed = gathered
    (\index -> case IntMap.lookup index units of
      Just (_, unit) | readsSource (unitAuthored unit) -> IntMap.findWithDefault IntSet.empty index importedFrom
      _ -> IntSet.empty)
    reads'

{-| For every node, the union of `own` over all it reaches, itself included.
    Nodes that reach each other share one set, so each group is formed once,
    from the groups it leads to. -}
gathered :: (Int -> IntSet) -> IntMap IntSet -> IntMap IntSet
gathered own edges = foldl' settle IntMap.empty groups
 where
  groups = map flattenSCC
    (stronglyConnComp [(node, node, IntSet.toList next) | (node, next) <- IntMap.toList edges])
  settle known members =
    let next = IntSet.unions [IntMap.findWithDefault IntSet.empty member edges | member <- members]
        found = IntSet.unions
          (map own members <> [held | node <- IntSet.toList next, Just held <- [IntMap.lookup node known]])
     in foldl' (\held member -> IntMap.insert member found held) known members

{-| The module whose traits every module sees without importing it, because
    `grid[i]` has a meaning whatever is imported. -}
indexingModule :: ModuleName
indexingModule = ModuleName ("Std" :| ["Index"])

{-| Whether every implementation is of a trait, or for a type, this module
    declares. One that is neither is refused when the module is checked, and
    until then a consumer checked beside it may have been given it. -}
lawful :: Module -> Bool
lawful value = all owned (moduleDeclarations value)
 where
  traits = Set.fromList [locatedValue (traitName held) | Located _ (TraitDeclaration held) <- moduleDeclarations value]
  types = Set.fromList [locatedValue (typeName held) | Located _ (TypeDeclaration held) <- moduleDeclarations value]
  owned (Located _ declaration) = case declaration of
    ImplDeclaration held -> names traits (implTrait held) || names types (implTarget held)
    _ -> True
  names declared (Located _ syntax) = case syntax of
    NamedType path _ | segment :| [] <- moduleNameSegments path -> Set.member segment declared
    _ -> False
