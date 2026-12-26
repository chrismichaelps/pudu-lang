{-| @Eval.Vm.Tagged.State — Layer 1: the planner's state while it lowers a
    region to tagged bytecode, the finished region, and the `Emitter` record
    through which statement, branch, call and aggregate lowering reach each
    other without importing each other. -}
module Pudu.Eval.Vm.Tagged.State
  ( CallSite (..)
  , Emitted
  , Emitter (..)
  , Layout
  , Inlined (..)
  , Reached (..)
  , Returned (..)
  , SelfCall (..)
  , TState (..)
  , TaggedConst (..)
  , TaggedRegion (..)
  , borrow
  , finishRegion
  , skipPart
  , holdAcross
  , initTState
  , isOwned
  , isPinned
  , heldTwice
  , keptField
  , keptItem
  , kindOf
  , lend
  , markWrite
  , nextTurn
  , outOfLoop
  , pin
  , refine
  , relying
  , tAlloc
  , tAllocRun
  , tChecked
  , tConst
  , tEmit
  , tHalt
  , tNaming
  , tNumbered
  , tPatchAll
  , tPatchJump
  , tReplace
  , withLoopScope
  ) where

import Data.Bits ((.&.))
import Data.ByteString (ByteString)
import qualified Data.ByteString.Internal as ByteString
import Data.Int (Int64)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe)
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Data.Word (Word16, Word64, Word8)
import Foreign.Marshal.Array (pokeArray)
import Foreign.Ptr (castPtr)
import Foreign.Storable (sizeOf)
import Pudu.Diagnostic (Call)
import Pudu.Diagnostic.Arithmetic (CheckedOperation)
import Pudu.Eval.Env (Evaluator)
import Pudu.Eval.Value (Value)
import Pudu.Eval.Vm.Tagged.Isa (allocatingOps, encodeInsn, namedFloat, namedScalar, naming, opHalt, opJmp, opMov, opArrayGet, opGetField, opKeepField, opKeepItem, withoutOwning)
import Pudu.Eval.Vm.Tagged.Kind (hasPending, TaggedKind (..), isCopiedKind, sharesStorage)
import Pudu.Eval.Vm.Tagged.Reason (expressionAssigns)
import Pudu.Frontend.Syntax.Located (Located)
import Pudu.Frontend.Syntax.Tree (Block, Expression)
import Pudu.IntegerLiteral (IntegerKind)
import Pudu.Source (Span)

-- | Each name in scope, with its register and the kind it was planned at.
type Layout = Map Text (Int, TaggedKind)

-- | A lowered expression: the register holding it, its kind, the state after.
type Emitted = (Word16, TaggedKind, TState)

data TaggedConst
  = CInt !Int64
  | CFloat !Word64
  -- ^ A 64-bit float by its bits, so two zeros stay two constants.
  | CBool !Bool
  | CStr !Text
  | CArray ![TaggedConst]
  deriving stock (Eq, Ord)

{-| `tOuter` are the registers packed from outer bindings; `tWrites` the ones
    the region assigns, written back on success. `tRefined` holds the kind a
    register reached after planning saw a pending part filled. `tBorrowed`
    registers share storage with another name or a constant and are never
    mutated in place; `tShared` are those of them whose sharing outlasts the
    call being lowered, where one lent for the call's length does not. `tPinned` registers are read by another name or a
    constant directly, so their storage may not even be replaced. `tChecks` maps an instruction to the integer kind and
    operation its fault reports. `tInlined` lists each called name the plan
    inlined, with the body it found, so a kept plan can be checked against
    what the name holds on a later entry. `tSelf` is set while a function
    body is planned, and `tCallSites` gathers its calls to itself. -}
data TState = TState
  { tRevCode :: ![Word64]
  , tPc :: !Int
  , tNextReg :: !Int
  , tSpans :: !(Map Int (Span, [Call]))
  , tWithin :: ![Call]
  -- ^ The calls whose bodies are being lowered in place, innermost first.
  , tOuter :: !(Set Word16)
  , tWrites :: !(Set Word16)
  , tConsts :: !(Map TaggedConst Word16)
  , tBreaks :: ![Int]
  , tContinues :: ![Int]
  , tInlineDepth :: !Int
  , tAllowCtrl :: !Bool
  , tReturnDst :: !(Maybe (Word16, Maybe TaggedKind))
  , tReturnJumps :: ![Int]
  , tRefined :: !(Map Word16 TaggedKind)
  , tBorrowed :: !(Set Word16)
  , tShared :: !(Set Word16)
  , tPinned :: !(Set Word16)
  , tGuards :: !(Map Word16 (Word16, Word16))
  -- ^ For a register that may be shared, the one that is not zero while it has
  -- storage of its own, and one that holds zero.
  , tCopied :: !(Set Word16)
  -- ^ Registers copied before a write for want of a guard.
  , tChecks :: !(Map Int (IntegerKind, CheckedOperation))
  , tInlined :: ![Inlined]
  , tScoped :: !Bool
  -- ^ Whether the body being lowered has a declaring scope, whose scalars no loop changes.
  , tSelf :: !(Maybe SelfCall)
  , tCallSites :: ![CallSite]
  , tSkipped :: !Bool
  -- ^ Whether a part was left out because what it reads has a pending kind.
  }

{-| A called name a plan lowered in place: the span of the body it found, and
    the names that body was found to read, each in the body's own scope.
    `Held` is a scalar or a variant the body reads, planned as what it was. -}
data Inlined = Inlined !Reached !(Maybe Span) ![Inlined] | Held !Text !Value
  deriving stock Eq

-- | Notes a name the plan relies on, once however often the body reads it.
relying :: Inlined -> TState -> TState
relying found st
  | found `elem` tInlined st = st
  | otherwise = st{tInlined = found : tInlined st}

-- | How a called body was reached: by a name in scope, or by a method's key.
data Reached = ByName !Text | ByMethod !Text
  deriving stock Eq

{-| The function a region is the body of: calls to its name run the region
    again in a new frame. `selfShared` are the registers every frame holds
    the same constant in; a call copies them into the new frame. -}
data SelfCall = SelfCall
  { selfName :: !Text
  , selfBody :: !Span
  , selfParams :: ![TaggedKind]
  , selfResult :: !TaggedKind
  , selfShared :: ![Word16]
  }

{-| A call whose argument moves and CALL wait for the frame width: the pc of
    the CALL, the register taking the answer, and the arguments in order. -}
data CallSite = CallSite !Int !Word16 ![Word16]

data Emitter = Emitter
  { emExpr :: Layout -> Located Expression -> TState -> Evaluator (Maybe Emitted)
  , emBlock :: Layout -> Located Block -> TState -> Evaluator (Maybe (Layout, TState))
  , emBlockVal :: Layout -> Located Block -> TState -> Evaluator (Maybe Emitted)
  , emStmt :: Layout -> Located Expression -> TState -> Evaluator (Maybe TState)
  }

{-| A loop's `return`: the register telling whether it was reached, and the
    one holding its value with the value's kind, or no kind for a bare one. -}
data Returned = Returned !Int !Int !(Maybe TaggedKind)

data TaggedRegion = TaggedRegion
  { trProgram :: ~ByteString
  -- ^ The instructions as the engine reads them, laid out at the first run.
  , trRegCount :: !Int
  , trSpans :: !(Map Int (Span, [Call]))
  -- ^ What an instruction that can fault stands for, and the calls lowered in
  -- place around it, innermost first.
  , trSpan :: !Span
  , trWritten :: ![(Int, Text, TaggedKind)]
  , trWrittenNames :: !(Set Text)
  , trConsts :: ![(Int, TaggedConst)]
  , trNeedsArena :: !Bool
  , trChecks :: !(Map Int (IntegerKind, CheckedOperation))
    -- | Each called name the plan inlined, with the body it found there.
  , trInlined :: ![Inlined]
    -- | A function body's answer kind, read from register 0; a loop has none.
  , trResult :: !(Maybe TaggedKind)
    -- | Where a loop that returns from its function leaves whether it did and with what.
  , trReturned :: !(Maybe Returned)
  }

-- | A fresh state whose first `outer` registers hold the packed bindings.
initTState :: Int -> Int -> TState
initTState outer baseRegs =
  TState
    { tRevCode = []
    , tPc = 0
    , tNextReg = baseRegs
    , tSpans = Map.empty
    , tWithin = []
    , tOuter = Set.fromList (map fromIntegral [0 .. outer - 1])
    , tWrites = Set.empty
    , tConsts = Map.empty
    , tBreaks = []
    , tContinues = []
    , tInlineDepth = 4
    , tAllowCtrl = True
    , tReturnDst = Nothing
    , tReturnJumps = []
    , tRefined = Map.empty
    , tBorrowed = Set.empty
    , tShared = Set.empty
    , tPinned = Set.empty
    , tGuards = Map.empty
    , tCopied = Set.empty
    , tChecks = Map.empty
    , tInlined = []
    , tScoped = False
    , tSelf = Nothing
    , tCallSites = []
    , tSkipped = False
    }

registerLimit :: Int
registerLimit = 4096

tAlloc :: TState -> Maybe (Word16, TState)
tAlloc st
  | tNextReg st >= registerLimit = Nothing
  | otherwise = Just (fromIntegral (tNextReg st), st{tNextReg = tNextReg st + 1})

-- | `count` consecutive registers, as MAKE_RECORD reads its fields.
tAllocRun :: Int -> TState -> Maybe (Word16, TState)
tAllocRun count st
  | tNextReg st + count > registerLimit = Nothing
  | otherwise = Just (fromIntegral (tNextReg st), st{tNextReg = tNextReg st + count})

-- | A shared register holding a constant; aggregate constants are borrowed.
tConst :: TaggedConst -> TState -> Maybe (Word16, TState)
tConst c st = case Map.lookup c (tConsts st) of
  Just reg -> Just (reg, st)
  Nothing -> do
    (reg, st1) <- tAlloc st
    let shared = case c of
          CArray _ -> Set.insert reg (tBorrowed st1)
          _ -> tBorrowed st1
        pinned = case c of
          CArray _ -> Set.insert reg (tPinned st1)
          _ -> tPinned st1
    pure (reg, st1{tConsts = Map.insert c reg (tConsts st1), tBorrowed = shared, tPinned = pinned})

tEmit :: Maybe Span -> Word8 -> Word16 -> Word16 -> Word16 -> TState -> TState
tEmit mSp op dst s1 s2 st =
  let pc = tPc st
      spans = maybe (tSpans st) (\s -> Map.insert pc (s, tWithin st) (tSpans st)) mSp
   in st{tRevCode = encodeInsn op dst s1 s2 : tRevCode st, tPc = pc + 1, tSpans = spans}

-- | Has the instruction just emitted say that it reads a value of this kind.
tNaming :: TaggedKind -> TState -> TState
tNaming kind st = case (tRevCode st, kind) of
  (word : before, KindFloat) -> st{tRevCode = naming namedFloat word : before}
  (word : before, _) | isWord -> st{tRevCode = naming namedScalar word : before}
  _ -> st
 where
  isWord = case kind of
    KindInt _ -> True
    KindBool -> True
    KindChar -> True
    _ -> False

-- | Has the instruction just emitted name a function by its number.
tNumbered :: Word8 -> TState -> TState
tNumbered number st = case tRevCode st of
  word : before -> st{tRevCode = naming number word : before}
  [] -> st

-- | An instruction whose fault reports `kind` and `operation`.
tChecked :: Span -> IntegerKind -> CheckedOperation -> Word8 -> Word16 -> Word16 -> Word16 -> TState -> TState
tChecked sp kind operation op dst s1 s2 st =
  let st1 = tEmit (Just sp) op dst s1 s2 st
   in st1{tChecks = Map.insert (tPc st) (kind, operation) (tChecks st1)}

tPatchJump :: Int -> Word8 -> Word16 -> Int -> TState -> TState
tPatchJump patchPc op s1 targetPc = tReplace patchPc (encodeInsn op 0 s1 (fromIntegral targetPc))

-- | Puts another instruction where one was emitted.
tReplace :: Int -> Word64 -> TState -> TState
tReplace pc word st = st{tRevCode = replaceAt (tPc st - 1 - pc) word (tRevCode st)}
 where
  replaceAt 0 v (_ : xs) = v : xs
  replaceAt n v (x : xs) = x : replaceAt (n - 1 :: Int) v xs
  replaceAt _ _ [] = []

-- | Points every unconditional jump at `pcs` to `target`.
tPatchAll :: [Int] -> Int -> TState -> TState
tPatchAll pcs target st = foldl (\acc pc -> tPatchJump pc opJmp 0 target acc) st pcs

{-| Plans a loop body with its own break and continue lists, then patches
    them to `exitPc` and `continuePc` as `finish` reports them. -}
withLoopScope
  :: TState
  -> (TState -> Evaluator (Maybe (TState, Int, Int)))
  -> Evaluator (Maybe TState)
withLoopScope st body = do
  let prevBreaks = tBreaks st
      prevContinues = tContinues st
      prevCtrl = tAllowCtrl st
  ran <- body st{tBreaks = [], tContinues = [], tAllowCtrl = True}
  pure $ do
    (st1, exitPc, continuePc) <- ran
    let st2 = tPatchAll (tContinues st1) continuePc (tPatchAll (tBreaks st1) exitPc st1)
    pure st2{tBreaks = prevBreaks, tContinues = prevContinues, tAllowCtrl = prevCtrl}

-- | The kind a register holds now, after any refinement planning made.
kindOf :: TState -> (Int, TaggedKind) -> TaggedKind
kindOf st (pos, kind) = Map.findWithDefault kind (fromIntegral pos) (tRefined st)

{-| Goes on without a part that could not be lowered while some name holds a
    pending kind: what follows may show the kind, and the loop is then lowered
    again with it. A lowering that left a part out is never the one that runs. -}
skipPart :: Layout -> TState -> Maybe TState
skipPart layout st
  | any (hasPending . kindOf st) (Map.elems layout) = Just st{tSkipped = True}
  | otherwise = Nothing

refine :: Word16 -> TaggedKind -> TState -> TState
refine reg kind st = st{tRefined = Map.insert reg kind (tRefined st)}

markWrite :: Word16 -> TState -> TState
markWrite reg st
  | Set.member reg (tOuter st) = st{tWrites = Set.insert reg (tWrites st)}
  | otherwise = st

-- | Registers sharing storage with another name from here on.
borrow :: [Word16] -> TState -> TState
borrow regs st = foldl unguard (lend regs st{tShared = foldr Set.insert (tShared st) regs}) regs
 where
  unguard cur reg = maybe cur (`unset` cur) (Map.lookup reg (tGuards cur))
  unset (guard, rZero) = tEmit Nothing opMov guard rZero 0

{-| A guard for a register the loop begun in this state writes while it may be
    shared: it says no copy was made yet, and holds until the loop ends. -}
guardFor :: TState -> Word16 -> TState
guardFor st reg = fromMaybe st $ do
  (guard, st1) <- tAlloc st
  (rZero, st2) <- tConst (CInt 0) st1
  pure (tEmit Nothing opMov guard rZero 0 st2){tGuards = Map.insert reg (guard, rZero) (tGuards st2)}

{-| The state after a loop begun in `before`. Its guards end with it, and the
    registers they were for count as copied, so a loop around it guards them
    itself and the copy is made once for all its turns. -}
outOfLoop :: TState -> TState -> TState
outOfLoop before ended = ended
  { tGuards = tGuards before
  , tCopied = Set.union (tCopied ended) (Map.keysSet (Map.difference (tGuards ended) (tGuards before)))
  }

-- | An emitted value that something else holds too, from here on.
heldTwice :: Emitted -> Emitted
heldTwice (reg, kind, st) = (reg, kind, if sharesStorage kind then borrow [reg] st else st)

-- | How a field or an element is read into a register that keeps it.
keptField, keptItem :: TaggedKind -> Word8
keptField kind = if sharesStorage kind then opKeepField else opGetField
keptItem kind = if sharesStorage kind then opKeepItem else opArrayGet

-- | Registers shared only while a called body is lowered.
lend :: [Word16] -> TState -> TState
lend regs st = st{tBorrowed = foldr Set.insert (tBorrowed st) regs}

{-| The state a loop's next turn begins in, when it is not the one its body was
    lowered from: `ended` left a register shared that `start` had as owned, or
    filled a pending part of a kind, or copied a register at every write that
    a guard would have copied once. `Nothing` when a turn leaves both as it
    found them, so one lowering is right for every turn. -}
nextTurn :: Layout -> TState -> TState -> Maybe TState
nextTurn layout start ended
  | null late && Map.null filled && Map.size (tGuards guarded) == Map.size (tGuards start) = Nothing
  | otherwise = Just (borrow late guarded{tRefined = Map.union filled (tRefined start)})
 where
  outlives reg = fromIntegral reg < tNextReg start
  guarded = foldl guardFor start (filter outlives (Set.toList (Set.difference (tCopied ended) (Map.keysSet (tGuards start)))))
  late = filter outlives (Set.toList (Set.difference (tShared ended) (tBorrowed start)))
  filled = Map.filterWithKey (\reg kind -> outlives reg && Map.lookup reg known /= Just kind) (tRefined ended)
  known = Map.union (tRefined start) (Map.fromList [(fromIntegral pos, kind) | (pos, kind) <- Map.elems layout])

-- | Whether the register's storage may be changed in place.
isOwned :: Word16 -> TState -> Bool
isOwned reg st = not (Set.member reg (tBorrowed st))

-- | Registers other names read directly: shared, and also never given new storage.
pin :: [Word16] -> TState -> TState
pin regs st = lend regs st{tPinned = foldr Set.insert (tPinned st) regs}

-- | Whether the register may be given storage of its own before a write.
isPinned :: Word16 -> TState -> Bool
isPinned reg st = Set.member reg (tPinned st)

-- | Instruction words in memory, one after another.
laidOut :: Int -> [Word64] -> ByteString
laidOut count code = ByteString.unsafeCreate (count * sizeOf (0 :: Word64)) $ \target -> pokeArray (castPtr target) code

{-| Ends a region's code with the registers read when it is done: those before
    `readBack`, and one more. Compiled code writes no other register back. -}
tHalt :: Int -> Word16 -> TState -> TState
tHalt readBack more = tEmit Nothing opHalt (fromIntegral readBack) more 0

finishRegion :: Span -> Layout -> TState -> Maybe TaggedRegion
finishRegion sp layout st
  | tPc st >= 65535 || tSkipped st = Nothing
  | otherwise =
      let written =
            [ (pos, nm, kindOf st (pos, k))
            | (nm, (pos, k)) <- Map.toAscList layout
            , Set.member (fromIntegral pos) (tWrites st)
            ]
       in Just
            TaggedRegion
              { trProgram = laidOut (tPc st) (reverse (withoutOwning (tRevCode st)))
              , trRegCount = tNextReg st
              , trSpans = tSpans st
              , trSpan = sp
              , trWritten = written
              , trWrittenNames = Set.fromList [nm | (_, nm, _) <- written]
              , trConsts = [(fromIntegral r, c) | (c, r) <- Map.toList (tConsts st)]
              , trNeedsArena = any (\w -> Set.member (fromIntegral (w .&. 0xFF)) allocatingOps) (tRevCode st)
              , trChecks = tChecks st
              , trInlined = tInlined st
              , trResult = Nothing
              , trReturned = Nothing
              }

{-| An operand already evaluated, kept against the operands evaluated after it.
    When one of those assigns a name, the value moves to a fresh register
    first, so rebinding its name leaves the operand as it was read. An
    aggregate's source register is borrowed as well: the copy shares its
    storage, which must then not be written in place. -}
holdAcross :: [Located Expression] -> Emitted -> Maybe Emitted
holdAcross later emitted@(r, kind, st)
  | all (Set.null . expressionAssigns) later = Just emitted
  | otherwise = do
      (kept, st1) <- tAlloc st
      let st2 = tEmit Nothing opMov kept r 0 st1
      pure (kept, kind, if isCopiedKind kind then st2 else borrow [r, kept] st2)
