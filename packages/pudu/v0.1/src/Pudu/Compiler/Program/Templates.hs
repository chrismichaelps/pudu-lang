{-| @Compiler.Program.Templates — expands the templates and types a module's imports bring in -}
module Pudu.Compiler.Program.Templates
  ( Supplied (..)
  , expandImportedTemplates
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Compiler (FrontendResult (..))
import Pudu.Diagnostic (hasErrors, sortDiagnostics)
import Pudu.Frontend.Expand.Hygiene
  ( dependencyImport
  , dependencyQualifier
  , functionDependencies
  , templateDependencies
  , typeDeclDependencies
  )
import Pudu.Frontend.Expand.Template
  ( expandTemplatesWithImports
  , hasPendingTemplateWork
  )
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleQualifier)
import Pudu.Frontend.Syntax.Tree (Function, Import (..), Module (..), Template, TypeDeclarationValue (typeTypeParams), shapeBounded)

{-| What a module gives the expansion of the modules that import it, under
    the names it exports. -}
data Supplied = Supplied
  { suppliedTemplates :: !(Map Text Template)
  , suppliedTypes :: !(Map Text TypeDeclarationValue)
  , suppliedFunctions :: !(Map Text Function)
  , suppliedRefinements :: !(Set Text)
  , suppliedTraits :: !(Set Text)
  }

{-| Declarations of several modules, each under a name no other has. -}
instance Semigroup Supplied where
  Supplied templates types functions refinements traits <> Supplied templates' types' functions' refinements' traits' =
    Supplied (templates <> templates') (types <> types') (functions <> functions') (refinements <> refinements') (traits <> traits')

instance Monoid Supplied where
  mempty = Supplied Map.empty Map.empty Map.empty Set.empty Set.empty

-- | Expand every module of a graph against what its imports supply.
expandImportedTemplates :: Map ModuleName Supplied -> Map ModuleName FrontendResult -> Map ModuleName FrontendResult
expandImportedTemplates supplied = Map.map expandOne
 where
  expandOne frontend = case frontendModule frontend of
    Just parsed | needsPass imported parsed -> expandWith frontend parsed imported
     where
      imported = foldMap (importedFrom . locatedValue) (moduleImports parsed)
    _ -> frontend

  needsPass imported parsed =
    not (Map.null (suppliedTemplates imported))
      || not (Map.null (suppliedFunctions imported))
      || any (shapeBounded . typeTypeParams) (suppliedTypes imported)
      || not (Set.null (suppliedRefinements imported))
      || hasPendingTemplateWork parsed

  expandWith frontend parsed imported =
    let self = locatedValue (moduleName parsed)
        reached = Set.delete self (dependencyClosure (dependenciesOf imported))
        hidden = map (dependencyImport (locatedSpan (moduleName parsed))) (Set.toList reached)
        everything = imported{suppliedRefinements = Set.empty} <> foldMap underDependency (Set.toList reached)
        (expanded, found) =
          expandTemplatesWithImports
            (suppliedTraits imported)
            (suppliedTemplates everything)
            (suppliedTypes everything)
            (suppliedFunctions everything)
            (suppliedRefinements imported)
            (frontendRefinements frontend)
            parsed{moduleImports = concatMap withoutExpanded (moduleImports parsed) <> hidden}
        diagnostics = sortDiagnostics (frontendDiagnostics frontend <> found)
     in frontend
          { frontendModule = if hasErrors diagnostics then Nothing else Just expanded
          , frontendDiagnostics = diagnostics
          }

  suppliedBy name = Map.findWithDefault mempty name supplied

  {-| What an import brings into scope, under the names the importing module
      writes it with. -}
  importedFrom imp = case importItems imp of
    [] -> qualifiedBy (maybe (moduleQualifier target) locatedValue (importAlias imp)) (suppliedBy target)
    items -> selecting (Set.fromList (map locatedValue items)) (suppliedBy target)
   where
    target = locatedValue (importModule imp)

  underDependency name = (qualifiedBy (dependencyQualifier name) (suppliedBy name)){suppliedRefinements = Set.empty}

  {-| An import without the items expansion replaces, or no import when it
      named nothing else. -}
  withoutExpanded located@(Located at imp)
    | null (importItems imp) || length kept == length (importItems imp) = [located]
    | null kept = []
    | otherwise = [Located at imp{importItems = kept}]
   where
    kept = filter (not . expandedAway . locatedValue) (importItems imp)
    expandedAway name =
      Map.member name (suppliedTemplates from)
        || Map.member name (suppliedFunctions from)
        || any (shapeBounded . typeTypeParams) (Map.lookup name (suppliedTypes from))
    from = suppliedBy (locatedValue (importModule imp))

  owners = Map.fromList [(dependencyQualifier name, name) | name <- Map.keys supplied]

  dependenciesOf from =
    foldMap (templateDependencies owners) (suppliedTemplates from)
      <> foldMap (typeDeclDependencies owners) (suppliedTypes from)
      <> foldMap (functionDependencies owners) (suppliedFunctions from)

  {-| Every module whose names a received declaration reaches, following what
      those modules supply in turn. -}
  dependencyClosure = go Set.empty . Set.toList
   where
    go seen [] = seen
    go seen (name : rest)
      | Set.member name seen = go seen rest
      | otherwise = go (Set.insert name seen) (Set.toList (dependenciesOf (suppliedBy name)) <> rest)

qualifiedBy :: Text -> Supplied -> Supplied
qualifiedBy qualifier (Supplied templates types functions refinements traits) =
  Supplied (under templates) (under types) (under functions) (Set.map prefixed refinements) (Set.map prefixed traits)
 where
  prefixed name = qualifier <> "." <> name
  under :: Map Text a -> Map Text a
  under = Map.mapKeys prefixed

selecting :: Set Text -> Supplied -> Supplied
selecting names (Supplied templates types functions refinements traits) =
  Supplied (Map.restrictKeys templates names) (Map.restrictKeys types names)
    (Map.restrictKeys functions names) (Set.intersection refinements names) (Set.intersection traits names)
