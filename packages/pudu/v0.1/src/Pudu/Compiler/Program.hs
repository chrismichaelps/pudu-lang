{-| @Program.Compiler.Program.Module — compiles a filesystem module graph -}
module Pudu.Compiler.Program
  ( ProgramResult (..)
  , compileProgram
  , compileProgramCached
  , compileBundledProgram
  , compileProgramSource
  , compileProgramSourceOver
  , programDependencies
  , programFolded
  , programIntegerKinds
  , programDocs
  , rootCompileResult
  , sourceRootFor
  , modulePath
  ) where

import Control.Monad (foldM)
import Control.Exception (IOException, try)
import Data.Graph (SCC, flattenSCC, stronglyConnComp)
import Data.List (isSuffixOf, sort)
import Data.List.NonEmpty (toList)
import Data.Maybe (fromMaybe)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding
import qualified Data.Text.IO as TextIO
import Pudu.Compiler
  ( CompileContext (..)
  , CompileResult (..)
  , FrontendResult (..)
  , compileFrontendWith
  , compileFrontendWithDependencies
  , runFrontend
  , rejectFrontend
  )
import Pudu.Compiler.Cache
  ( ProductCache
  , disabledCache
  , interfaceKey
  , sourceWords
  , pruneProducts
  , sourceFingerprint
  )
import Pudu.Compiler.Product (ProductUse (..), checkedFor, frontendFor, publishProduct)
import Pudu.Compiler.Constants (foldingInputs)
import Pudu.Compiler.Reach (Unit (..), observedKeys)
import Pudu.Compiler.Library
  ( ResolutionContext
  , isStandardModule
  , newResolutionContext
  , isolatedResolutionContext
  , resolutionDiagnostics
  , resolutionSearchRoots
  , resolutionTriedRoots
  )
import Pudu.Doc (DocIndex, buildIndexFrom)
import Pudu.Frontend.Expand (expandModule)
import Pudu.Frontend.Expand.Hygiene
  ( declarationScope
  , dependencyImport
  , dependencyQualifier
  , hygienicTemplate
  , hygienicTypeDecl
  , templateDependencies
  , typeDeclDependencies
  )
import Pudu.Frontend.Expand.Template
  ( collectExportedTypes
  , expandTemplatesWithImports
  , hasPendingTemplateWork
  )
import Pudu.Lifecycle.Ledger (explainRemoved)
import Pudu.Lifecycle.Settings (LifecycleSettings, lifecycleSettingsFor, noSettings)
import Pudu.Derive.Graph (elaborateGraph)
import Pudu.Eval.Frozen (Frozen)
import Pudu.Diagnostic
  ( Diagnostic
  , Severity (Error)
  , diagnostic
  , mkDiagnosticCode
  , sortDiagnostics
  , hasErrors
  , withHelp
  )
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText, moduleQualifier)
import Pudu.Frontend.Syntax.Tree (Import (..), Module (..), Template, TypeDeclarationValue)
import Pudu.Semantic.Interface (exportIndex)
import Pudu.Source (Source, SourceName (..), Span, emptySpan, newSource, sourceName)
import Pudu.Type.Interface (interfaceSkeleton)
import Pudu.Type.Interface.Graph (emptyInterfaceGraph, prepareInterfaces)
import System.FilePath
  ( (</>)
  , dropExtension
  , joinPath
  , normalise
  , splitDirectories
  , takeDirectory
  )

data ProgramResult = ProgramResult
  { programRoot :: !(Maybe ModuleName)
  , programModules :: !(Map ModuleName CompileResult)
  , programSources :: ![Source]
  {-| Every module the walk reached, by the name it was reached under.

      `programSources` answers what was read; this answers what each one is
      called, which is what anything reassembling the program somewhere else
      needs — a module's canonical path is derived from its name, so the name
      is the only part of a file's location that has to travel with it. -}
  , programNamedSources :: !(Map ModuleName Source)
  , programOrder :: ![ModuleName]
  , programDiagnostics :: ![Diagnostic]
  {-| Built only when something needs it: a run whose every module was
      reused never prepares the interfaces it had no module to check. -}
  , programContext :: ~CompileContext
  }
{-| Every documented name in the program, in dependency order.

    Ordering by `programOrder` rather than by module name means a search over a
    whole program lists a dependency's answer before the module that uses it,
    which is the order a reader follows a definition in. -}
programDocs :: ProgramResult -> DocIndex
programDocs result =
  foldMap forModule (programOrder result)
 where
  forModule name = case Map.lookup name (programModules result) of
    Nothing -> mempty
    Just compiled -> fromMaybe mempty (compileDocs compiled)

{-| The program's dependencies, in the order they must be linked.

    The root is excluded: it is the module being evaluated, not one of its
    dependencies, and linking it twice would run its constants twice. A module
    that failed to compile is excluded too — there is nothing to link — and the
    diagnostics already say why. -}
programDependencies :: ProgramResult -> [(Text.Text, Module)]
programDependencies result =
  [ (moduleNameText name, parsed)
  | name <- programOrder result
  , Just name /= programRoot result
  , Just compiled <- [Map.lookup name (programModules result)]
  , Just parsed <- [compileModule compiled]
  ]

{-| What inference settled on for every integer literal in the program, its
    dependencies included.

    Spans carry the source they came from, so one table serves every module and
    two files holding a literal at the same offsets cannot be confused. -}
programIntegerKinds :: ProgramResult -> Map.Map Span Text.Text
programIntegerKinds result =
  Map.unions [compileIntegerKinds compiled | compiled <- Map.elems (programModules result)]

{-| The constants folding computed for every module, by module path: what
    linking binds instead of evaluating the initializers again. -}
programFolded :: ProgramResult -> Map.Map Text.Text (Map.Map Text.Text Frozen)
programFolded result =
  Map.fromList
    [ (moduleNameText name, compileFolded compiled)
    | (name, compiled) <- Map.toList (programModules result)
    ]

rootCompileResult :: ProgramResult -> Maybe CompileResult
rootCompileResult result = programRoot result >>= (`Map.lookup` programModules result)
compileProgram :: FilePath -> IO ProgramResult
compileProgram = compileProgramWith AnalysisProducts disabledCache newResolutionContext
{-| Compile a program, reusing what an earlier run stored for modules that have
    not changed.

    Only what running and reporting need comes back from a stored module: its
    tree and what its integer literals became. Its tokens, resolution, types,
    and documentation are not kept, so tooling that reads those compiles with
    `compileProgram`. -}
compileProgramCached :: ProductCache -> FilePath -> IO ProgramResult
compileProgramCached cache = compileProgramWith ExecutionProducts cache newResolutionContext

{-| Resolve a complete bundle without consulting or changing the caller's environment. -}
compileBundledProgram :: ProductCache -> FilePath -> IO ProgramResult
compileBundledProgram cache = compileProgramWith ExecutionProducts cache (pure . isolatedResolutionContext)

compileProgramWith :: ProductUse -> ProductCache -> (FilePath -> IO ResolutionContext) -> FilePath -> IO ProgramResult
compileProgramWith products cache resolve rootPath = do
  rootRead <- readSource rootPath
  case rootRead of
    Left _ -> do
      source <- newSource (SourceName (Text.pack rootPath)) Text.empty
      pure (ProgramResult Nothing Map.empty [source] Map.empty [] (rootReadFailure rootPath source)
        (CompileContext (exportIndex Map.empty) emptyInterfaceGraph True noSettings))
    Right rootSource -> do
      rootFrontend <- frontendFor products cache rootSource
      case frontendModule rootFrontend of
        Nothing ->
          pure
            (ProgramResult Nothing Map.empty [rootSource] Map.empty [] (frontendDiagnostics rootFrontend) (CompileContext (exportIndex Map.empty) emptyInterfaceGraph True noSettings))
        Just rootModule -> do
          let rootName = locatedValue (moduleName rootModule)
              (sourceRoot, rootMismatch) = deriveSourceRoot rootPath rootModule
          if rootMismatch
            then do
              let mismatch = rootPathMismatch rootPath (moduleName rootModule)
                  emptyContext = CompileContext (exportIndex Map.empty) emptyInterfaceGraph True noSettings
              compiled <- compileFrontendWith emptyContext rootFrontend
              pure
                (ProgramResult (Just rootName) (Map.singleton rootName (publishProduct products compiled))
                  [rootSource] (Map.singleton rootName rootSource) [rootName]
                  (sortDiagnostics (frontendDiagnostics rootFrontend <> mismatch)) emptyContext)
            else do
              resolution <- resolve sourceRoot
              discoverFrom products cache Map.empty resolution rootSource rootFrontend rootModule

{-| Compile a program whose root is already in memory.

    The interactive session's buffer is not a file, but its imports are still
    ordinary imports and must reach the same modules on disk that a compiled
    program's would. Without this the session resolved an import loosely enough
    to type-check and then had nothing to link, so `Std.Math.factorial` was a
    name the checker knew and the evaluator did not.

    The source root is given rather than derived, because there is no path to
    derive it from. -}
compileProgramSource :: FilePath -> Source -> IO ProgramResult
compileProgramSource = compileProgramSourceOver Map.empty

{-| `compileProgramSource` with some modules' text given rather than read: a
    path in `overlay` is read from there before the disk, and a path absent
    from it from the disk as always.

    An editor holds edits the disk has not seen, in the module being written
    and in the modules it imports. Compiling the importer against the disk
    would answer with declarations the reader has already changed. Paths are
    compared after `normalise`, the form module paths are built in. -}
compileProgramSourceOver :: Map FilePath Text.Text -> FilePath -> Source -> IO ProgramResult
compileProgramSourceOver overlay sourceRoot rootSource = do
  let rootFrontend = runFrontend rootSource
  case frontendModule rootFrontend of
    Nothing ->
      pure
        ( ProgramResult Nothing Map.empty [rootSource] Map.empty []
            (frontendDiagnostics rootFrontend)
            (CompileContext (exportIndex Map.empty) emptyInterfaceGraph True noSettings)
        )
    Just rootModule -> do
      resolution <- newResolutionContext sourceRoot
      discoverFrom AnalysisProducts disabledCache overlay resolution rootSource rootFrontend rootModule

{-| Walk a root module's imports and compile everything the walk reaches. -}
discoverFrom :: ProductUse -> ProductCache -> Map FilePath Text.Text -> ResolutionContext -> Source -> FrontendResult -> Module -> IO ProgramResult
discoverFrom products cache overlay resolution rootSource rootSourceFrontend rootModule = do
  let rootName = locatedValue (moduleName rootModule)
  discovered <- discover products cache overlay resolution
    (Map.singleton rootName rootSourceFrontend)
    (Map.singleton rootName rootSource)
    Set.empty
    (resolutionDiagnostics resolution)
    (importsOf rootModule)
  settings <- lifecycleSettingsFor (Text.unpack (unSourceName (sourceName rootSource)))
  finish products cache settings rootName discovered

data Discovery = Discovery
  { discoveredFrontends :: !(Map ModuleName FrontendResult)
  , discoveredSources :: !(Map ModuleName Source)
  , discoveredDiagnostics :: ![Diagnostic]
  }

discover
  :: ProductUse
  -> ProductCache
  -> Map FilePath Text.Text
  -> ResolutionContext
  -> Map ModuleName FrontendResult
  -> Map ModuleName Source
  -> Set.Set ModuleName
  -> [Diagnostic]
  -> [(Located Import, ModuleName)]
  -> IO Discovery
discover products cache overlay resolution frontends sources failed diagnostics pending = case pending of
  [] -> pure (Discovery frontends sources diagnostics)
  (locatedImport, requested) : rest
    | Map.member requested frontends ->
        discover products cache overlay resolution frontends sources failed diagnostics rest
    | Set.member requested failed ->
        discover products cache overlay resolution frontends sources failed
          (diagnostics <> missingModule requested (resolutionTriedRoots resolution requested) locatedImport)
          rest
    | otherwise -> do
        let roots = resolutionSearchRoots resolution requested
        loaded <- readFirstFrom overlay [modulePath root requested | root <- roots]
        case loaded of
          Left _ ->
            discover products cache overlay resolution frontends sources (Set.insert requested failed)
              ( diagnostics
                  <> missingModule requested (resolutionTriedRoots resolution requested) locatedImport
              )
              rest
          Right source -> do
            frontend <- frontendFor products cache source
            case frontendModule frontend of
              Nothing ->
                discover products cache overlay resolution
                  (Map.insert requested frontend frontends)
                  (Map.insert requested source sources)
                  failed
                  diagnostics rest
              Just parsed ->
                let actual = locatedValue (moduleName parsed)
                 in if actual /= requested
                      then discover products cache overlay resolution
                        (Map.insert requested frontend{frontendModule = Nothing} frontends)
                        (Map.insert requested source sources)
                        failed
                        (diagnostics <> pathMismatch requested (moduleName parsed)) rest
                      else discover products cache overlay resolution
                        (Map.insert requested frontend frontends)
                        (Map.insert requested source sources)
                        failed
                        diagnostics (importsOf parsed <> rest)

finish :: ProductUse -> ProductCache -> LifecycleSettings -> ModuleName -> Discovery -> IO ProgramResult
finish products cache settings rootName Discovery{discoveredFrontends, discoveredSources, discoveredDiagnostics} = do
  let declared = Map.mapMaybe frontendModule discoveredFrontends
      ownTypes = Map.map collectExportedTypes declared
      scopes =
        Map.mapWithKey
          (\name modVal ->
            declarationScope
              (Map.keysSet (Map.findWithDefault Map.empty name ownTypes) <> foldMap (Map.keysSet . frontendTemplates) (Map.lookup name discoveredFrontends))
              modVal)
          declared
      exportedTemplates =
        Map.mapWithKey
          (\name frontend -> maybe id (Map.map . hygienicTemplate) (Map.lookup name scopes) (frontendTemplates frontend))
          discoveredFrontends
      exportedTypes =
        Map.mapWithKey
          (\name _ -> maybe id (Map.map . hygienicTypeDecl) (Map.lookup name scopes) (Map.findWithDefault Map.empty name ownTypes))
          discoveredFrontends
      exportedRefinements =
        Map.mapWithKey
          (\name frontend -> Set.filter (`Map.member` Map.findWithDefault Map.empty name ownTypes) (frontendRefinements frontend))
          discoveredFrontends
      expandedFrontends = expandImportedTemplates exportedTemplates exportedTypes exportedRefinements discoveredFrontends
      originalModules = Map.mapMaybe frontendModule expandedFrontends
      (validModules, deriveErrors) = elaborateGraph originalModules
      interfaces = prepareInterfaces (Map.map interfaceSkeleton validModules)
      context = CompileContext (exportIndex validModules) interfaces True settings
      order = dependencyOrder validModules
      pending =
        [ (name, frontend{frontendModule = Map.lookup name validModules})
        | name <- order
        , Just frontend <- [Map.lookup name expandedFrontends]
        ]
      preliminary = discoveredDiagnostics <>
        concatMap frontendDiagnostics
          [frontend | frontend <- Map.elems expandedFrontends,
            Nothing <- [frontendModule frontend]]
  {-| Rejected frontend findings must not keep the discovery token table alive
      after its admitted entries have been consumed. -}
  length preliminary `seq` pure ()
  {-| Modules compile in dependency order, one at a time, because compiling a
      module folds its constants and folding runs the evaluator. -}
  units <- sequence $ Map.intersectionWith
    (\source (authored, expanded) -> do
      held <- sourceWords cache source
      interface <- interfaceKey cache source
      pure (Unit authored expanded held interface (sourceFingerprint source)))
    discoveredSources (Map.intersectionWith (,) originalModules validModules)
  let keys = observedKeys (Encoding.encodeUtf8 (Text.pack (show settings))) units
      compileOne compiled (name, frontend) = do
        let (folded, kinds, modules) = foldingInputs validModules order name compiled
            compile = compileFrontendWithDependencies folded kinds modules context frontend
        result <- case Map.lookup name discoveredSources of
          Nothing -> publishProduct products <$> compile
          Just source -> checkedFor products cache (Map.findWithDefault "" name keys) source frontend compile
        let documented = case (products, Map.lookup name originalModules, compileDocs result) of
              (AnalysisProducts, Just authored, Just _) -> result
                { compileDocs = Just (buildIndexFrom (frontendTokens frontend)
                    (compileSchemes result) (fst (expandModule authored))) }
              _ -> result
        pure (Map.insert name documented compiled)
  compiled <- if any hasErrors (Map.elems deriveErrors)
    then pure (Map.mapWithKey (\name frontend -> publishProduct products
      (rejectFrontend frontend (Map.findWithDefault [] name deriveErrors))) discoveredFrontends)
    else foldM compileOne Map.empty pending
  pruneProducts cache
  diagnostics <- sortDiagnostics <$> explainRemoved (Map.lookup rootName discoveredSources) originalModules discoveredSources
    (preliminary <> concatMap compileDiagnostics (Map.elems compiled))
  pure
    ( ProgramResult (Just rootName) compiled
        (Map.elems discoveredSources)
        discoveredSources
        order diagnostics context
    )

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

dependencyOrder :: Map ModuleName Module -> [ModuleName]
dependencyOrder modules =
  concatMap ordered (stronglyConnComp nodes)
 where
  nodes =
    [ (name, name, [dependency | (_, dependency) <- importsOf value, Map.member dependency modules])
    | (name, value) <- Map.toList modules
    ]
  ordered :: SCC ModuleName -> [ModuleName]
  ordered = sort . flattenSCC

importsOf :: Module -> [(Located Import, ModuleName)]
importsOf value =
  [ (located, locatedValue (importModule imported))
  | located@(Located _ imported) <- moduleImports value
  ]

deriveSourceRoot :: FilePath -> Module -> (FilePath, Bool)
deriveSourceRoot rootPath value = sourceRootFor rootPath (locatedValue (moduleName value))

{-| The source root of a program whose entry file at `path` declares `name`:
    the path with the module's segments taken off its end, so `src/App/Main.pudu`
    declaring `App.Main` is rooted at `src`. When the path does not end in the
    name, the file's own directory, and `True` to say they disagree.

    Every tool that compiles a file-backed program asks this, so an import
    resolves to the same file in the editor as on the command line. -}
sourceRootFor :: FilePath -> ModuleName -> (FilePath, Bool)
sourceRootFor path name =
  let pathParts = splitDirectories (dropExtension (normalise path))
      nameParts = map Text.unpack (toList (moduleNameSegments name))
      agrees = nameParts `isSuffixOf` pathParts
      kept = take (length pathParts - length nameParts) pathParts
   in (if agrees then joinPath kept else takeDirectory path, not agrees)

modulePath :: FilePath -> ModuleName -> FilePath
modulePath sourceRoot name =
  normalise (sourceRoot </> joinPath (map Text.unpack (toList (moduleNameSegments name))) <> ".pudu")

{-| Read the first path that exists, keeping the last failure so a module that
    is nowhere is reported against the search rather than against one guess. -}
{-| `readFirst`, taking a path's text from `overlay` when it holds it. The
    paths are still tried in order, so an overlaid module never shadows one an
    earlier root holds. -}
readFirstFrom :: Map FilePath Text.Text -> [FilePath] -> IO (Either IOException Source)
readFirstFrom overlay paths
  | Map.null overlay = readFirst paths
  | otherwise = case paths of
      [] -> readFirst []
      path : rest -> case Map.lookup (normalise path) overlay of
        Just text -> Right <$> newSource (SourceName (Text.pack path)) text
        Nothing -> do
          loaded <- readSource path
          case (loaded, rest) of
            (Left _, _ : _) -> readFirstFrom overlay rest
            _ -> pure loaded

readFirst :: [FilePath] -> IO (Either IOException Source)
readFirst [] = readSource ""
readFirst [path] = readSource path
readFirst (path : rest) = do
  loaded <- readSource path
  case loaded of
    Right source -> pure (Right source)
    Left _ -> readFirst rest

readSource :: FilePath -> IO (Either IOException Source)
readSource path = do
  loaded <- try (TextIO.readFile path)
  case loaded of
    Left problem -> pure (Left problem)
    Right contents -> Right <$> newSource (SourceName (Text.pack path)) contents

missingModule :: ModuleName -> [Text.Text] -> Located Import -> [Diagnostic]
missingModule requested roots locatedImport = do
  code <- maybe [] pure (mkDiagnosticCode "E2014")
  value <- maybe [] pure
    (diagnostic code Error (locatedSpan locatedImport)
      ("cannot read module " <> moduleNameText requested))
  pure (withHelp helpText value)
 where
  {-| A missing `Std` module is almost always a misspelling of a module that
      exists, not a file the author forgot to write, so the help points at the
      library rather than at their own source root.

      The directories that were searched are named, because when it is not a
      misspelling the only useful question is where the library was looked for
      — and a reader cannot answer that by reading their own program. A
      standard module missing on one machine and present on another is a
      question about paths, and this is the only place that knows them. -}
  helpText
    | isStandardModule requested =
        "check the spelling against the standard library, or set PUDU_LIB if it is"
          <> " installed elsewhere"
          <> searched
    | otherwise = "create the module at its canonical source-root path, or fix the import"
          <> searched

  searched
    | null roots = "; nothing was searched"
    | otherwise = "; looked in " <> Text.intercalate ", " roots

pathMismatch :: ModuleName -> Located ModuleName -> [Diagnostic]
pathMismatch requested actual = do
  code <- maybe [] pure (mkDiagnosticCode "E2015")
  value <- maybe [] pure
    (diagnostic code Error (locatedSpan actual)
      ("module path expects " <> moduleNameText requested
        <> ", but the file declares " <> moduleNameText (locatedValue actual)))
  pure (withHelp "make the module header agree with its canonical path" value)

rootPathMismatch :: FilePath -> Located ModuleName -> [Diagnostic]
rootPathMismatch rootPath actual = do
  code <- maybe [] pure (mkDiagnosticCode "E2015")
  value <- maybe [] pure
    (diagnostic code Error (locatedSpan actual)
      ("module " <> moduleNameText (locatedValue actual)
        <> " does not match source path " <> Text.pack (normalise rootPath)))
  pure (withHelp "rename the file hierarchy or change the module header so their segments agree" value)

rootReadFailure :: FilePath -> Source -> [Diagnostic]
rootReadFailure rootPath source = do
  code <- maybe [] pure (mkDiagnosticCode "E2014")
  value <- maybe [] pure
    (diagnostic code Error (emptySpan source)
      ("cannot read root source " <> Text.pack (normalise rootPath)))
  pure (withHelp "check that the path names a readable Pudu source file" value)
