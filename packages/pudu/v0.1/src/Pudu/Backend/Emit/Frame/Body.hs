{-| @Pudu.Backend.Emit.Frame.Body — generated bodies suspend at source calls;
    a direct function's body runs to its return and calls direct callees as
    plain C functions. -}
module Pudu.Backend.Emit.Frame.Body (emitFrameBodies) where

import Control.Monad (foldM)
import Data.Char (isAsciiLower, isAsciiUpper, isDigit)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Backend.Emit.Aggregate (aggregateHelper, aggregateNeed, cType, isAggregate, ownedType, released, retained)
import Pudu.Backend.Emit.Frame.Direct (enteredDirect)
import Pudu.Comptime.Limits (callDepthLimit)
import Pudu.Backend.Emit.Frame.Value (cellMember, frameValue, slotText)
import Pudu.Backend.Emit.State
  ( EmitState (..), callDepthSite, cString, cStringBytes, line, operatorFailureSite, profileLabel, textFailureSite, textOfInt )
import Pudu.Backend.Emit.Support (integerHelper, isBigInteger, zeroValue)
import Pudu.Core (CoreArrayMethodName (..), CoreType (..))
import Pudu.Core.Frame
  ( FrameBlock (..), FrameFault (..), FrameFunction (..), FrameInstruction (..)
  , FrameLabel (..), FrameModule (..), FrameSlot (..), FrameSlotId (..), FrameTerminator (..)
  , FrameValue (..), FrameValueShape (..), takenSlotName )

-- | How a body continues: suspending to the dispatcher, or running to its
-- return as a direct function.
data Mode = Suspending | Running

-- | What a terminator needs about the module: each function's identity and
-- definition, and which functions are direct.
data Callees = Callees
  { calleeIds :: !(Map Text Int)
  , calleeFunctions :: !(Map Text FrameFunction)
  , calleeDirect :: !(Set Text)
  }

{-| The bodies of every function, given the direct set. Prototypes of the
    direct functions come first, so any body may call one. -}
emitFrameBodies :: Set Text -> EmitState -> FrameModule -> Either FrameFault (EmitState, Set Text)
emitFrameBodies direct state source = do
  let functions = frameModuleFunctions source
      identities = Map.fromList (zip (map frameFunctionName functions) [0 ..])
      callees = Callees identities (Map.fromList [(frameFunctionName function, function) | function <- functions]) direct
      transfers = concatMap transferDeclarations (zip [0 :: Int ..] functions)
      -- Every body is declared first, under the label a profiler shows.
      prototypes = transfers <>
        [ "static pudu_step pudu_body_" <> textOfInt identity <> "(pudu_frame *frame)"
            <> profileLabel "body" (frameFunctionName function) identity <> ";"
        | (identity, function) <- zip [0 :: Int ..] functions ]
        <> [ "static pudu_cell pudu_run_" <> textOfInt identity <> "(pudu_frame *frame)"
               <> profileLabel "run" (frameFunctionName function) identity <> ";"
           | (identity, function) <- zip [0 :: Int ..] functions, Set.member (frameFunctionName function) direct ]
        <> [ "static pudu_cell pudu_direct_" <> textOfInt identity <> "(const pudu_cell *arguments, const pudu_transfer_arg *transfers, size_t transfer_count)"
               <> profileLabel "direct" (frameFunctionName function) identity <> ";"
           | (identity, function) <- zip [0 :: Int ..] functions, Set.member (frameFunctionName function) (enteredDirect source direct) ]
  if Map.size identities /= length functions
    then Left (FrameFault Nothing "duplicate frame function identities")
    else foldM (emitFunction callees) (linesInto state{emitFunctionIds = identities} prototypes, Set.empty) (zip [0 ..] functions)

emitFunction :: Callees -> (EmitState, Set Text) -> (Int, FrameFunction)
  -> Either FrameFault (EmitState, Set Text)
emitFunction callees (state, needs) (identity, function)
  | not (targets `Set.isSubsetOf` defined) = Left (FrameFault Nothing "an unknown frame block target")
  | Set.member (frameFunctionName function) (calleeDirect callees) = do
      let header =
            [ "static pudu_cell pudu_run_" <> number <> "(pudu_frame *frame) {"
            , "  (void)frame;" ]
          priorOutput = emitOutput state
          opened = line state{emitOutput = []} ("  goto " <> localLabel entry <> ";")
      (emitted, selected) <- foldM (emitBlock Running) (opened, needs) blocks
      -- Unowned slots live in C locals: nothing outside this body reads them,
      -- since unwinding releases only owned slots. Single-pass rewrite collects
      -- the referenced local slots while substituting `frame->slots[N]`.
      let added = reverse (emitOutput emitted)
          localMap = Map.fromList [(slotIndex slot, localName slot) | slot <- locals]
          ((usedSet, readSet), rewritten) = rewriteLocals localMap added
          used = [slot | slot <- locals, Set.member (slotIndex slot) usedSet]
          storeOnly = [slot | slot <- used, Set.notMember (slotIndex slot) readSet]
          body = header <> concatMap localSlot used <> map discardSlot storeOnly <> rewritten
          after = emitted{emitOutput = reverse body <> priorOutput}
      -- The table keeps a body for calls through a value; it forwards here.
      pure (linesInto after
        [ "}"
        , "static pudu_step pudu_body_" <> number <> "(pudu_frame *frame) {"
        , "  pudu_step pudu_done = {.kind = PUDU_RETURN};"
        , "  pudu_done.result = pudu_run_" <> number <> "(frame);"
        , "  return pudu_done;"
        , "}" ], selected)
  | otherwise = do
      let opened = linesInto state
            [ "static pudu_step pudu_body_" <> number <> "(pudu_frame *frame) {"
            , "  switch (frame->pc) {" ]
          resumed = linesInto opened
            (["    case " <> labelText target <> ": goto " <> localLabel target <> ";" | target <- Set.toList resumes]
             <> ["    default: return (pudu_step){.kind = PUDU_INVALID};", "  }"])
      (after, selected) <- foldM (emitBlock Suspending) (resumed, needs) blocks
      pure (line after "}", selected)
  where
    number = textOfInt identity
    entry = frameFunctionEntry function
    blocks = frameFunctionBlocks function
    defined = Set.fromList (map frameBlockLabel blocks)
    targets = Set.fromList (entry : concatMap (successors . frameBlockTerminator) blocks)
    resumes = Set.fromList (entry : concatMap (suspends . frameBlockTerminator) blocks)
    successors ending = case ending of
      FrameJump _ target -> [target]
      FrameBranch _ _ yes no -> [yes, no]
      FrameSwitchVariant _ _ cases fallback -> fallback : map snd cases
      FrameCall _ _ _ _ resume -> [resume]
      FrameCallValue _ _ _ _ resume -> [resume]
      _ -> []
    suspends ending = case ending of
      FrameCall _ name _ _ resume | Set.notMember name (calleeDirect callees) -> [resume]
      FrameCallValue _ _ _ _ resume -> [resume]
      _ -> []
    parameters = Set.fromList (map slotIndex (frameFunctionParameters function))
    locals = [slot | slot <- frameFunctionSlots function, not (ownedType (frameSlotType slot))]
    -- A parameter arrives in its frame slot; any other local starts zeroed.
    localSlot slot
      | Set.member (slotIndex slot) parameters = ["  pudu_cell " <> localName slot <> " = " <> slotPlace slot <> ";"]
      | otherwise = ["  pudu_cell " <> localName slot <> " = {0};"]
    localName slot = "pudu_s" <> slotIndex slot
    -- A local that is only ever stored to is dead; the discard marks it read
    -- so strict compilers accept it, and the optimizer drops the stores.
    discardSlot slot = "  (void)" <> localName slot <> ";"
    slotPlace slot = "frame->slots[" <> slotIndex slot <> "]"
    rewriteLocals localMap = go (Set.empty, Set.empty) []
      where
        go seen acc [] = (seen, reverse acc)
        go seen acc (txt : rest) =
          let (seen', txt') = rewriteLine localMap seen txt
           in go seen' (txt' : acc) rest
    -- A mention followed by plain assignment, directly or through member
    -- selections (`.scalar`, `.integer.lo`), is a store; every other mention
    -- (an operand, an address, a selection through `->`) reads the local.
    isStore remaining = case Text.stripPrefix " = " (Text.dropWhile isMemberChar remaining) of
      Just value -> not ("=" `Text.isPrefixOf` value)
      Nothing -> False
    isMemberChar c = c == '.' || c == '_' || isAsciiUpper c || isAsciiLower c || isDigit c
    rewriteLine localMap seen0 txt0 = go seen0 [] txt0
      where
        needle = "frame->slots["
        needleLen = Text.length needle
        go seen parts rest = case Text.breakOn needle rest of
          (before, after)
            | Text.null after -> (seen, Text.concat (reverse (before : parts)))
            | otherwise ->
                let body = Text.drop needleLen after
                    (digits, tailPart) = Text.span (\c -> c >= '0' && c <= '9') body
                 in case Text.uncons tailPart of
                      Just (']', remaining)
                        | Just replacement <- Map.lookup digits localMap ->
                            let (mentioned, loaded) = seen
                                loaded' = if isStore remaining then loaded else Set.insert digits loaded
                             in go (Set.insert digits mentioned, loaded') (replacement : before : parts) remaining
                      _ ->
                        go seen (needle : before : parts) body
    emitBlock mode current block = do
      let (before, selected) = current
          target = frameBlockLabel block
          labelPrefix = if Set.member target targets then localLabel target <> ": " else ""
          opened = line before ("  " <> labelPrefix <> "{")
      afterInstructions <- foldM instruction (opened, selected) (frameBlockInstructions block)
      (closed, used) <- terminator mode callees identity target function afterInstructions (frameBlockTerminator block)
      pure (line closed "  }", used)

transferDeclarations :: (Int, FrameFunction) -> [Text]
transferDeclarations (identity, function) = concatMap declaration (frameFunctionBlocks function)
  where
    declaration block = case transferOperands (frameBlockTerminator block) of
      [] -> []
      moved ->
        [ "static const pudu_transfer_arg " <> transferName identity (frameBlockLabel block) <> "[] = {"
            <> Text.intercalate ", " ["{" <> textOfInt position <> ", " <> slotIndex slot <> "}" | (position, slot) <- moved]
            <> "};" ]

transferableSlot :: FrameSlot -> Bool
transferableSlot slot = frameSlotName slot `elem` [takenSlotName, "$result", "$value"]

transferOperands :: FrameTerminator -> [(Int, FrameSlot)]
transferOperands ending = case ending of
  FrameCall _ _ arguments _ _ -> movedAt 0 arguments
  FrameCallValue _ _ arguments _ _ -> movedAt 1 arguments
  _ -> []
  where
    movedAt offset arguments =
      [ (position + offset, slot)
      | (position, slot) <- zip [0 :: Int ..] arguments
      , transferableSlot slot
      , ownedType (frameSlotType slot)
      ]

{-| The receiver of an array update when it was moved out of its binding
    for this call alone. -}
takenReceiver :: FrameValue -> Maybe FrameSlot
takenReceiver value = case frameValueShape value of
  FrameArrayMethod name receiver _
    | name `elem` updatingMethods
    , transferableSlot receiver
    , ownedType (frameSlotType receiver)
    , frameSlotType receiver == frameValueType value -> Just receiver
  _ -> Nothing

{-| Array methods whose result is the receiver with one change. -}
updatingMethods :: [CoreArrayMethodName]
updatingMethods = [ArrayPushValue, ArrayPopLast, ArrayInsertAt, ArrayRemoveAt, ArrayConcatWith, ArrayReplaceAt]

transferName :: Int -> FrameLabel -> Text
transferName identity (FrameLabel label) = "pudu_transfers_" <> textOfInt identity <> "_" <> textOfInt label

transferPointer :: Int -> FrameLabel -> [(Int, FrameSlot)] -> Text
transferPointer identity label moved
  | null moved = "NULL"
  | otherwise = transferName identity label

instruction :: (EmitState, Set Text) -> FrameInstruction -> Either FrameFault (EmitState, Set Text)
instruction (state, needs) operation = case operation of
  FrameStore target value -> do
    destination <- slotText target
    (after, expression, selected) <- frameValue state value
    let kind = frameSlotType target
        required = Set.union needs selected
    if kind == CoreTextType
      then pure (line after ("      pudu_text_slot_store(&" <> destination <> ", " <> expression <> ");"),
        Set.insert "text_slot_store" required)
      else do
        emptied <- traverse slotText (takenReceiver value)
        let stored
              | ownedType kind =
                  "      { " <> cType kind <> " pudu_next = " <> expression <> "; " <> released kind destination
                    <> " " <> destination <> " = pudu_next; }"
              | otherwise = "      " <> destination <> " = " <> expression <> ";"
            -- The update helpers borrow their receiver; a moved-out receiver
            -- is dead after the call, so its reference goes before the next
            -- update tests the box for a single owner.
            emptiedLine place = "      " <> released kind place <> " " <> place <> " = NULL;"
        pure (foldl line after (stored : maybe [] (pure . emptiedLine) emptied), required)
  FrameMove target source -> do
    destination <- slotText target
    origin <- slotText source
    let kind = frameSlotType target
    if kind == CoreTextType
      then pure (line state ("      pudu_text_slot_move(&" <> destination <> ", &" <> origin <> ");"),
        Set.insert "text_slot_move" needs)
      else pure (line state ("      { " <> cType kind <> " pudu_moved = " <> origin <> "; " <> origin <> " = NULL; "
                    <> released kind destination <> " " <> destination <> " = pudu_moved; }"), needs)
  FrameRelease source -> do
    place <- slotText source
    case rawReleaseNeed (frameSlotType source) of
      Nothing -> Left (FrameFault (Just (frameSlotSpan source)) "a raw release of a value without an owned carrier")
      Just helper -> Right
        ( linesInto state
            [ "      " <> released (frameSlotType source) place
            , "      memset(&" <> place <> ", 0, sizeof frame->slots[0]);" ]
        , Set.insert helper needs )
  FramePrintLiteral _ text -> printed "print_str" (cString text <> ", " <> textOfInt (cStringBytes text))
  FramePrintUnit _ -> printed "print_str" "\"()\", 2"
  FramePrintSlot at slot -> do
    value <- slotText slot
    case frameSlotType slot of
      CoreIntegerType _ -> printed (integerHelper (frameSlotType slot) "print_int") value
      CoreFloatType _ -> printed "print_float" value
      CoreBoolType -> printed "print_bool" value
      CoreTextType -> printed "print_text" value
      CoreCharType -> printed "print_char" value
      kind | isAggregate kind -> Right
        ( line state ("      { pudu_text pudu_shown = " <> aggregateHelper "show" kind <> "(" <> value
            <> "); pudu_print_text(pudu_shown); pudu_text_release(pudu_shown); }")
        , Set.union needs (Set.fromList [aggregateNeed "show" kind, "print_text"]) )
      CoreUnitType -> printed "print_str" "\"()\", 2"
      _ -> Left (FrameFault (Just at) "an unrepresented frame print value")
  where
    printed helper arguments = Right
      (line state ("      (void)pudu_" <> helper <> "(" <> arguments <> ");"), Set.insert helper needs)

terminator :: Mode -> Callees -> Int -> FrameLabel -> FrameFunction -> (EmitState, Set Text) -> FrameTerminator
  -> Either FrameFault (EmitState, Set Text)
terminator mode callees identity blockLabel function (state, needs) ending = case ending of
  FrameJump _ target -> pure (jump state target, needs)
  FrameBranch _ slot yes no -> do
    predicate <- slotText slot
    pure (line state ("      if (" <> predicate <> ") goto " <> localLabel yes <> "; else goto " <> localLabel no <> ";"), needs)
  FrameSwitchVariant at subject cases fallback
    | not (isAggregate (frameSlotType subject)) -> Left (FrameFault (Just at) "a variant switch without an aggregate subject")
    | Set.size (Set.fromList (map fst cases)) /= length cases || any ((< 0) . fst) cases ->
        Left (FrameFault (Just at) "an invalid variant switch table")
    | otherwise -> do
        held <- slotText subject
        pure (linesInto state
          (["      switch (" <> held <> "->fields[0].scalar) {"]
            <> ["        case " <> textOfInt tag <> ": goto " <> localLabel target <> ";" | (tag, target) <- cases]
            <> ["        default: goto " <> localLabel fallback <> ";", "      }"]), needs)
  FrameCall at name arguments destination resume -> case (Map.lookup name (calleeIds callees), Map.lookup name (calleeFunctions callees)) of
    (Just callee, Just definition) | Set.member name (calleeDirect callees) -> do
      copies <- traverse copyArgument (zip [0 ..] arguments)
      stored <- case destination of
        Nothing -> Right ["        " <> orVoid (released (frameFunctionResult definition) ("pudu_answer." <> memberOf (frameFunctionResult definition)))]
        Just slot -> do
          place <- slotText slot
          -- The answer arrives retained; the destination's old value goes.
          pure [ "        " <> released (frameFunctionResult definition) place
               , "        frame->slots[" <> slotIndex slot <> "] = pudu_answer;" ]
      let (afterSite, index) = callDepthSite state at
          moved = transferOperands ending
          transferArgs = transferPointer identity blockLabel moved
          transferCount = textOfInt (length moved)
          call = linesInto (linesInto afterSite copies)
            ([ "      if (pudu_frame_depth > " <> textOfInt callDepthLimit <> ") pudu_fail(&pudu_sites[" <> textOfInt index <> "]);"
             , "      pudu_frame_depth += 1;"
             , "      {"
             , "        pudu_cell pudu_answer = pudu_direct_" <> textOfInt callee <> "(frame->arguments, " <> transferArgs <> ", " <> transferCount <> ");" ]
             <> stored
             <> [ "      }", "      pudu_frame_depth -= 1;" ])
      pure (jump call resume, Set.union needs (Set.fromList ["site", "colored", "fail"]))
    (Just _, _) | Running <- mode -> Left (FrameFault (Just at) "a direct body calling a function on the heap path")
    (Nothing, _) -> Left (FrameFault (Just at) "an unknown generated frame callee")
    (Just callee, _) -> do
      copies <- traverse copyArgument (zip [0 ..] arguments)
      target <- case destination of
        Nothing -> Right []
        Just slot -> do
          _ <- slotText slot
          pure [", .has_destination = 1, .destination = " <> slotIndex slot]
      let (afterSite, index) = callDepthSite state at
          moved = transferOperands ending
          transferFields = if null moved then ""
            else ", .transfer_args = " <> transferPointer identity blockLabel moved
              <> ", .transfer_count = " <> textOfInt (length moved)
          afterCopies = linesInto afterSite copies
          afterResume = line afterCopies ("      frame->pc = " <> labelText resume <> ";")
          result = "      return (pudu_step){.kind = PUDU_CALL, .function = " <> textOfInt callee
            <> ", .argument_count = " <> textOfInt (length arguments)
            <> transferFields <> foldMap id target <> ", .call_site = &pudu_sites[" <> textOfInt index <> "]};"
      pure (line afterResume result, Set.union needs (Set.fromList ["site", "colored", "fail"]))
  -- The dispatcher passes the closure only to a lifted body.
  FrameCallValue at _ _ _ _ | Running <- mode ->
    Left (FrameFault (Just at) "a direct body calling through a function value")
  FrameCallValue at closure arguments destination resume -> do
    callee <- slotText closure
    copies <- traverse copyArgument (zip [0 ..] (closure : arguments))
    target <- case destination of
      Nothing -> Right []
      Just slot -> do
        _ <- slotText slot
        pure [", .has_destination = 1, .destination = " <> slotIndex slot]
    let (afterSite, index) = callDepthSite state at
        moved = transferOperands ending
        transferFields = if null moved then ""
          else ", .transfer_args = " <> transferPointer identity blockLabel moved
            <> ", .transfer_count = " <> textOfInt (length moved)
        afterCopies = linesInto afterSite copies
        afterResume = line afterCopies ("      frame->pc = " <> labelText resume <> ";")
        result = "      return (pudu_step){.kind = PUDU_CALL, .closure_call = 1, .function = (size_t)" <> callee <> "->fields[0].scalar"
          <> ", .argument_count = " <> textOfInt (1 + length arguments)
          <> transferFields <> foldMap id target <> ", .call_site = &pudu_sites[" <> textOfInt index <> "]};"
    pure (line afterResume result, Set.union needs (Set.fromList ["site", "colored", "fail"]))
  FrameReturn _ payload -> do
    result <- case frameFunctionResult function of
      CoreUnitType -> Right Nothing
      CoreNeverType -> Right Nothing
      resultType -> case cellMember resultType of
        Nothing -> Left (FrameFault Nothing "an unrepresented frame return type")
        Just member -> do
          expression <- maybe (Right (zeroValue resultType)) slotText payload
          -- The frame releases its slots after this, so the result keeps its own reference.
          let (returned, wanted) = retained resultType expression
          pure (Just ("." <> member <> " = " <> returned, wanted))
    let (field, extra) = maybe ("", []) id result
        returned = case (mode, result) of
          (Running, Just (value, _)) -> "      return (pudu_cell){" <> value <> "};"
          (Running, Nothing) -> "      return (pudu_cell){0};"
          (Suspending, _) -> "      return (pudu_step){.kind = PUDU_RETURN" <> (if field == "" then "" else ", .result = {" <> field <> "}") <> "};"
    pure (line state returned, Set.union needs (Set.fromList extra))
  FrameFailText at code help message computed -> do
    text <- slotText message
    helpText <- traverse slotText computed
    let (after, index) = textFailureSite state at code help
        call = case helpText of
          Nothing -> "      pudu_fail_text(&pudu_sites[" <> textOfInt index <> "], " <> text <> ");"
          Just extra -> "      pudu_fail_text_help(&pudu_sites[" <> textOfInt index <> "], " <> text <> ", " <> extra <> ");"
    pure (linesInto after
      [ call
      , invalid ]
      , Set.union needs (Set.fromList ["site", "colored", "fail", maybe "fail_text" (const "fail_text_help") helpText]))
  FrameFailCaller _ code help message -> do
    text <- slotText message
    pure (linesInto state
      [ "      pudu_fail_text_caller(frame->call_site, " <> cString code <> ", " <> maybe "NULL" cString help <> ", " <> text <> ");"
      , invalid ]
      , Set.union needs (Set.fromList ["site", "colored", "fail", "fail_text", "fail_text_caller"]))
  FrameOperatorFailure at message ->
    let (after, index) = operatorFailureSite state at message
     in pure (linesInto after
          [ "      pudu_fail(&pudu_sites[" <> textOfInt index <> "]);"
          , invalid ]
        , Set.union needs (Set.fromList ["site", "colored", "fail"]))
  where
    jump current target = line current ("      goto " <> localLabel target <> ";")
    -- A failure helper does not return; a direct body has no step to report.
    invalid = case mode of
      Suspending -> "      return (pudu_step){.kind = PUDU_INVALID};"
      Running -> "      abort();"
    orVoid statement = if statement == "" then "(void)pudu_answer;" else statement
    memberOf kind = maybe "integer" id (cellMember kind)
    copyArgument (index, slot) = do
      _ <- slotText slot
      pure ("      frame->arguments[" <> textOfInt index <> "] = frame->slots[" <> slotIndex slot <> "];")
slotIndex :: FrameSlot -> Text
slotIndex slot = case frameSlotId slot of FrameSlotId identity -> textOfInt identity

labelText :: FrameLabel -> Text
labelText (FrameLabel identity) = textOfInt identity

localLabel :: FrameLabel -> Text
localLabel target = "pudu_block_" <> labelText target

linesInto :: EmitState -> [Text] -> EmitState
linesInto = foldl' line

rawReleaseNeed :: CoreType -> Maybe Text
rawReleaseNeed CoreTextType = Just "text_release"
rawReleaseNeed (CoreIntegerType kind) | isBigInteger kind = Just "big_release"
rawReleaseNeed CoreDecimalType = Just "dec_release"
rawReleaseNeed kind | isAggregate kind = Just (aggregateNeed "drop" kind)
rawReleaseNeed _ = Nothing
