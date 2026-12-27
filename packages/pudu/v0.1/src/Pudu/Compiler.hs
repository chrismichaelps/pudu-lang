{-| @Program.Compiler.Module — orchestrates explicit compiler phases -}
module Pudu.Compiler
  ( CompileContext (..)
  , CompileResult (..)
  , FrontendResult (..)
  , compileFrontendWith
  , compileFrontendWithDependencies
  , emptyCompileContext
  , recoveredSyntax
  , documentedModule
  , runCompile
  , runCompileWith
  , runFrontend
  , rejectFrontend
  ) where

import Pudu.Compiler.Literals (resolveLiterals, resolveOwnerSelections)
import Pudu.Diagnostic (Diagnostic, hasErrors, sortDiagnostics)
import Pudu.Frontend.Lexer (LexResult (..), lexSource)
import Pudu.Frontend.Parser (ParseResult (..), parseModule)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (generatedName)
import Pudu.Frontend.Syntax.Tree
  ( Declaration (..)
  , Function (functionName, functionVisibility)
  , Module (..)
  , Template
  , TypeDeclarationValue (typeName)
  , Visibility (Exported)
  )
import Pudu.Frontend.Token (Token)
import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Frozen (Frozen)
import Pudu.Eval.Program (foldModuleWith)
import Pudu.Frontend.Expand (expandModule)
import Pudu.Frontend.Expand.Template (collectExportedTemplates, collectRefinements, collectShapeFunctions, copiedAtUse, expandTemplates)
import Pudu.Semantic
  ( ExportIndex
  , Resolution
  , emptyExportIndex
  , resolveModuleRebinding
  , writableReferences
  )
import Pudu.Doc (DocIndex, buildIndex)
import Pudu.Type (DeclaredShapes, ModuleTypes (..), TypeInfo, checkTypesDetailed)
import Pudu.Type.Value (NominalId, Scheme, Type)
import Pudu.Type.Interface.Graph (ImportTypes (..), InterfaceGraph, emptyInterfaceGraph, importsFor)
import Data.Set (Set)
import qualified Data.Set as Set
import Pudu.Lifecycle.Settings (LifecycleSettings, noSettings)
import Data.Text (Text)
import Pudu.Source (Source, Span)

{-| @Program.Compiler.FrontendResult — exposes valid frontend products -}
data FrontendResult = FrontendResult
  { frontendTokens :: ![Token]
  , frontendModule :: !(Maybe Module)
  , frontendDiagnostics :: ![Diagnostic]
  , frontendTemplates :: !(Map Text Template)
  , frontendRefinements :: !(Set Text)
  -- ^ The refinement types the module declares, as written: importers may
  -- not build the exported ones directly, and the import pass must not let
  -- any of them name a generated shape after the local pass lowered them.
  , frontendAuthoredGenerics :: ![Located Declaration]
  -- ^ The declarations each use of which becomes a copy, as written. Expansion
  -- removes them from the module, and documentation describes them from here.
  , frontendShapeFunctions :: !(Map Text Function)
  -- ^ The exported functions whose type parameter is bounded by a shape, as
  -- written: importers make their own copies of them.
  }
  deriving stock (Eq, Show)

{-| @Program.Compiler.CompileResult — exposes frontend products plus the
    resolution that later phases consume -}
data CompileResult = CompileResult
  { compileTokens :: ![Token]
  , compileModule :: !(Maybe Module)
  {-| The tree tooling reads positions against: the parsed module whenever the
      parser admitted one, even when a later phase rejected it. It is never
      linked or evaluated; `compileModule` alone is the executable product. -}
  , compileSyntax :: !(Maybe Module)
  , compileResolution :: !(Maybe Resolution)
  , compileTypes :: !(Maybe TypeInfo)
  {-| What inference settled on for each integer literal this module wrote.

      A literal written without a suffix is not a platform `Int` merely because
      it was written plainly, and only the checker knows what it became. The
      evaluator reads this to build the literal as the type it is. -}
  , compileIntegerKinds :: ~(Map Span Text)
  , compileDocs :: !(Maybe DocIndex)
  {-| Every module-scope name's type as inference settled it, for tooling that
      indexes a tree other than the one checked: the authored text, before
      derives are elaborated. -}
  , compileSchemes :: ~[(Text, Scheme)]
  , compileDiagnostics :: ![Diagnostic]
  {-| The methods this module's declarations provide, by owner, as the checker
      declared them. Only this module's own: a program's are the union of its
      modules'. -}
  , compileMethods :: ![(NominalId, Text, Scheme, Span)]
  {-| The constants folding computed that are plain data, which linking binds
      instead of evaluating their initializers again. -}
  , compileFolded :: ~(Map Text Frozen)
  {-| The module's records and sums formed with its imports, for native
      lowering; nothing when checking never ran. -}
  , compileShapes :: ~(Maybe DeclaredShapes)
  , compileDynamicWidenings :: ~[(Span, NominalId, Type)]
  }
  deriving stock (Eq, Show)

data CompileContext = CompileContext
  { contextExports :: !ExportIndex
  {-| The program's interfaces, prepared once for every module to check against. -}
  , contextTypes :: !InterfaceGraph
  , contextStrictImports :: !Bool
  {-| Manifest lifecycle settings. -}
  , contextLifecycle :: !LifecycleSettings
  {-| The function whose own statements may bind a name again: a prompt keeps
      every entry as a statement of one function. -}
  , contextRebinds :: !(Maybe Text)
  }
  deriving stock (Eq, Show)

emptyCompileContext :: CompileContext
emptyCompileContext = CompileContext emptyExportIndex emptyInterfaceGraph False noSettings Nothing

{-| Preserve tooling syntax while the graph's earliest failed phase gates execution. -}
rejectFrontend :: FrontendResult -> [Diagnostic] -> CompileResult
rejectFrontend FrontendResult{frontendTokens, frontendModule, frontendDiagnostics} findings =
  CompileResult
    { compileTokens = frontendTokens
    , compileModule = Nothing
    , compileSyntax = frontendModule
    , compileResolution = Nothing
    , compileTypes = Nothing
    , compileIntegerKinds = Map.empty
    , compileDocs = Nothing
    , compileDiagnostics = sortDiagnostics (frontendDiagnostics <> findings)
    , compileMethods = []
    , compileSchemes = []
    , compileFolded = Map.empty
    , compileShapes = Nothing
    , compileDynamicWidenings = []
    }

{-| Run lexing, parsing, name resolution, and type checking in fixed order.

    Each phase runs only on what the previous one admitted, so a defect is
    explained by the earliest phase that can explain it and never a second time
    by a later one. The module is withheld when any error-severity diagnostic
    exists. -}
{-| Compiling runs the evaluator to fold constants, and the evaluator lives in
    `IO` so that a program can reach the world. Folding itself never does: it is
    run with effects denied, so a constant that tried to read a file is refused
    rather than performed while the compiler runs. The `IO` here is a type, not
    a permission. -}
runCompile :: Source -> IO CompileResult
runCompile = runCompileWith emptyCompileContext

runCompileWith :: CompileContext -> Source -> IO CompileResult
runCompileWith context source = compileFrontendWith context (runFrontend source)

compileFrontendWith :: CompileContext -> FrontendResult -> IO CompileResult
compileFrontendWith = compileFrontendWithDependencies Map.empty Map.empty []

{-| Compile against checked dependency products so folding sees the same imports
    as execution. Isolated callers continue to provide no dependency environment. -}
compileFrontendWithDependencies
  :: Map Text (Map Text Frozen)
  -> Map Span Text
  -> [(Text, Module)]
  -> CompileContext
  -> FrontendResult
  -> IO CompileResult
compileFrontendWithDependencies dependencyFolded dependencyKinds dependencies context frontend@FrontendResult{frontendTokens, frontendModule, frontendDiagnostics} =
  case frontendModule of
        Nothing ->
          pure CompileResult
            { compileTokens = frontendTokens
            , compileModule = Nothing
            , compileSyntax = Nothing
            , compileResolution = Nothing
            , compileTypes = Nothing
            , compileIntegerKinds = Map.empty
            , compileDocs = Nothing
            , compileDiagnostics = frontendDiagnostics
            , compileMethods = []
            , compileSchemes = []
            , compileFolded = Map.empty
            , compileShapes = Nothing
            , compileDynamicWidenings = []
            }
        Just original ->
          let (parsed, expansionDiagnostics) = expandModule original
              (resolution, resolutionDiagnostics) =
                resolveModuleRebinding (contextRebinds context)
                  (if contextStrictImports context then Just (contextExports context) else Nothing) parsed
              resolved =
                sortDiagnostics
                  (frontendDiagnostics <> expansionDiagnostics <> resolutionDiagnostics)
              (typing, typeDiagnostics) =
                if hasErrors resolved then (Nothing, []) else typedResult context resolution parsed
              types = moduleTypeInfo <$> typing
              typed = sortDiagnostics (resolved <> typeDiagnostics)
           in do
                let settledSyntax = resolveLiterals (maybe Map.empty moduleIntegerKinds typing)
                      (maybe Map.empty moduleSelections typing) (maybe Map.empty moduleProviders typing)
                      (maybe Map.empty moduleOwners typing) (maybe Set.empty moduleMoves typing)
                      (maybe Map.empty moduleSubscripts typing) parsed
                    ownedSyntax = if hasErrors typed then parsed else
                      resolveOwnerSelections (maybe Map.empty moduleSelections typing) parsed
                (constantDiagnostics, folded) <-
                  if hasErrors typed
                    then pure ([], Map.empty)
                    else foldConstants dependencyFolded
                      (Map.union (maybe Map.empty moduleIntegerKinds typing) dependencyKinds) dependencies settledSyntax
                let diagnostics = sortDiagnostics (typed <> constantDiagnostics)
                pure
                  CompileResult
                    { compileTokens = frontendTokens
                    , compileModule = if hasErrors diagnostics then Nothing else Just settledSyntax
                    , compileSyntax = Just ownedSyntax
                    , compileResolution = Just resolution
                    , compileTypes = types
                    , compileIntegerKinds =
                        maybe Map.empty moduleIntegerKinds typing
                    , compileDocs =
                        (\checked -> buildIndex frontendTokens checked (documentedModule frontend parsed)) <$> typing
                    , compileDiagnostics = diagnostics
                    , compileMethods = maybe [] moduleMethods typing
                    , compileSchemes = maybe [] moduleSchemes typing
                    , compileFolded = folded
                    , compileShapes = moduleShapes <$> typing
                    , compileDynamicWidenings = maybe [] moduleDynamicWidenings typing
                    }
{-| The module as its author declared it, for the documentation index: with the
    declarations expansion took out and without the copies it made of them. It
    is never resolved, checked, or evaluated. -}
documentedModule :: FrontendResult -> Module -> Module
documentedModule frontend parsed =
  parsed{moduleDeclarations = filter (authored . locatedValue) (moduleDeclarations parsed) <> frontendAuthoredGenerics frontend}
 where
  authored declaration = not (copiedAtUse declaration || any generatedName (declaredName declaration))
  declaredName declaration = case declaration of
    TypeDeclaration value -> Just (locatedValue (typeName value))
    FunctionDeclaration value -> Just (locatedValue (functionName value))
    _ -> Nothing

{-| Evaluate the module's constants at compile time.

    [[architecture/SEMANTICS]] makes a module-scope `const` a compile-time
    value, so its initializer runs here rather than when the program does. A
    failure — division by zero, an exhausted evaluation budget, a constant that
    reads one declared later — is therefore a compile diagnostic, and the same
    bounded evaluator that runs the program produces it.

    Folding runs only on a module that typed, so an initializer whose meaning
    was never established is not evaluated for a second opinion. -}
foldConstants :: Map Text (Map Text Frozen) -> Map Span Text -> [(Text, Module)] -> Module -> IO ([Diagnostic], Map Text Frozen)
foldConstants foldedDependencies integerKinds dependencies parsed
  | any hasInitializer (moduleDeclarations parsed) = do
      (outcome, folded) <- foldModuleWith foldedDependencies integerKinds dependencies parsed
      pure (outcomeDiagnostics outcome, folded)
  | otherwise = pure ([], Map.empty)
 where
  hasInitializer (Located _ declaration) = case declaration of
    BindingDeclaration {} -> True
    _ -> False

{-| Typing runs only on a module whose names all resolved: an unresolved name
    has no type, and reporting one would explain the same defect twice. -}
typedResult :: CompileContext -> Resolution -> Module -> (Maybe ModuleTypes, [Diagnostic])
typedResult context resolution parsed =
  let imported = (importsFor (contextTypes context) parsed)
        { importedLifecycle = contextLifecycle context
        , importedEntry = contextRebinds context
        }
      (checked, diagnostics) = checkTypesDetailed imported (writableReferences resolution) parsed
   in (Just checked, diagnostics)

{-| The lexer's tokens and the tree the parser recovered, whatever its
    diagnostics said. Tooling reads a position against this tree when the text
    does not parse; it is never resolved, checked, linked, or evaluated, and a
    recovery node in it is a hole, not a construct. -}
recoveredSyntax :: Source -> ([Token], Maybe Module)
recoveredSyntax source =
  let LexResult{lexTokens} = lexSource source
      ParseResult{parseModuleValue} = parseModule source lexTokens
   in (lexTokens, parseModuleValue)

runFrontend :: Source -> FrontendResult
runFrontend source =
  let LexResult{lexTokens, lexDiagnostics} = lexSource source
      ParseResult{parseModuleValue, parseDiagnostics} = parseModule source lexTokens
      frontDiagnostics = sortDiagnostics (lexDiagnostics <> parseDiagnostics)
      exportedTemplates =
        if hasErrors frontDiagnostics
          then Map.empty
          else maybe Map.empty collectExportedTemplates parseModuleValue
      refinements =
        if hasErrors frontDiagnostics
          then Set.empty
          else maybe Set.empty collectRefinements parseModuleValue
      shapeFunctions =
        if hasErrors frontDiagnostics
          then Map.empty
          else maybe Map.empty (Map.filter ((== Exported) . functionVisibility) . collectShapeFunctions . moduleDeclarations) parseModuleValue
      authoredGenerics = maybe [] (filter (copiedAtUse . locatedValue) . moduleDeclarations) parseModuleValue
      (expandedModule, templateDiagnostics) =
        if hasErrors frontDiagnostics
          then (Nothing, [])
          else case parseModuleValue of
            Nothing -> (Nothing, [])
            Just parsed ->
              let (expanded, tDiags) = expandTemplates parsed
               in (Just expanded, tDiags)
      diagnostics = sortDiagnostics (frontDiagnostics <> templateDiagnostics)
      validModule = if hasErrors diagnostics then Nothing else expandedModule
   in FrontendResult
        { frontendTokens = lexTokens
        , frontendModule = validModule
        , frontendDiagnostics = diagnostics
        , frontendTemplates = exportedTemplates
        , frontendRefinements = refinements
        , frontendAuthoredGenerics = authoredGenerics
        , frontendShapeFunctions = shapeFunctions
        }
