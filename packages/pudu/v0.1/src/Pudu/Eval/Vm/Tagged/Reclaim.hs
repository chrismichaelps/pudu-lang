{-| @Eval.Vm.Tagged.Reclaim — Layer 2: gives back what a loop's turn took from
    the arena once nothing outside the turn can still read it, so a loop's
    memory does not grow with its turns. -}
module Pudu.Eval.Vm.Tagged.Reclaim
  ( Turn
  , closeTurn
  , openTurn
  ) where

import Data.Bits (shiftR, (.&.))
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Word (Word16, Word64, Word8)
import Pudu.Eval.Vm.Tagged.Isa
import Pudu.Eval.Vm.Tagged.Kind (isCopiedKind)
import Pudu.Eval.Vm.Tagged.State

{-| A loop about to be lowered: the instruction kept for its mark, the register
    the mark goes to, and the first register that is the loop's own. -}
data Turn = Turn
  { turnSlot :: !Int
  , turnMark :: !Word16
  , turnOwn :: !Word16
  }

-- | Reserves the mark just before a loop's head; until used it only falls through.
openTurn :: TState -> Maybe (Turn, TState)
openTurn st = do
  (mark, st1) <- tAlloc st
  let slot = tPc st1
  pure (Turn slot mark (fromIntegral (tNextReg st1)), tEmit Nothing opJmp 0 0 (fromIntegral (slot + 1)) st1)

{-| Ends a turn whose body began at `from`. The state must stand where
    `continue` lands, so a turn cut short gives its memory back too. -}
closeTurn :: Layout -> Turn -> Int -> TState -> TState
closeTurn layout turn from st
  | takes && all harmless body =
      tEmit Nothing opArenaReset 0 (turnMark turn) 0
        (tReplace (turnSlot turn) (encodeInsn opArenaMark (turnMark turn) 0 0) st)
  | otherwise = st
 where
  body = take (tPc st - from) (tRevCode st)
  takes = any ((`Set.member` allocatingOps) . operation) body
  harmless word
    | Set.member op sharingOps = False
    | Set.member op registerFree = True
    | Set.member op containerOps = own (target word)
    | Set.member op innerOps = own (target word) && own (source word)
    | otherwise = own (target word) || Set.member (target word) copied || Just (target word) == answer
   where
    op = operation word
    own = (>= turnOwn turn)
  -- A write of the answer is followed by the jump that leaves the loop.
  answer = fst <$> tReturnDst st
  -- The named registers a write fills whole, with nothing behind them.
  copied = Set.fromList [fromIntegral pos | entry@(pos, _) <- Map.elems layout, isCopiedKind (kindOf st entry)]

operation :: Word64 -> Word8
operation word = fromIntegral (word .&. 0xFF)

target :: Word64 -> Word16
target word = fromIntegral ((word `shiftR` 8) .&. 0xFFFF)

-- | The register an instruction reads first.
source :: Word64 -> Word16
source word = fromIntegral ((word `shiftR` 24) .&. 0xFFFF)

{-| Writes into the array or record of their first register. A register of the
    turn's own is written only once nothing else holds its storage, so the
    storage was made in the turn and ends with it. -}
containerOps :: Set Word8
containerOps = Set.fromList [opSetField, opArraySet, opArrayPush, opArrayCopy, opArrayOwn, opPutItem, opPutField]

-- | Reads that give the read part storage of its own, inside the second register's value.
innerOps :: Set Word8
innerOps = Set.fromList [opOwnItem, opOwnField]

{-| Instructions that may leave a reference to the turn's memory in a map,
    whose table is built where the map stands, and calls, whose instructions
    are not the body's. -}
sharingOps :: Set Word8
sharingOps = Set.fromList [opMapGet, opMapContains, opMapInsert, opMapRemove, opCall]

-- | Instructions whose first operand is not a register they write.
registerFree :: Set Word8
registerFree = Set.fromList [opJmp, opJz, opJnz, opLoopBack, opShiftCheck, opArenaReset]
