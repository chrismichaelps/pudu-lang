{-| @Pudu.Backend.Emit.Frame — a self-contained translation unit with explicit frames. -}
module Pudu.Backend.Emit.Frame (emitFrameProgram, emitFrameUnit, frameUsesWideCells, frameUsesText, ownershipSwitch) where

import Control.Monad (unless)
import Data.Maybe (isJust)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Backend.Emit.Foreign (foreignNeeds, foreignWrappers, foreignsOf, parameterNeeds, resultNeeds)
import Pudu.Backend.Emit.Foreign.Callback (callbackArgumentTypes, callbackNeeds, callbackSignaturesOf, callbackUnregisterResults)
import Pudu.Backend.Emit.Foreign.Delegate (delegateDefinitions, delegatesOf)
import Pudu.Backend.Emit.Aggregate (aggregateSection, aggregateTypes, cellName, ownedKinds, ownedType, released, retained, aggregateHelper, aggregateNeed)
import Pudu.Backend.Emit.Cell (callbackTokenText)
import Pudu.Backend.Emit.Entry (EmittedUnit (..), EntryForm (..), entrySection)
import Pudu.Backend.Emit.Export (ExportSection (..), exportSection)
import Pudu.Backend.Emit.Frame.Body (emitFrameBodies)
import Pudu.Backend.Emit.Frame.Slots (compactFrameSlots)
import Pudu.Backend.Emit.Frame.Fast (emitFastFunctions, fastEntry, fastFunctions)
import Pudu.Backend.Emit.Frame.Direct (argumentCount, directFunctions, enteredDirect, frameCells)
import Pudu.Backend.Emit.Support (integerHelper, isBigInteger, isWideInteger)
import Pudu.Backend.Emit.State (EmitState (..), emptyEmitState, renderByteData, renderConstantCells, renderSites, textOfInt)
import Pudu.Backend.Runtime (RuntimePart (..), runtimeParts)
import Pudu.Backend.Runtime.Frame (frameCallbackEngine, frameTypes, frameEngine)
import Pudu.Backend.Runtime.Host.Callback (callbackRuntime)
import Pudu.Backend.Runtime.Array (arrayRuntimeParts)
import Pudu.Backend.Runtime.Share (parallelDefine)
import Pudu.Backend.Runtime.Text.Pieces (textPieceRuntimeParts)
import Pudu.Backend.Runtime.Tree (treeRuntimeParts)
import Pudu.Backend.Runtime.Hash (hashRuntimeParts)
import Pudu.Backend.Runtime.Kernel (kernelRuntimeParts)
import Pudu.Backend.Runtime.Range (rangeRuntimeParts)
import Pudu.Backend.Runtime.Bytes (bytesRuntimeParts)
import Pudu.Backend.Runtime.Dependencies (runtimeDependencies)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.List (nub)
import Pudu.Core (closureIsBuiltin, CoreCallbackSignature (..), CoreForeign (..), closureHasEnvironment, closureMethod, CoreLayout (..), CoreType (..), CoreVariant (..))
import Pudu.Core.Frame
  ( FrameBlock (..), FrameFault (..), FrameFunction (..), FrameLabel (..)
  , FrameModule (..), FrameSlot (..), FrameSlotId (..), FrameTerminator (..) )
import Pudu.Source (Source)

emitFrameProgram :: Text -> [Source] -> FrameModule -> Either FrameFault Text
emitFrameProgram version sources source = emittedSource <$> emitFrameUnit ExecutableEntry version sources source

emitFrameUnit :: EntryForm -> Text -> [Source] -> FrameModule -> Either FrameFault EmittedUnit
emitFrameUnit form version sources logical = do
  let functions = frameModuleFunctions source
      indexed = zip [0 ..] functions
  (entryId, entry) <- case filter ((== frameModuleEntry source) . frameFunctionName . snd) indexed of
    [found] -> Right found
    _ -> Left (FrameFault Nothing "a missing or ambiguous frame entry")
  unless (null (frameFunctionParameters entry)) $
    Left (FrameFault Nothing "a frame entry with parameters")
  ending <- case frameFunctionResult entry of
    -- The entry's BigInt is let go once its status is read.
    CoreIntegerType kind | isBigInteger kind -> Right
      [ "  pudu_big *pudu_entry = pudu_run_frames(" <> textOfInt entryId <> ").big;"
      , "  int pudu_status = pudu_big_status(pudu_entry);"
      , "  pudu_big_release(pudu_entry);"
      , "  return pudu_status;" ]
    CoreIntegerType kind -> Right ["  return pudu_" <> integerHelper (frameFunctionResult entry) "status"
      <> "(pudu_run_frames(" <> textOfInt entryId <> ")." <> (if isWideInteger kind then "wide" else "integer") <> ");"]
    CoreDecimalType -> Right
      [ "  pudu_dec *pudu_entry = pudu_run_frames(" <> textOfInt entryId <> ").decimal;"
      , "  pudu_text pudu_shown = pudu_text_display_dec(pudu_entry);"
      , "  int pudu_report_status = pudu_output_report(pudu_shown);"
      , "  pudu_text_release(pudu_shown);"
      , "  pudu_dec_release(pudu_entry);"
      , "  return pudu_report_status;" ]
    CoreFloatType _ -> Right
      [ "  pudu_text pudu_shown = pudu_text_display_float(pudu_run_frames(" <> textOfInt entryId <> ").floating);"
      , "  int pudu_report_status = pudu_output_report(pudu_shown);"
      , "  pudu_text_release(pudu_shown);", "  return pudu_report_status;" ]
    CoreBoolType -> Right
      [ "  int pudu_entry = pudu_run_frames(" <> textOfInt entryId <> ").scalar;"
      , "  return pudu_output_report(pudu_text_literal(pudu_entry ? \"true\" : \"false\", pudu_entry ? 4 : 5));" ]
    CoreTextType -> Right
      [ "  pudu_text pudu_entry = pudu_run_frames(" <> textOfInt entryId <> ").text;"
      , "  pudu_text pudu_shown = pudu_text_show(pudu_entry);"
      , "  int pudu_report_status = pudu_output_report(pudu_shown);"
      , "  pudu_text_release(pudu_shown);"
      , "  pudu_text_release(pudu_entry);"
      , "  return pudu_report_status;" ]
    kind@(CoreTupleType _) -> Right (shownBox kind)
    kind@(CoreRecordType _ _) -> Right (shownBox kind)
    kind@(CoreSumType _ _)
      | Just outcome <- resultOutcome (frameModuleLayouts source) kind -> Right (resultBox outcome kind)
      | otherwise -> Right (shownBox kind)
    kind@(CoreFunctionType _ _) -> Right (shownBox kind)
    kind@(CoreArrayType _) -> Right (shownBox kind)
    kind@(CoreMapType _ _) -> Right (shownBox kind)
    kind@(CoreSetType _) -> Right (shownBox kind)
    kind@(CoreStoreType _) -> Right (shownBox kind)
    CoreRangeType -> Right (shownBox CoreRangeType)
    CoreBytesType -> Right (shownBox CoreBytesType)
    kind@(CoreHandleType _ _) -> Right (shownBox kind)
    CoreCharType -> Right
      [ "  pudu_text pudu_shown = pudu_char_show(pudu_run_frames(" <> textOfInt entryId <> ").character);"
      , "  int pudu_report_status = pudu_output_report(pudu_shown);"
      , "  pudu_text_release(pudu_shown);"
      , "  return pudu_report_status;" ]
    -- A token is shown as the callback declaration it registers with.
    CoreCallbackType owner _ -> Right
      [ "  (void)pudu_run_frames(" <> textOfInt entryId <> ");"
      , "  return pudu_output_report(" <> callbackTokenText owner <> ");" ]
    CoreUnitType -> Right ["  (void)pudu_run_frames(" <> textOfInt entryId <> ");", "  return 0;"]
    CoreNeverType -> Right ["  (void)pudu_run_frames(" <> textOfInt entryId <> ");", "  return 0;"]
  let direct = directFunctions source
      fast = fastFunctions direct source
      stacked = enteredDirect source direct
  exports <- case form of
    EmbeddedEntry -> exportSection (frameModuleLayouts source) direct indexed (frameModuleExports source)
    ExecutableEntry -> Right (ExportSection [] [] [])
  (withFast, fastNeeds) <- emitFastFunctions fast (emptyEmitState sources) source
  (emitted, frameNeeds) <- emitFrameBodies direct withFast source
  let roots = Set.union fastNeeds frameNeeds
  let wide = frameUsesWideCells source
      big = frameUsesBig source
      decimal = frameUsesDecimal source
      text = frameUsesText source
      tuples = aggregateTypes source
      boxes = not (null tuples)
      kinds = ownedKinds tuples
      owned = text || big || decimal || boxes
      base = ["prelude", "share", "process_io", "integer_value", "site", "colored", "cleanup", "blame", "fail", "memory_failure"]
        <> ["wide_value" | wide] <> concat [["big_value", "big_retain", "big_release"] | big] <> concat [["dec_value", "dec_retain", "dec_release"] | decimal] <> concat [["text", "text_retain"] | text]
      entryNeeds = case frameFunctionResult entry of
        CoreIntegerType _ -> [integerHelper (frameFunctionResult entry) "status"]
        CoreFloatType _ -> ["text_display_float", "output_report"]
        CoreBoolType -> ["text_literal", "output_report"]
        CoreCallbackType _ _ -> ["text_literal", "output_report"]
        CoreTextType -> ["text_show", "output_report"]
        CoreCharType -> ["char_show", "output_report"]
        kind@(CoreTupleType _) -> [aggregateNeed "show" kind, "output_report"]
        kind@(CoreRecordType _ _) -> [aggregateNeed "show" kind, "output_report"]
        kind@(CoreSumType _ _) -> [aggregateNeed "show" kind, "output_report"]
          <> ["output_error" | Just _ <- [resultOutcome (frameModuleLayouts source) kind]]
        kind@(CoreFunctionType _ _) -> [aggregateNeed "show" kind, "output_report"]
        kind@(CoreArrayType _) -> [aggregateNeed "show" kind, "output_report"]
        kind@(CoreMapType _ _) -> [aggregateNeed "show" kind, "output_report"]
        kind@(CoreSetType _) -> [aggregateNeed "show" kind, "output_report"]
        kind@(CoreStoreType _) -> [aggregateNeed "show" kind, "output_report"]
        CoreRangeType -> [aggregateNeed "show" CoreRangeType, "output_report"]
        CoreBytesType -> [aggregateNeed "show" CoreBytesType, "output_report"]
        kind@(CoreHandleType _ _) -> [aggregateNeed "show" kind, "output_report"]
        CoreDecimalType -> ["text_display_dec", "output_report"]
        _ -> []
      identities = Map.fromList (zip (map frameFunctionName functions) [0 ..])
      (aggregates, aggregateNeeds) = aggregateSection identities (frameModuleLayouts source) tuples (Set.fromList (Set.toList roots <> entryNeeds <> crossing <> exportNeeds exports))
      crossing = foreignNeeds (frameModuleLayouts source) (foreignsOf source)
        <> callbackNeeds (frameModuleLayouts source) signatures unregistered
        <> concatMap resultNeeds (concatMap callbackArgumentTypes signatures)
        <> concatMap (parameterNeeds . coreCallbackResult) signatures
      signatures = callbackSignaturesOf source
      unregistered = callbackUnregisterResults source
      callbacks = Set.member "host_callback" selected
      cleanupLines
        | callbacks =
            [ "  pudu_process_cleanup_hook = pudu_callback_cleanup;"
            , "  if (atexit(pudu_callback_finish) != 0) pudu_memory_failure();"
            , "  pudu_callback_enable();" ]
        | parallel = ["  pudu_process_cleanup_hook = pudu_host_ending;"]
        | otherwise = ["  pudu_process_cleanup_hook = pudu_foreign_teardown;" | foreignStore]
      foreignStore = Set.member "host_foreign_store" selected
      -- The store closes before foreign claims are released, on a failure
      -- and at exit alike.
      callbackSection = if not callbacks then [] else callbackRuntime <>
        [ "static void pudu_callback_cleanup(void) {"
        , "  (void)pudu_callback_teardown();" ]
        <> [ "  pudu_foreign_teardown();" | foreignStore ]
        <> [ "}"
           , "static void pudu_callback_finish(void) {"
           , "  (void)pudu_callback_teardown();"
           , "  pudu_callback_warn_unobserved();"
           , "}", "" ]
      ownership = if owned then ownershipSwitch text big decimal kinds else []
      selected = foldl' visit Set.empty (filter (not . Text.isPrefixOf "agg_") (Set.toList roots <> entryNeeds <> crossing <> exportNeeds exports)
        <> Set.toList aggregateNeeds <> base <> ["text_retain" | text])
      runtime = concat [runtimePartLines part <> [""] | part <- runtimeParts, Set.member (runtimePartName part) selected]
      parallel = form == ExecutableEntry && Set.member "host_thread_spawn" roots
        && not (any (\part -> any (`Text.isPrefixOf` part) turnTakingParts) (Set.toList selected))
      header = ["/* Generated by pudu " <> version <> ". */", ""] <> [parallelDefine | parallel]
      kindTable = Map.fromList [(k, textOfInt idx) | (k, idx) <- kinds]
      metadata = concatMap (parameterArray identities kindTable) indexed
        <> ["static const pudu_function pudu_functions[] = {"]
        <> map (definition kindTable) indexed <> ["};"]
  pure $ EmittedUnit
    { emittedSource = Text.unlines (header <> runtime <> frameTypes wide big decimal text boxes (Set.member "host_thread_spawn" selected)
    <> concat [lines' <> [""] | (name, lines') <- arrayRuntimeParts <> textPieceRuntimeParts <> treeRuntimeParts <> rangeRuntimeParts <> bytesRuntimeParts <> hashRuntimeParts <> kernelRuntimeParts, Set.member name selected]
    <> renderSites (reverse (emitSites emitted)) <> renderByteData (reverse (emitByteData emitted)) <> renderConstantCells (reverse (emitConstants emitted)) <> aggregates <> ownership <> constantRelease (reverse (emitConstants emitted)) <> callbackSection <> foreignWrappers (frameModuleLayouts source) (foreignsOf source) signatures unregistered <> delegateDefinitions (delegatesOf source) <> reverse (emitOutput emitted)
    <> metadata <> frameEngine owned (Set.member "host_thread_spawn" selected) (not (Set.null stacked)) dropping (startupCells entry)
    <> (if callbacks then frameCallbackEngine else [])
    <> concat [stackedCall (Set.member (frameFunctionName function) fast) identity function | (identity, function) <- indexed, Set.member (frameFunctionName function) stacked]
    -- Only a program that reads its arguments keeps them.
    <> entrySection form (Set.member "host_arguments" selected) (Set.member "output_state" selected) (not (null (exportCode exports)))
      (cleanupLines <> ending)
    <> exportCode exports)
    , emittedParts = selected
    , emittedLibraries = nub [(coreForeignLibrary foreignCall, coreForeignVersion foreignCall) | foreignCall <- foreignsOf source]
    , emittedExports = exportPrototypes exports
    }
  where
    source = compactFrameSlots logical
    startupCells function
      | cells <= 32, all (returnsLocally . frameBlockTerminator) (frameFunctionBlocks function) = Just cells
      | otherwise = Nothing
      where cells = frameCells function
    returnsLocally ending = case ending of
      FrameCall{} -> False
      FrameCallValue{} -> False
      _ -> True
    -- Keep the owned entry value alive until reporting finishes.
    shownBox kind =
      [ "  pudu_box *pudu_entry = pudu_run_frames(" <> textOfInt entryId' <> ").box;" ]
        <> shownFrom kind
    -- A completed `Ok(())` reports nothing; an `Err` is reported on standard
    -- error and ends the process with status 1.
    resultBox outcome kind =
      [ "  pudu_box *pudu_entry = pudu_run_frames(" <> textOfInt entryId' <> ").box;" ]
        <> concat
          [ [ "  if (pudu_entry->fields[0].scalar == " <> textOfInt success <> ") {"
            , "    " <> released kind "pudu_entry"
            , "    return 0;"
            , "  }" ]
          | Just success <- [resultQuiet outcome] ]
        <> [ "  if (pudu_entry->fields[0].scalar == " <> textOfInt (resultFailure outcome) <> ") {"
           , "    pudu_text pudu_shown = " <> aggregateHelper "show" kind <> "(pudu_entry);"
           , "    pudu_text_release(pudu_output_write(2, 1, pudu_shown));"
           , "    pudu_text_release(pudu_shown);"
           , "    " <> released kind "pudu_entry"
           , "    return 1;"
           , "  }" ]
        <> shownFrom kind
    shownFrom kind =
      [ "  pudu_text pudu_shown = " <> aggregateHelper "show" kind <> "(pudu_entry);"
      , "  int pudu_report_status = pudu_output_report(pudu_shown);"
      , "  pudu_text_release(pudu_shown);"
      , "  " <> released kind "pudu_entry"
      , "  return pudu_report_status;" ]
    entryId' = case filter ((== frameModuleEntry source) . frameFunctionName . snd) (zip [0 :: Int ..] (frameModuleFunctions source)) of
      (identity, _) : _ -> identity
      [] -> 0
    visit found part
      | Set.member part found = found
      | otherwise = foldl' visit (Set.insert part found) (runtimeDependencies part)
    parameterArray identities kindTable (identity, function) = (case frameFunctionParameters function of
      [] -> []
      parameters -> ["static const size_t pudu_parameters_" <> textOfInt identity <> "[] = {"
        <> Text.intercalate ", " (map slotIndex parameters) <> "};"])
      <> (case ownedSlots function of
        [] -> []
        slots -> ["static const pudu_owned pudu_owned_" <> textOfInt identity <> "[] = {"
          <> Text.intercalate ", " ["{" <> slotIndex slot <> ", " <> kindOf kindTable (frameSlotType slot) <> "}" | slot <- slots] <> "};"])
      <> (case frameFunctionDrops function of
        [] -> []
        held -> ["static const pudu_drop pudu_drops_" <> textOfInt identity <> "[] = {"
          <> Text.intercalate ", " ["{" <> slotIndex slot <> ", " <> textOfInt (Map.findWithDefault 0 glue identities) <> "}" | (slot, glue) <- held] <> "};"])
    ownedSlots function = [slot | slot <- frameFunctionSlots function, ownedType (frameSlotType slot)]
    dropping = any (not . null . frameFunctionDrops) (frameModuleFunctions source)
    kindOf kindTable kind = Map.findWithDefault "0" kind kindTable
    definition kindTable (identity, function) =
      "  {" <> textOfInt (length (frameFunctionSlots function)) <> ", "
        <> textOfInt (argumentCount function) <> ", " <> label (frameFunctionEntry function) <> ", "
        <> textOfInt (length (frameFunctionParameters function)) <> ", "
        <> (if null (frameFunctionParameters function) then "NULL" else "pudu_parameters_" <> textOfInt identity)
        <> ", pudu_body_" <> textOfInt identity
        <> ", " <> textOfInt (length (ownedSlots function)) <> ", "
        <> (if null (ownedSlots function) then "NULL" else "pudu_owned_" <> textOfInt identity)
        <> ", " <> kindOf kindTable (frameFunctionResult function) <> ", "
        <> (if maybe False closureHasEnvironment info then "1" else "0") <> ", "
        <> (if lent then "0" else "1") <> ", " <> (if lent then "1" else "0") <> ", "
        <> textOfInt (length (frameFunctionDrops function)) <> ", "
        <> (if null (frameFunctionDrops function) then "NULL" else "pudu_drops_" <> textOfInt identity) <> "},"
      where
        info = Map.lookup (frameFunctionName function) (frameModuleClosures source)
        -- A builtin or a method taken as a value: its depth belongs to the
        -- call made through it, and so do its failures.
        lent = maybe False (\found -> closureIsBuiltin found || isJust (closureMethod found)) info
    -- A direct function's frame and cells live on the C stack of this call.
    -- Owned slots start empty, as in a heap frame, so a failure before they
    -- are written releases nothing; unowned slots are the body's C locals.
    stackedCall typed identity function =
      [ "static pudu_cell pudu_direct_" <> textOfInt identity <> "(const pudu_cell *arguments, const pudu_transfer_arg *transfers, size_t transfer_count) {" ]
      -- The typed form borrows its arguments, so a moved argument takes the frame path.
      <> (if typed then ["  if (transfer_count == 0) {"] <> fastEntry identity function <> ["  }"] else [])
      <> [ "  pudu_frame pudu_on_stack;"
      , "  pudu_cell pudu_cells[" <> textOfInt (frameCells function) <> "];"
      , "  pudu_cell pudu_answer;" ]
      <> [ "  memset(&pudu_cells[" <> slotIndex slot <> "], 0, sizeof pudu_cells[0]);" | slot <- ownedSlots function ]
      <> [ "  pudu_stack_enter(&pudu_on_stack, pudu_cells, " <> textOfInt identity <> ", arguments, transfers, transfer_count, 0);"
      , "  pudu_answer = pudu_run_" <> textOfInt identity <> "(&pudu_on_stack);"
      , "  pudu_stack_leave(&pudu_on_stack);"
      , "  return pudu_answer;"
      , "}" ]
    slotIndex slot = case frameSlotId slot of FrameSlotId identity -> textOfInt identity
    label (FrameLabel identity) = textOfInt identity

frameUsesWideCells :: FrameModule -> Bool
frameUsesWideCells source = any usesWide (frameModuleFunctions source)
 where
  usesWide function = any (mentions (frameModuleLayouts source) wideType) (frameFunctionResult function
    : map frameSlotType (frameFunctionParameters function <> frameFunctionSlots function))
  wideType (CoreIntegerType kind) = isWideInteger kind
  wideType _ = False

frameUsesBig :: FrameModule -> Bool
frameUsesBig source = any usesBig (frameModuleFunctions source)
 where
  usesBig function = any (mentions (frameModuleLayouts source) bigType) (frameFunctionResult function
    : map frameSlotType (frameFunctionParameters function <> frameFunctionSlots function))
  bigType (CoreIntegerType kind) = isBigInteger kind
  bigType CoreRangeType = True
  bigType _ = False

frameUsesDecimal :: FrameModule -> Bool
frameUsesDecimal source = any usesDecimal (frameModuleFunctions source)
 where
  usesDecimal function = any (mentions (frameModuleLayouts source) (== CoreDecimalType)) (frameFunctionResult function
    : map frameSlotType (frameFunctionParameters function <> frameFunctionSlots function))

frameUsesText :: FrameModule -> Bool
frameUsesText source = any usesText (frameModuleFunctions source)
 where
  -- Bytes hold a text view, so they need the text cell too.
  usesText function = any (mentions (frameModuleLayouts source) (`elem` [CoreTextType, CoreBytesType])) (frameFunctionResult function
    : map frameSlotType (frameFunctionParameters function <> frameFunctionSlots function))

{-| A cell member is needed when a slot holds the type directly or anywhere
    inside an aggregate it holds. -}
mentions :: Map CoreType CoreLayout -> (CoreType -> Bool) -> CoreType -> Bool
mentions layouts wanted = go []
 where
  go seen kind
    | wanted kind = True
    | kind `elem` seen = False
    | otherwise = case (kind, Map.lookup kind layouts) of
        (CoreTupleType members, _) -> any (go (kind : seen)) members
        (CoreArrayType element, _) -> go (kind : seen) element
        (CoreMapType key value, _) -> any (go (kind : seen)) [key, value]
        (CoreSetType member, _) -> go (kind : seen) member
        (CoreStoreType held, _) -> go (kind : seen) held
        (_, Just (CoreRecordLayout fields)) -> any (go (kind : seen) . snd) fields
        (_, Just (CoreSumLayout variants)) -> any (go (kind : seen) . snd) (concatMap coreVariantFields variants)
        _ -> False

{-| The engine's one way to retain or release a slot, whatever it holds. -}
ownershipSwitch :: Bool -> Bool -> Bool -> [(CoreType, Int)] -> [Text]
ownershipSwitch text big decimal kinds =
  [ "static void pudu_drop_cell(pudu_cell cell, unsigned kind) {"
  , "  switch (kind) {" ]
  <> [ "    case " <> textOfInt number <> ": " <> released kind ("cell." <> cellName kind) <> " break;"
     | (kind, number) <- held ]
  <> [ "    default: break;", "  }", "}"
     , "static void pudu_retain_cell(pudu_cell cell, unsigned kind) {"
     , "  switch (kind) {" ]
  <> [ "    case " <> textOfInt number <> ": (void)" <> fst (retained kind ("cell." <> cellName kind)) <> "; break;"
     | (kind, number) <- held ]
  <> [ "    default: break;", "  }", "  (void)cell;", "}" ]
 where
  held = [entry | entry@(kind, _) <- kinds, present kind]
  present CoreTextType = text
  present (CoreIntegerType integer) = big && isBigInteger integer
  present CoreDecimalType = decimal
  present _ = True

{-| Parts that call code outside the program or are called by it. Threads of a
    program that holds one take turns, since that code may not be safe to run
    from two threads at once. -}
turnTakingParts :: [Text]
turnTakingParts = ["host_foreign", "host_callback", "host_objc", "host_desktop", "host_audio"]

{-| Releases each kept constant that was built; registered at its first keep
    so a kept value is not mistaken for one the program lost. -}
constantRelease :: [(Text, CoreType)] -> [Text]
constantRelease [] = []
constantRelease cells =
  ["static void pudu_constants_release(void) {"
  , "#if defined(PUDU_PARALLEL)"
  , "  /* A thread still running may be reading one. */"
  , "  if (pudu_gate_live_workers != 0) return;"
  , "#endif"]
    <> [ "  if (pudu_constants_ready[" <> textOfInt index <> "]) { " <> released kind ("pudu_constants[" <> textOfInt index <> "]." <> cellName kind) <> " pudu_constants_ready[" <> textOfInt index <> "] = 0; }"
       | (index, (_, kind)) <- zip [0 :: Int ..] cells ]
    <> ["}", ""]

{-| Where a `Result` entry's outcomes sit in its layout: the `Ok` position
    when its one payload is unit, which reports nothing, and the `Err`
    position, which is reported as a failure. -}
data ResultOutcome = ResultOutcome
  { resultQuiet :: Maybe Int
  , resultFailure :: Int
  }

resultOutcome :: Map CoreType CoreLayout -> CoreType -> Maybe ResultOutcome
resultOutcome layouts kind = case Map.lookup kind layouts of
  Just (CoreSumLayout variants)
    | map coreVariantName variants == ["Ok", "Err"] -> do
        let indexed = zip [0 ..] variants
        failure <- lookup "Err" [ (coreVariantName variant, index) | (index, variant) <- indexed ]
        Just ResultOutcome
          { resultQuiet = lookup "Ok" [ (coreVariantName variant, index)
                                      | (index, variant) <- indexed
                                      , map snd (coreVariantFields variant) == [CoreUnitType] ]
          , resultFailure = failure
          }
  _ -> Nothing
