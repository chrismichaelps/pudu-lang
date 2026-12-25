{-| @Compiler.Program.Templates — expands the templates and types a module's imports bring in -}
module Pudu.Compiler.Program.Templates
  ( expandImportedTemplates
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import qualified Data.Text as Text
import Pudu.Compiler (FrontendResult (..))
import Pudu.Diagnostic (hasErrors, sortDiagnostics)
import Pudu.Frontend.Expand.Hygiene
  ( dependencyImport
  , dependencyQualifier
  , templateDependencies
  , typeDeclDependencies
  )
import Pudu.Frontend.Expand.Template
  ( expandTemplatesWithImports
  , hasPendingTemplateWork
  )
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleQualifier)
import Pudu.Frontend.Syntax.Tree (Import (..), Module (..), Template, TypeDeclarationValue)

{-| Expand every module of a graph against what its imports export. -}
expandImportedTemplates
  :: Map ModuleName (Map Text.Text Template)
  -> Map ModuleName (Map Text.Text TypeDeclarationValue)
  -> Map ModuleName (Set.Set Text.Text)
  -> Map ModuleName FrontendResult
  -> Map ModuleName FrontendResult
expandImportedTemplates exportedByMod exportedTypesByMod refinementsByMod = Map.map expandOne
 where
  expandOne frontend = case frontendModule frontend of
    Nothing -> frontend
    Just modVal ->
      let (importedMap, importedTypes, cleanedImports) = collectAndFilterImports (moduleImports modVal)
          importedRefined = Set.unions (map refinementsOf (moduleImports modVal))
       in if Map.null importedMap && Set.null importedRefined && not (hasPendingTemplateWork modVal)
            then frontend
            else
              let self = locatedValue (moduleName modVal)
                  deps = Set.delete self (dependencyClosure (foldMap (templateDependencies owners) importedMap <> foldMap (typeDeclDependencies owners) importedTypes))
                  hidden = map (dependencyImport (locatedSpan (moduleName modVal))) (Set.toList deps)
                  cleanedMod = modVal{moduleImports = cleanedImports <> hidden}
                  (expanded, diags) =
                    expandTemplatesWithImports
                      (Map.union importedMap (dependencyEntries exportedByMod deps))
                      (Map.union importedTypes (dependencyEntries exportedTypesByMod deps))
                      importedRefined
                      (frontendRefinements frontend)
                      cleanedMod
                  allDiags = sortDiagnostics (frontendDiagnostics frontend <> diags)
               in frontend
                    { frontendModule = if hasErrors allDiags then Nothing else Just expanded
                    , frontendDiagnostics = allDiags
                    }

  owners = Map.fromList [(dependencyQualifier name, name) | name <- Map.keys exportedByMod]

  -- Every module whose names a received template or type reaches, following
  -- the templates and types those modules export in turn.
  dependencyClosure = go Set.empty . Set.toList
   where
    go seen [] = seen
    go seen (name : rest)
      | Set.member name seen = go seen rest
      | otherwise =
          let reached =
                foldMap (templateDependencies owners) (Map.findWithDefault Map.empty name exportedByMod)
                  <> foldMap (typeDeclDependencies owners) (Map.findWithDefault Map.empty name exportedTypesByMod)
           in go (Set.insert name seen) (Set.toList reached <> rest)

  -- Refinement types an import brings into scope, under the names the
  -- importing module writes them with.
  refinementsOf (Located _ imp) =
    let targetMod = locatedValue (importModule imp)
        exported = Map.findWithDefault Set.empty targetMod refinementsByMod
     in case importItems imp of
          [] ->
            let qual = maybe (moduleQualifier targetMod) locatedValue (importAlias imp)
             in Set.map (\k -> qual <> "." <> k) exported
          items -> Set.intersection exported (Set.fromList (map locatedValue items))

  collectAndFilterImports [] = (Map.empty, Map.empty, [])
  collectAndFilterImports (loc@(Located isp imp) : rest) =
    let (restMap, restTypes, restImps) = collectAndFilterImports rest
        targetMod = locatedValue (importModule imp)
        avail = Map.findWithDefault Map.empty targetMod exportedByMod
        availTypes = Map.findWithDefault Map.empty targetMod exportedTypesByMod
        importedTys = case importItems imp of
          [] ->
            let qual = maybe (moduleQualifier targetMod) locatedValue (importAlias imp)
             in Map.fromList
                  [ (qual <> "." <> k, td)
                  | (k, td) <- Map.toList availTypes
                  ]
          items ->
            Map.fromList
              [ (nm, td)
              | Located _ nm <- items
              , Just td <- [Map.lookup nm availTypes]
              ]
        mergedTypes = Map.union importedTys restTypes
     in if Map.null avail
          then (restMap, mergedTypes, loc : restImps)
          else case importItems imp of
            [] ->
              let qual = maybe (moduleQualifier targetMod) locatedValue (importAlias imp)
                  qualified = Map.mapKeys (\k -> qual <> "." <> k) avail
               in (Map.union qualified restMap, mergedTypes, loc : restImps)
            items ->
              let picked =
                    Map.fromList
                      [ (nm, tmpl)
                      | Located _ nm <- items
                      , Just tmpl <- [Map.lookup nm avail]
                      ]
                  remainingItems = [it | it@(Located _ nm) <- items, not (Map.member nm avail)]
                  updatedImps =
                    if null remainingItems
                      then restImps
                      else Located isp imp{importItems = remainingItems} : restImps
               in (Map.union picked restMap, mergedTypes, updatedImps)

-- A dependency's exported entries under its dependency qualifier.
dependencyEntries :: Map ModuleName (Map Text.Text a) -> Set.Set ModuleName -> Map Text.Text a
dependencyEntries byModule deps =
  Map.fromList
    [ (dependencyQualifier name <> "." <> key, entry)
    | name <- Set.toList deps
    , (key, entry) <- Map.toList (Map.findWithDefault Map.empty name byModule)
    ]
