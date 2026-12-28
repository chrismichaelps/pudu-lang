{-| @Compiler.Program.Kept — imported modules kept from one compile for the next -}
module Pudu.Compiler.Program.Kept
  ( KeptProgram (..)
  , keepProgram
  , keptFrontend
  , keptGraph
  , keptResult
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Pudu.Compiler (CompileResult (..), FrontendResult (..))
import Pudu.Diagnostic (hasErrors)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName)
import Pudu.Frontend.Syntax.Tree (Declaration, Import (..), Module (..))
import Pudu.Lifecycle.Settings (LifecycleSettings)
import Pudu.Source (Source, sameSpanSource, sourceName, sourceText, spanOrigin)

{-| Everything the phases answered for the modules a root imports, by module.
    The root is never among them: it is what changes between compiles. A module
    the root had an implementation derived into is held without it, and has no
    compile result. -}
data KeptProgram = KeptProgram
  { keptRoot :: !ModuleName
  , keptSettings :: !LifecycleSettings
  , keptDiscovered :: !(Map ModuleName (Source, FrontendResult))
  , keptExpanded :: !(Map ModuleName FrontendResult)
  , keptModules :: !(Map ModuleName Module)
  , keptCompiled :: !(Map ModuleName CompileResult)
  }

{-| A program worth keeping: every imported module compiled without an error,
    and none of them imports the root, so nothing kept depends on it. -}
keepProgram :: Module -> KeptProgram -> Maybe KeptProgram
keepProgram root program
  | Map.keysSet (keptDiscovered program) /= Map.keysSet (keptCompiled program) = Nothing
  | any (hasErrors . compileDiagnostics) (keptCompiled program) = Nothing
  | any importsRoot (keptModules program) = Nothing
  | otherwise = Just program
      { keptModules = Map.map withoutRequests (keptModules program)
      , keptCompiled = Map.intersectionWith const (keptCompiled program)
          (Map.filter (not . asked root) (keptModules program))
      }
 where
  withoutRequests value = value{moduleDeclarations = filter (not . requestedBy root) (moduleDeclarations value)}
  importsRoot value = keptRoot program `elem`
    [locatedValue (importModule imported) | Located _ imported <- moduleImports value]

{-| The source and frontend of a module whose file still says what it said.
    The first source is given back, because every span was written against it. -}
keptFrontend :: ModuleName -> Source -> KeptProgram -> Maybe (Source, FrontendResult)
keptFrontend name found program = case Map.lookup name (keptDiscovered program) of
  Just unit@(source, _) | unchanged source found -> Just unit
  _ -> Nothing

{-| The whole program, when a root of the same name reaches exactly the kept
    modules under the same settings. -}
keptGraph :: ModuleName -> LifecycleSettings -> Map ModuleName Source -> KeptProgram -> Maybe KeptProgram
keptGraph root settings discovered program
  | keptRoot program == root
      && keptSettings program == settings
      && Map.keysSet imported == Map.keysSet (keptDiscovered program)
      && and (Map.intersectionWith (unchanged . fst) (keptDiscovered program) imported) = Just program
  | otherwise = Nothing
 where
  imported = Map.delete root discovered

{-| The compile result of an elaborated module, unless the root had an
    implementation derived into it this time. -}
keptResult :: Module -> Map ModuleName Module -> KeptProgram -> Map ModuleName CompileResult
keptResult root elaborated program =
  Map.intersectionWith const (keptCompiled program) (Map.filter (not . asked root) elaborated)

asked :: Module -> Module -> Bool
asked root = any (requestedBy root) . moduleDeclarations

{-| Whether a declaration was generated for a request the root wrote. -}
requestedBy :: Module -> Located Declaration -> Bool
requestedBy root (Located at _) = case spanOrigin at of
  Just (_, request, _) -> sameSpanSource request (locatedSpan (moduleName root))
  Nothing -> False

unchanged :: Source -> Source -> Bool
unchanged kept found = sourceName kept == sourceName found && sourceText kept == sourceText found

{-| Two kept programs are the same when they were read from the same files:
    every other field is computed from those. -}
instance Eq KeptProgram where
  left == right = keptRoot left == keptRoot right && keptSettings left == keptSettings right
    && Map.keysSet (keptDiscovered left) == Map.keysSet (keptDiscovered right)
    && and (Map.intersectionWith (\one other -> unchanged (fst one) (fst other)) (keptDiscovered left) (keptDiscovered right))

instance Show KeptProgram where
  showsPrec precedence program = showParen (precedence > 10)
    (showString "KeptProgram " . showsPrec 11 (Map.keys (keptDiscovered program)))
