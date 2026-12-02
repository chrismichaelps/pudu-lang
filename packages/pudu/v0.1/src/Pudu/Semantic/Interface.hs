{-| @Semantic.Interface.Module — projects module exports for import resolution -}
module Pudu.Semantic.Interface
  ( ExportIndex
  , ExportedName (..)
  , ImportedVariant (..)
  , ImportBinding (..)
  , ModuleExports
  , emptyExportIndex
  , exportIndex
  , exportsOf
  , importBindings
  , isolatedImportBindings
  , moduleExportKeys
  , moduleExports
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Pudu.Diagnostic
  ( Diagnostic
  , Severity (Error)
  , diagnostic
  , mkDiagnosticCode
  , withHelp
  )
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName, moduleNameText, moduleQualifier)
import Pudu.Frontend.Syntax.Tree
  ( Declaration (..)
  , Foreign (..)
  , ForeignFunction (..)
  , Function (..)
  , Import (..)
  , Module (..)
  , Trait (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , Variant (..)
  , Visibility (..)
  , foreignCallbackNames
  , foreignValueNames
  )
import Pudu.Semantic.Symbol (Namespace (..))
import Pudu.Source (Span)

data ExportedName = ExportedName
  { exportedModule :: !ModuleName
  , exportedNamespace :: !Namespace
  , exportedName :: !Text
  , exportedSpan :: !Span
  }
  deriving stock (Eq, Show)

data ImportedVariant = ImportedVariant
  { variantDeclarations :: ![Span]
  , variantTypeHead :: !Bool
  }
  deriving stock (Eq, Show)

data ImportBinding = ImportBinding
  { bindingNamespace :: !Namespace
  , bindingName :: !Text
  , bindingSpan :: !Span
  , bindingModuleQualifier :: !Bool
  , bindingVariants :: !(Map [Text] ImportedVariant)
  }
  deriving stock (Eq, Show)

data ModuleExports = ModuleExports (Map (Namespace, Text) ExportedName) (Map Text [Span])
  deriving stock (Eq, Show)

newtype ExportIndex = ExportIndex (Map ModuleName ModuleExports)
  deriving stock (Eq, Show)

emptyExportIndex :: ExportIndex
emptyExportIndex = ExportIndex Map.empty

exportIndex :: Map ModuleName Module -> ExportIndex
exportIndex modules = ExportIndex (Map.map moduleExports modules)

{-| Everything a module the index holds exports, in namespace and name order;
    nothing for a module it does not hold. -}
exportsOf :: ExportIndex -> ModuleName -> [ExportedName]
exportsOf (ExportIndex modules) owner = case Map.lookup owner modules of
  Just (ModuleExports exported _) -> Map.elems exported
  Nothing -> []

{-| What a module exports, by namespace and name alone. -}
moduleExportKeys :: ModuleExports -> [(Namespace, Text)]
moduleExportKeys (ModuleExports exported _) = Map.keys exported

moduleExports :: Module -> ModuleExports
moduleExports moduleValue =
  ModuleExports
    (Map.fromList (concatMap (declarationExports owner) (moduleDeclarations moduleValue)))
    (Map.mapMaybe multiple variantPool)
 where
  owner = locatedValue (moduleName moduleValue)
  variantPool = Map.fromListWith Map.union
    [ (locatedValue name, Map.singleton (locatedValue (typeName declaration)) (locatedSpan name))
    | Located _ (TypeDeclaration declaration) <- moduleDeclarations moduleValue
    , typeVisibility declaration == Exported
    , Located _ (SumDefinition variants) <- [typeDefinition declaration]
    , Located _ variant <- variants
    , let name = variantName variant
    ]
  multiple candidates
    | Map.size candidates > 1 = Just (Map.elems candidates)
    | otherwise = Nothing

declarationExports :: ModuleName -> Located Declaration -> [((Namespace, Text), ExportedName)]
declarationExports owner (Located _ declaration) = case declaration of
  BindingDeclaration Exported _ name _ _ _ -> one ValueSpace name
  FunctionDeclaration value
    | functionVisibility value == Exported -> one ValueSpace (functionName value)
  TypeDeclaration value
    | typeVisibility value == Exported ->
        one TypeSpace (typeName value) <> variantExports owner (typeDefinition value)
  TraitDeclaration value
    | traitVisibility value == Exported -> one TypeSpace (traitName value)
  ForeignDeclaration value
    | foreignVisibility value == Exported ->
        concatMap (one TypeSpace) (foreignTypes value <> foreignCallbackNames value)
          <> concatMap (one ValueSpace) (foreignValueNames value)
          <> concatMap (one ValueSpace . foreignName . locatedValue) (foreignFunctions value)
  _ -> []
 where
  one namespace name =
    let value = ExportedName owner namespace (locatedValue name) (locatedSpan name)
     in [((namespace, locatedValue name), value)]

variantExports
  :: ModuleName -> Located TypeDefinition -> [((Namespace, Text), ExportedName)]
variantExports owner (Located _ definition) = case definition of
  SumDefinition variants -> map exportVariant variants
  _ -> []
 where
  exportVariant (Located _ variant) =
    let name = variantName variant
        value = ExportedName owner ValueSpace (locatedValue name) (locatedSpan name)
     in ((ValueSpace, locatedValue name), value)

importBindings :: ExportIndex -> Located Import -> ([ImportBinding], [Diagnostic])
importBindings (ExportIndex modules) (Located importSpan value) =
  case Map.lookup importedModule modules of
    Nothing -> (opaqueBindings False value qualifier importSpan, [])
    Just exports -> case importItems value of
      [] -> (map (withCandidates exports) (qualifierBindings True qualifier importSpan), [])
      items -> foldMap (selectedBindings importedModule exports) items
 where
  importedModule = locatedValue (importModule value)
  qualifier = maybe (moduleQualifier importedModule) locatedValue (importAlias value)

withCandidates :: ModuleExports -> ImportBinding -> ImportBinding
withCandidates (ModuleExports names candidates) binding
  | bindingNamespace binding == ValueSpace =
      binding{bindingVariants = Map.fromList
        [([name], ImportedVariant locations (Map.member (TypeSpace, name) names))
        | (name, locations) <- Map.toList candidates]}
  | otherwise = binding

isolatedImportBindings :: Located Import -> [ImportBinding]
isolatedImportBindings (Located at value) =
  opaqueBindings True value qualifier qualifierSpan
 where
  qualifier = maybe (moduleQualifier (locatedValue (importModule value))) locatedValue (importAlias value)
  qualifierSpan = maybe at locatedSpan (importAlias value)

selectedBindings
  :: ModuleName -> ModuleExports -> Located Text -> ([ImportBinding], [Diagnostic])
selectedBindings owner (ModuleExports exports candidates) item =
  case matches of
    [] -> ([], maybe [] pure (notExported owner item))
    _ -> (map toBinding matches, [])
 where
  matches =
    [ found
    | namespace <- [ValueSpace, TypeSpace]
    , Just found <- [Map.lookup (namespace, locatedValue item) exports]
    ]
  toBinding found =
    ImportBinding (exportedNamespace found) (locatedValue item) (locatedSpan item) False
      (if exportedNamespace found == ValueSpace
        then maybe Map.empty (\locations -> Map.singleton [] (ImportedVariant locations False))
          (Map.lookup (locatedValue item) candidates)
        else Map.empty)

qualifierBindings :: Bool -> Text -> Span -> [ImportBinding]
qualifierBindings known name spanValue =
  [ ImportBinding ValueSpace name spanValue known Map.empty
  , ImportBinding TypeSpace name spanValue known Map.empty
  ]

opaqueBindings :: Bool -> Import -> Text -> Span -> [ImportBinding]
opaqueBindings known value qualifier spanValue = case importItems value of
  [] -> qualifierBindings known qualifier spanValue
  items ->
    [ ImportBinding namespace (locatedValue item) (locatedSpan item) False Map.empty
    | item <- items
    , namespace <- [ValueSpace, TypeSpace]
    ]

notExported :: ModuleName -> Located Text -> Maybe Diagnostic
notExported owner item = do
  code <- mkDiagnosticCode "E2013"
  value <- diagnostic code Error (locatedSpan item)
    (locatedValue item <> " is not exported by " <> moduleNameText owner)
  pure (withHelp "export the declaration, or remove it from the import selection" value)

