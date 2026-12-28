{-| @Program.Compiler.Program.Module — compiles a filesystem module graph -}
module Pudu.Compiler.Program
  ( ProgramResult (..)
  , compileProgram
  , compileProgramCached
  , compileBundledProgram
  , compileProgramSource
  , compileProgramSourceOver
  , compileProgramSourceKeeping
  , programDependencies
  , programFolded
  , programIntegerKinds
  , programDocs
  , readSource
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
  , documentedModule
  , rejectFrontend
  )
import Pudu.Compiler.Cache
  ( ProductCache
  , checkedName
  , disabledCache
  , hostedName
  , interfaceKey
  , sourceWords
  , pruneProducts
  , sourceFingerprint
  )
import Pudu.Cache.Persist (Sources (..))
import Pudu.Compiler.Product (ProductPlace (..), ProductUse (..), checkedFor, frontendFor, publishProduct)
import Pudu.Compiler.Program.Kept
  ( KeptProgram (..)
  , keepProgram
  , keptFrontend
  , keptGraph
  , keptResult
  )
import Pudu.Compiler.Program.Templates (Supplied (..), expandImportedTemplates)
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
  ( DeclarationScope
  , declarationScope
  , hygienicFunction
  , hygienicTemplate
  , hygienicTypeDecl
  )
import Pudu.Frontend.Expand.Template (collectExportedTypes, exportedTraits)
import Pudu.Lifecycle.Ledger (explainRemoved)
import Pudu.Lifecycle.Settings (LifecycleSettings, lifecycleSettingsFor, noSettings)
import Pudu.Derive.Graph (Guests (..), elaborateGraph)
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
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText)
import Pudu.Frontend.Syntax.Tree (Declaration (..), Import (..), Module (..), TypeDeclarationValue (..))
import Pudu.Semantic.Interface (exportIndex, moduleExportKeys, moduleExports)
import Pudu.Semantic.Symbol (Namespace (..))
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
  {-| The modules whose checked product is stored, by the name it is stored
      under and the modules its spans also point into. -}
  , programStored :: !(Map ModuleName (Text.Text, [ModuleName]))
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

{-| The context of a program none of whose modules could be linked. -}
unlinkedContext :: CompileContext
unlinkedContext = CompileContext (exportIndex Map.empty) emptyInterfaceGraph True noSettings Nothing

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
      pure (ProgramResult Nothing Map.empty [source] Map.empty [] Map.empty (rootReadFailure rootPath source)
        unlinkedContext)
    Right rootSource -> do
      rootFrontend <- frontendFor products cache rootSource
      case frontendModule rootFrontend of
        Nothing ->
          pure
            (ProgramResult Nothing Map.empty [rootSource] Map.empty [] Map.empty (frontendDiagnostics rootFrontend) unlinkedContext)
        Just rootModule -> do
          let rootName = locatedValue (moduleName rootModule)
              (sourceRoot, rootMismatch) = deriveSourceRoot rootPath rootModule
          if rootMismatch
            then do
              let mismatch = rootPathMismatch rootPath (moduleName rootModule)
                  emptyContext = unlinkedContext
              compiled <- compileFrontendWith emptyContext rootFrontend
              pure
                (ProgramResult (Just rootName) (Map.singleton rootName (publishProduct products compiled))
                  [rootSource] (Map.singleton rootName rootSource) [rootName] Map.empty
                  (sortDiagnostics (frontendDiagnostics rootFrontend <> mismatch)) emptyContext)
            else do
              resolution <- resolve sourceRoot
              fst <$> discoverFrom Nothing Nothing products cache Map.empty resolution rootSource rootFrontend rootModule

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
compileProgramSourceOver overlay sourceRoot rootSource =
  fst <$> compileProgramSourceKeeping Nothing Nothing overlay sourceRoot rootSource

{-| `compileProgramSourceOver` for a root compiled again and again, such as a
    prompt's buffer: modules kept from the last compile are used as they are
    while their text is what it was, and the answer carries what to keep for
    the next one. `rebinds` names the function whose statements may bind a name
    again. -}
compileProgramSourceKeeping
  :: Maybe Text.Text -> Maybe KeptProgram -> Map FilePath Text.Text -> FilePath -> Source -> IO (ProgramResult, Maybe KeptProgram)
compileProgramSourceKeeping rebinds kept overlay sourceRoot rootSource = do
  let rootFrontend = runFrontend rootSource
  case frontendModule rootFrontend of
    Nothing ->
      pure
        ( ProgramResult Nothing Map.empty [rootSource] Map.empty [] Map.empty
            (frontendDiagnostics rootFrontend)
            unlinkedContext
        , kept
        )
    Just rootModule -> do
      resolution <- newResolutionContext sourceRoot
      discoverFrom rebinds kept AnalysisProducts disabledCache overlay resolution rootSource rootFrontend rootModule

{-| Walk a root module's imports and compile everything the walk reaches. -}
discoverFrom
  :: Maybe Text.Text -> Maybe KeptProgram -> ProductUse -> ProductCache -> Map FilePath Text.Text -> ResolutionContext
  -> Source -> FrontendResult -> Module -> IO (ProgramResult, Maybe KeptProgram)
discoverFrom rebinds kept products cache overlay resolution rootSource rootSourceFrontend rootModule = do
  let rootName = locatedValue (moduleName rootModule)
  discovered <- discover kept products cache overlay resolution
    (Map.singleton rootName rootSourceFrontend)
    (Map.singleton rootName rootSource)
    Set.empty
    (resolutionDiagnostics resolution)
    (importsOf rootModule)
  settings <- lifecycleSettingsFor (Text.unpack (unSourceName (sourceName rootSource)))
  finish rebinds kept products cache settings rootName discovered

data Discovery = Discovery
  { discoveredFrontends :: !(Map ModuleName FrontendResult)
  , discoveredSources :: !(Map ModuleName Source)
  , discoveredDiagnostics :: ![Diagnostic]
  }

discover
  :: Maybe KeptProgram
  -> ProductUse
  -> ProductCache
  -> Map FilePath Text.Text
  -> ResolutionContext
  -> Map ModuleName FrontendResult
  -> Map ModuleName Source
  -> Set.Set ModuleName
  -> [Diagnostic]
  -> [(Located Import, ModuleName)]
  -> IO Discovery
discover kept products cache overlay resolution frontends sources failed diagnostics pending = case pending of
  [] -> pure (Discovery frontends sources diagnostics)
  (locatedImport, requested) : rest
    | Map.member requested frontends ->
        discover kept products cache overlay resolution frontends sources failed diagnostics rest
    | Set.member requested failed ->
        discover kept products cache overlay resolution frontends sources failed
          (diagnostics <> missingModule requested (resolutionTriedRoots resolution requested) locatedImport)
          rest
    | otherwise -> do
        let roots = resolutionSearchRoots resolution requested
        loaded <- readFirstFrom overlay [modulePath root requested | root <- roots]
        case loaded of
          Left _ ->
            discover kept products cache overlay resolution frontends sources (Set.insert requested failed)
              ( diagnostics
                  <> missingModule requested (resolutionTriedRoots resolution requested) locatedImport
              )
              rest
          Right found -> do
            (source, frontend) <- case kept >>= keptFrontend requested found of
              Just unchanged -> pure unchanged
              Nothing -> (,) found <$> frontendFor products cache found
            case frontendModule frontend of
              Nothing ->
                discover kept products cache overlay resolution
                  (Map.insert requested frontend frontends)
                  (Map.insert requested source sources)
                  failed
                  diagnostics rest
              Just parsed ->
                let actual = locatedValue (moduleName parsed)
                 in if actual /= requested
                      then discover kept products cache overlay resolution
                        (Map.insert requested frontend{frontendModule = Nothing} frontends)
                        (Map.insert requested source sources)
                        failed
                        (diagnostics <> pathMismatch requested (moduleName parsed)) rest
                      else discover kept products cache overlay resolution
                        (Map.insert requested frontend frontends)
                        (Map.insert requested source sources)
                        failed
                        diagnostics (importsOf parsed <> rest)

{-| Expand, elaborate, and compile what discovery found. When the imported
    modules are the kept ones, only the root goes through each phase. -}
finish
  :: Maybe Text.Text -> Maybe KeptProgram -> ProductUse -> ProductCache -> LifecycleSettings -> ModuleName -> Discovery
  -> IO (ProgramResult, Maybe KeptProgram)
finish rebinds kept products cache settings rootName Discovery{discoveredFrontends, discoveredSources, discoveredDiagnostics} = do
  let reused = kept >>= keptGraph rootName settings discoveredSources
      declared = Map.mapMaybe frontendModule discoveredFrontends
      ownTypes = Map.mapWithKey (\name modVal -> collectExportedTypes
        (moduleDeclarations modVal <> foldMap frontendAuthoredGenerics (Map.lookup name discoveredFrontends))) declared
      scopes = Map.mapWithKey scopeOf declared
      scopeOf name modVal =
        let exported space = Set.fromList [key | (held, key) <- moduleExportKeys (moduleExports modVal), held == space]
            given :: (FrontendResult -> Map Text.Text a) -> Set.Set Text.Text
            given select = foldMap (Map.keysSet . select) (Map.lookup name discoveredFrontends)
         in declarationScope
              (exported TypeSpace <> given frontendTemplates <> foldMap Map.keysSet (Map.lookup name ownTypes))
              (exported ValueSpace <> given frontendShapeFunctions)
              modVal
      supplied name frontend =
        let types = Map.findWithDefault Map.empty name ownTypes
            scoped :: (DeclarationScope -> a -> a) -> Map Text.Text a -> Map Text.Text a
            scoped hygienic = maybe id (Map.map . hygienic) (Map.lookup name scopes)
         in Supplied
              { suppliedTemplates = scoped hygienicTemplate (frontendTemplates frontend)
              , suppliedTypes = scoped hygienicTypeDecl types
              , suppliedFunctions = scoped hygienicFunction (frontendShapeFunctions frontend)
              , suppliedRefinements = Set.filter (`Map.member` types) (frontendRefinements frontend)
              , suppliedTraits = foldMap exportedTraits (frontendModule frontend)
              }
      expandImported = expandImportedTemplates (Map.mapWithKey supplied discoveredFrontends)
      expandedFrontends = case reused of
        Just whole -> Map.union (keptExpanded whole)
          (expandImported (Map.restrictKeys discoveredFrontends (Set.singleton rootName)))
        Nothing -> expandImported discoveredFrontends
      originalModules = Map.mapMaybe frontendModule expandedFrontends
      (validModules, deriveErrors, hosts) = case (reused, Map.lookup rootName originalModules) of
        (Just whole, Just root) | not (implements root) -> (Map.insert rootName root (keptModules whole), Map.empty, Map.empty)
        _ -> elaborateGraph originalModules
      elaboratedRoot = Map.lookup rootName validModules
      standing = fromMaybe Map.empty (keptResult <$> elaboratedRoot <*> pure validModules <*> reused)
      interfaces = prepareInterfaces (Map.map interfaceSkeleton validModules)
      context = CompileContext (exportIndex validModules) interfaces True settings rebinds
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
      {-| A module given another's implementations is not what its text says,
          so it is kept under what it was given as well. -}
      placeOf name source = case Map.lookup name hosts of
        Nothing -> Just (ProductPlace (checkedName key source) (Sources source []), [])
        Just guests ->
          let requesters = Set.toList (guestRequesters guests)
              sources = Sources source [held | Just held <- map (`Map.lookup` discoveredSources) requesters]
              asked = [(moduleNameText requester, Map.findWithDefault "" requester keys) | requester <- requesters]
           in (\stored -> (ProductPlace stored sources, requesters)) <$> hostedName key asked sources (guestDeclarations guests)
       where
        key = Map.findWithDefault "" name keys
      compileOne (compiled, stored) (name, frontend) = do
        let (folded, kinds, modules) = foldingInputs validModules order name compiled
            {-| Only the entry module may bind a name again; what it imports is a file. -}
            own = if name == rootName then context else context{contextRebinds = Nothing}
            compile = compileFrontendWithDependencies folded kinds modules own frontend
            {-| What a session accepts is not what the text alone is checked as,
                so its own module is neither read from the store nor kept there. -}
            place = case contextRebinds own of
              Just _ -> Nothing
              Nothing -> Map.lookup name discoveredSources >>= placeOf name
        (result, kept') <- checkedFor products cache (fst <$> place) compile
        let documented = case (products, Map.lookup name originalModules, compileDocs result) of
              (AnalysisProducts, Just authored, Just _) -> result
                { compileDocs = Just (buildIndexFrom (frontendTokens frontend)
                    (compileSchemes result) (documentedModule frontend (fst (expandModule authored)))) }
              _ -> result
        pure
          ( Map.insert name documented compiled
          , case place of
              Just (held, guests) | kept' -> Map.insert name (Text.pack (placeName held), guests) stored
              _ -> stored
          )
  (compiled, stored) <- if any hasErrors (Map.elems deriveErrors)
    then pure (Map.mapWithKey (\name frontend -> publishProduct products
      (rejectFrontend frontend (Map.findWithDefault [] name deriveErrors))) discoveredFrontends, Map.empty)
    else foldM compileOne (standing, Map.empty) [unit | unit@(name, _) <- pending, Map.notMember name standing]
  pruneProducts cache
  diagnostics <- sortDiagnostics <$> explainRemoved (Map.lookup rootName discoveredSources) originalModules discoveredSources
    (preliminary <> concatMap compileDiagnostics (Map.elems compiled))
  let next = if any hasErrors (Map.elems deriveErrors) then reused else
        elaboratedRoot >>= \root -> keepProgram root KeptProgram
          { keptRoot = rootName
          , keptSettings = settings
          , keptDiscovered = Map.delete rootName (Map.intersectionWith (,) discoveredSources discoveredFrontends)
          , keptExpanded = Map.delete rootName expandedFrontends
          , keptModules = Map.delete rootName validModules
          , keptCompiled = Map.delete rootName compiled
          }
  pure
    ( ProgramResult (Just rootName) compiled
        (Map.elems discoveredSources)
        discoveredSources
        order stored diagnostics context
    , next
    )

{-| Whether a module writes or asks for an implementation. Elaboration judges
    those against every implementation derived in the program. -}
implements :: Module -> Bool
implements value = any writes (moduleDeclarations value)
 where
  writes (Located _ declaration) = case declaration of
    FunctionDeclaration _ -> False
    BindingDeclaration {} -> False
    TemplateDeclaration _ -> False
    TypeDeclaration declared -> not (null (typeDerives declared))
    _ -> True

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
