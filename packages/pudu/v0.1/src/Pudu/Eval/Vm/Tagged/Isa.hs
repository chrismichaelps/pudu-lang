{-| @Eval.Vm.Tagged.Isa — Layer 0: the tagged VM's opcode numbers, fault codes,
    range codes and instruction word layout, matching `cbits/vm/pudu_vm_isa.h`. -}
module Pudu.Eval.Vm.Tagged.Isa
  ( encodeInsn
  , namedFloat, namedScalar, naming
  , opHalt, opMov, opAdd, opSub, opMul, opDiv, opRem, opNeg
  , opCmpLt, opCmpLe, opCmpGt, opCmpGe, opCmpEq, opCmpNe, opNot
  , opJz, opJnz, opJmp, opLoopBack
  , opBitAnd, opBitOr, opBitXor, opBitNot, opShl, opShr
  , opFadd, opFsub, opFmul, opFdiv, opFneg, opFcmpLt, opFcmpLe, opFcmpEq
  , opCall, opRet
  , opMakeRecord, opGetField, opSetField, opArrayGet, opArrayLen, opStrLen, opStrEq, opArraySet, opArrayPush
  , opMakeVariant, opGetTag, opGetPayload, opGetVariantField
  , opViewItem, opViewField, opKeepItem, opKeepField, opOwnItem, opOwnField, opPutItem, opPutField
  , withoutOwning
  , opCheckRange, opWrap, opShiftCheck, opUadd, opUsub, opUmul, opUdiv, opUrem, opUcmpLt, opUcmpLe, opUshr
  , opMapGet, opMapInsert, opMapContains, opMapRemove, opMapSize
  , opArrayCopy, opFsqrt, opFabs, opRound, opIntToFloat, opFloatToInt, opFloatBits, opBitsFloat, opMath
  , opArrayOwn, opArrayPop, opBytesAt, opStrConcat, opVariantEq
  , opStrOf, opStrPut, opStrScalars, opStrToInt, opArenaMark, opArenaReset
  , textSigned, textUnsigned, textBool, textCharacter
  , allocatingOps
  , faultDivideByZero, faultOverflowAdd, faultOverflowSubtract, faultOverflowMultiply
  , faultOverflowDivide, faultOverflowNegate, faultStepLimit, faultIndex, faultOutOfMemory
  , faultStackOverflow, faultRange, faultShiftNegative, faultShiftWide
  , valueBool, valueInt, valueFloat, valueStr, valueBytes, valueArray, valueRecord, valueVariant, valueMap
  , slotBytes, mapSlotBytes, mapHeaderBytes
  ) where

import Data.Bits (complement, shiftL, (.&.), (.|.))
import Data.Int (Int32)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Word (Word16, Word32, Word64, Word8)

encodeInsn :: Word8 -> Word16 -> Word16 -> Word16 -> Word64
encodeInsn op dst s1 s2 =
  fromIntegral op
    .|. (fromIntegral dst `shiftL` 8)
    .|. (fromIntegral s1 `shiftL` 24)
    .|. (fromIntegral s2 `shiftL` 40)

-- | What a value read out of an aggregate is, when it is one word.
namedScalar, namedFloat :: Word8
namedScalar = 1
namedFloat = 2

-- | An instruction that says what it reads, so compiled code may keep it in a hardware register.
naming :: Word8 -> Word64 -> Word64
naming named word = word .|. (fromIntegral named `shiftL` 56)

opHalt, opMov, opAdd, opSub, opMul, opDiv, opRem, opNeg :: Word8
opHalt = 0
opMov = 2
opAdd = 3
opSub = 4
opMul = 5
opDiv = 6
opRem = 7
opNeg = 8

opCmpLt, opCmpLe, opCmpGt, opCmpGe, opCmpEq, opCmpNe, opNot :: Word8
opCmpLt = 9
opCmpLe = 10
opCmpGt = 11
opCmpGe = 12
opCmpEq = 13
opCmpNe = 14
opNot = 15

opJz, opJnz, opJmp, opLoopBack :: Word8
opJz = 16
opJnz = 17
opJmp = 18
opLoopBack = 19

opBitAnd, opBitOr, opBitXor, opBitNot, opShl, opShr :: Word8
opBitAnd = 20
opBitOr = 21
opBitXor = 22
opBitNot = 23
opShl = 24
opShr = 25

opFadd, opFsub, opFmul, opFdiv, opFneg, opFcmpLt, opFcmpLe, opFcmpEq :: Word8
opFadd = 26
opFsub = 27
opFmul = 28
opFdiv = 29
opFneg = 30
opFcmpLt = 31
opFcmpLe = 32
opFcmpEq = 33

{-| CALL moves to a window `src1` registers further on, which every frame of
    the region is wide, and jumps to `src2`; RET hands `src1` back to the
    caller's `dst`, or ends the run with it in register 0. -}
opCall, opRet :: Word8
opCall = 34
opRet = 36

opMakeRecord, opGetField, opSetField, opArrayGet, opArrayLen, opStrLen, opStrEq, opArraySet, opArrayPush :: Word8
opMakeRecord = 37
opGetField = 38
opSetField = 39
opArrayGet = 40
opArrayLen = 41
opStrLen = 42
opStrEq = 43
opArraySet = 44
opArrayPush = 47

opMakeVariant, opGetTag, opGetPayload :: Word8
opMakeVariant = 48
opGetTag = 49
opGetPayload = 50

opCheckRange, opWrap, opShiftCheck, opUadd, opUsub, opUmul, opUdiv, opUrem, opUcmpLt, opUcmpLe, opUshr :: Word8
opCheckRange = 51
opWrap = 52
opShiftCheck = 53
opUadd = 54
opUsub = 55
opUmul = 56
opUdiv = 57
opUrem = 58
opUcmpLt = 59
opUcmpLe = 60
opUshr = 61

opMapGet, opMapInsert, opMapContains, opMapRemove, opMapSize :: Word8
opMapGet = 62
opMapInsert = 63
opMapContains = 64
opMapRemove = 65
opMapSize = 66

-- | Drops the last item of an owned array in place; an empty array stays empty.
opArrayPop :: Word8
opArrayPop = 67

-- | Joins two strings; the left grows in place when it ends at the arena's top.
opStrConcat :: Word8
opStrConcat = 68

-- | Copies the items of an array or record register into the arena, so it owns its storage.
opArrayCopy :: Word8
opArrayCopy = 69

{-| `opArrayCopy` unless the guard in its first operand says the register has
    had storage of its own since anything last shared it. -}
opArrayOwn :: Word8
opArrayOwn = 90

{-| Functions of floats: the square root and absolute value, ROUND by the way
    its last operand names, conversions between a number and a float and
    between a float and its bits, and MATH, which names a library function. -}
opFsqrt, opFabs, opRound, opIntToFloat, opFloatToInt, opFloatBits, opBitsFloat, opMath :: Word8
opFsqrt = 45
opFabs = 46
opRound = 91
opIntToFloat = 92
opFloatToInt = 93
opFloatBits = 94
opBitsFloat = 95
opMath = 96

-- | The byte at an index as an Option, and whether two variants are the same.
opBytesAt, opVariantEq :: Word8
opBytesAt = 70
opVariantEq = 71

{-| The first of the instructions that write a scalar after a string, one for
    each form in the order of the forms' numbers. -}
opStrPut :: Word8
opStrPut = 86

-- | A scalar as text, the characters in a string, and the arena's top kept and brought back.
opStrOf, opStrScalars, opArenaMark, opArenaReset :: Word8
opStrOf = 72
opStrScalars = 73
opArenaMark = 74
opArenaReset = 75

-- | A part of a variant, from the storage its slot points at.
opGetVariantField :: Word8
opGetVariantField = 76

-- | The whole number a string spells, as an Option.
opStrToInt :: Word8
opStrToInt = 77

{-| Reads and writes of an array or record inside another. A slot is marked while
    nothing else points at its storage: VIEW reads it for a read that ends at
    once, KEEP reads it to keep and clears the mark, OWN gives it storage of
    its own unless it is marked, and PUT stores what an OWN register grew to. -}
opViewItem, opViewField, opKeepItem, opKeepField, opOwnItem, opOwnField, opPutItem, opPutField :: Word8
opViewItem = 78
opViewField = 79
opKeepItem = 80
opKeepField = 81
opOwnItem = 82
opOwnField = 83
opPutItem = 84
opPutField = 85

{-| A region's instructions, where the reads that heed a mark are plain ones
    unless some instruction makes one. -}
withoutOwning :: [Word64] -> [Word64]
withoutOwning code
  | any ((`Set.member` Set.fromList [opOwnItem, opOwnField]) . operation) code = code
  | otherwise = map plain code
 where
  operation word = fromIntegral (word .&. 0xFF) :: Word8
  plain word = case Map.lookup (operation word) plainReads of
    Just op -> (word .&. complement 0xFF) .|. fromIntegral op
    Nothing -> word

plainReads :: Map Word8 Word8
plainReads = Map.fromList [(opViewItem, opArrayGet), (opKeepItem, opArrayGet), (opViewField, opGetField), (opKeepField, opGetField)]

-- | What the word `opStrOf` writes stands for.
textSigned, textUnsigned, textBool, textCharacter :: Word16
textSigned = 0
textUnsigned = 1
textBool = 2
textCharacter = 3

-- | Instructions that may take memory from the region's arena.
allocatingOps :: Set Word8
allocatingOps =
  Set.fromList [opMakeRecord, opArrayPush, opMapGet, opMapInsert, opMapContains, opMapRemove, opStrConcat, opArrayCopy, opArrayOwn, opStrOf, opOwnItem, opOwnField]
    <> Set.fromList [opStrPut .. opStrPut + fromIntegral textCharacter]

faultDivideByZero, faultOverflowAdd, faultOverflowSubtract, faultOverflowMultiply :: Int32
faultDivideByZero = 1
faultOverflowAdd = 2
faultOverflowSubtract = 3
faultOverflowMultiply = 4

faultOverflowDivide, faultOverflowNegate, faultStepLimit, faultIndex, faultOutOfMemory :: Int32
faultOverflowDivide = 5
faultOverflowNegate = 6
faultStepLimit = 7
faultIndex = 9
faultOutOfMemory = 10

-- | A call whose window would pass the registers the run was given.
faultStackOverflow :: Int32
faultStackOverflow = 8

faultRange, faultShiftNegative, faultShiftWide :: Int32
faultRange = 13
faultShiftNegative = 14
faultShiftWide = 15

-- | Value kinds of `pudu_val_t`, as written into a slot's first word.
valueBool, valueInt, valueFloat, valueStr, valueBytes, valueArray, valueRecord, valueVariant, valueMap :: Word32
valueBool = 1
valueInt = 2
valueFloat = 3
valueStr = 4
valueBytes = 5
valueArray = 6
valueRecord = 7
valueVariant = 8
valueMap = 10

-- | A tagged slot, a map table slot (key, padding, value) and a map header.
slotBytes, mapSlotBytes, mapHeaderBytes :: Int
slotBytes = 16
mapSlotBytes = 32
mapHeaderBytes = 24
