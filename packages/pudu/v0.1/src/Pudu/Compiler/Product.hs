{-# LANGUAGE TupleSections #-}
{-| @Program.Compiler.Product — admits caches and bounds published product lifetime. -}
module Pudu.Compiler.Product
  ( ProductPlace (..)
  , ProductUse (..)
  , checkedFor
  , frontendFor
  , publishProduct
  , reusedResult
  ) where

import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Pudu.Cache.Persist (Sources)
import Pudu.Compiler (CompileResult (..), FrontendResult (..), runFrontend)
import Pudu.Compiler.Cache
  ( CheckedProduct (..), ProductCache, lookupChecked, lookupFrontend
  , recordWords, storeChecked, storeFrontend )
import Pudu.Compiler.Vocabulary (wordsOf)
import Pudu.Source (Source)

{-| Analysis keeps editor facts; execution publishes the same products whether
    they were checked now or restored from a cache. -}
data ProductUse = AnalysisProducts | ExecutionProducts

publishProduct :: ProductUse -> CompileResult -> CompileResult
publishProduct AnalysisProducts compiled = compiled
publishProduct ExecutionProducts compiled = compiled
  { compileTokens = []
  , compileSyntax = compileModule compiled
  , compileResolution = Nothing
  , compileTypes = Nothing
  , compileDocs = Nothing
  , compileMethods = []
  , compileSchemes = []
  , compileDynamicWidenings = []
  }

frontendFor :: ProductUse -> ProductCache -> Source -> IO FrontendResult
frontendFor AnalysisProducts _ source = pure (runFrontend source)
frontendFor ExecutionProducts cache source = do
  stored <- lookupFrontend cache source
  case stored of
    Just parsed -> pure (FrontendResult [] (Just parsed) [] Map.empty Set.empty [] Map.empty)
    Nothing -> do
      let frontend = runFrontend source
          held = wordsOf (frontendTokens frontend)
      recordWords cache source held
      case frontendModule frontend of
        Just parsed
          | null (frontendDiagnostics frontend)
              && Map.null (frontendTemplates frontend)
              && Map.null (frontendShapeFunctions frontend)
              && Set.null (frontendRefinements frontend) ->
          storeFrontend cache source held parsed
        _ -> pure ()
      pure frontend{frontendTokens = []}

{-| Where a module's checked product is kept. -}
data ProductPlace = ProductPlace
  { placeName :: !String
  , placeSources :: !Sources
  }

{-| A module's result, reused when it is stored, and whether it is stored now. -}
checkedFor :: ProductUse -> ProductCache -> Maybe ProductPlace -> IO CompileResult -> IO (CompileResult, Bool)
checkedFor ExecutionProducts cache (Just place) compile = do
  stored <- lookupChecked cache (placeName place) (placeSources place)
  case stored of
    Just reused -> pure (reusedResult reused, True)
    Nothing -> do
      fresh <- compile
      kept <- case compileModule fresh of
        Just checked | null (compileDiagnostics fresh) ->
          storeChecked cache (placeName place) (placeSources place)
            (CheckedProduct checked (compileIntegerKinds fresh) (compileFolded fresh))
        _ -> pure False
      pure (publishProduct ExecutionProducts fresh, kept)
checkedFor products _ _ compile = (, False) . publishProduct products <$> compile

{-| A stored product as the result a run reads. -}
reusedResult :: CheckedProduct -> CompileResult
reusedResult reused = CompileResult
  { compileTokens = []
  , compileModule = Just (checkedModule reused)
  , compileSyntax = Just (checkedModule reused)
  , compileResolution = Nothing
  , compileTypes = Nothing
  , compileIntegerKinds = checkedIntegerKinds reused
  , compileDocs = Nothing
  , compileDiagnostics = []
  , compileMethods = []
  , compileSchemes = []
  , compileFolded = checkedFolded reused
  , compileShapes = Nothing
  , compileDynamicWidenings = []
  }
