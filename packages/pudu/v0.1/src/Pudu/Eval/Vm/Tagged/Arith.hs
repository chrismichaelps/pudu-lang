{-| @Eval.Vm.Tagged.Arith — Layer 2: lowering operators on scalars. Integers
    below 64 bits run on the 64-bit operations and a range check or wrap to the
    kind's width; 64-bit unsigned uses its own operations. Every instruction
    that can fault records the kind and operation its diagnostic names. -}
module Pudu.Eval.Vm.Tagged.Arith
  ( emitBinOp
  , emitIntConst
  , emitShift
  , emitUnary
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Data.Word (Word16, Word8)
import Pudu.Diagnostic.Arithmetic (CheckedOperation (..))
import Pudu.Eval.Vm.Tagged.Isa
import Pudu.Eval.Vm.Tagged.Kind (IntSpec (..), TaggedKind (..), comparesByBits, intSpec)
import Pudu.Eval.Vm.Tagged.State (Emitted, TState, TaggedConst (..), tAlloc, tChecked, tConst, tEmit)
import Pudu.IntegerLiteral (IntegerKind, integerKindFits)
import Pudu.Source (Span)

-- | An integer constant of `kind`, when the VM runs that kind and the value fits it.
emitIntConst :: IntegerKind -> Integer -> TState -> Maybe Emitted
emitIntConst kind n st = do
  _ <- intSpec kind
  if integerKindFits kind n
    then do
      (r, st1) <- tConst (CInt (fromInteger n)) st
      pure (r, KindInt kind, st1)
    else Nothing

-- | How an operator lowers: its opcode, the kind of its answer, whether its operands swap.
data Lowering = Lowering !Word8 !Bool !Bool

-- | Operators shared by every integer kind; arithmetic is chosen per spec.
integerCommon :: Map Text Lowering
integerCommon =
  Map.fromList
    [ ("&", Lowering opBitAnd False False)
    , ("|", Lowering opBitOr False False)
    , ("^", Lowering opBitXor False False)
    , ("==", Lowering opCmpEq True False)
    , ("!=", Lowering opCmpNe True False)
    ]

signedOps :: Map Text Lowering
signedOps =
  Map.fromList
    [ ("<", Lowering opCmpLt True False)
    , ("<=", Lowering opCmpLe True False)
    , (">", Lowering opCmpGt True False)
    , (">=", Lowering opCmpGe True False)
    ]

unsigned64Ops :: Map Text Lowering
unsigned64Ops =
  Map.fromList
    [ ("<", Lowering opUcmpLt True False)
    , ("<=", Lowering opUcmpLe True False)
    , (">", Lowering opUcmpLt True True)
    , (">=", Lowering opUcmpLe True True)
    ]

-- | Checked arithmetic: the operation each operator reports and its opcode for signed and 64-bit unsigned.
checkedOps :: Map Text (CheckedOperation, Word8, Word8)
checkedOps =
  Map.fromList
    [ ("+", (CheckedAdd, opAdd, opUadd))
    , ("-", (CheckedSubtract, opSub, opUsub))
    , ("*", (CheckedMultiply, opMul, opUmul))
    , ("/", (CheckedDivide, opDiv, opUdiv))
    , ("%", (CheckedDivide, opRem, opUrem))
    ]

floatOps :: Map Text Lowering
floatOps =
  Map.fromList
    [ ("+", Lowering opFadd False False)
    , ("-", Lowering opFsub False False)
    , ("*", Lowering opFmul False False)
    , ("/", Lowering opFdiv False False)
    , ("<", Lowering opFcmpLt True False)
    , ("<=", Lowering opFcmpLe True False)
    , (">", Lowering opFcmpLt True True)
    , (">=", Lowering opFcmpLe True True)
    , ("==", Lowering opFcmpEq True False)
    ]

emitBinOp :: Span -> Text -> TaggedKind -> Word16 -> Word16 -> TState -> Maybe Emitted
emitBinOp sp op kind rL rR st = case kind of
  KindInt intKind -> do
    spec <- intSpec intKind
    emitIntBinOp sp op intKind spec rL rR st
  KindFloat
    | op == "!=" -> negated opFcmpEq
    | otherwise -> Map.lookup op floatOps >>= lowered KindFloat
  KindChar -> Map.lookup op (Map.filter (\(Lowering _ toBool _) -> toBool) (Map.union signedOps integerCommon)) >>= lowered KindBool
  KindBool -> Map.lookup op (Map.filter (\(Lowering _ toBool _) -> toBool) integerCommon) >>= lowered KindBool
  KindStr
    | op == "+" -> do
        (rDst, st1) <- tAlloc st
        pure (rDst, KindStr, tEmit (Just sp) opStrConcat rDst rL rR st1)
    | otherwise -> strings
  KindBytes -> strings
  _ | comparesByBits kind -> case op of
        "==" -> plain sp kind (Lowering opVariantEq True False) rL rR st
        "!=" -> negated opVariantEq
        _ -> Nothing
    | otherwise -> Nothing
 where
  lowered resultKind lowering = plain sp resultKind lowering rL rR st
  strings = case op of
    "==" -> plain sp KindStr (Lowering opStrEq True False) rL rR st
    "!=" -> negated opStrEq
    _ -> Nothing
  negated opc = do
    (rEq, st1) <- tAlloc st
    let st2 = tEmit (Just sp) opc rEq rL rR st1
    (rDst, st3) <- tAlloc st2
    pure (rDst, KindBool, tEmit Nothing opNot rDst rEq 0 st3)

plain :: Span -> TaggedKind -> Lowering -> Word16 -> Word16 -> TState -> Maybe Emitted
plain sp operandKind (Lowering opc toBool swapped) rL rR st = do
  (rDst, st1) <- tAlloc st
  let (a, b) = if swapped then (rR, rL) else (rL, rR)
  pure (rDst, if toBool then KindBool else operandKind, tEmit (Just sp) opc rDst a b st1)

emitIntBinOp :: Span -> Text -> IntegerKind -> IntSpec -> Word16 -> Word16 -> TState -> Maybe Emitted
emitIntBinOp sp op kind spec rL rR st
  | Just lowering <- Map.lookup op integerCommon = plain sp resultKind lowering rL rR st
  | Just lowering <- Map.lookup op comparisons = plain sp resultKind lowering rL rR st
  | Just (operation, signedOp, unsignedOp) <- Map.lookup op checkedOps = do
      (rDst, st1) <- tAlloc st
      let opc = if wide && not (specSigned spec) then unsignedOp else signedOp
          st2 = tChecked sp kind operation opc rDst rL rR st1
      pure (rDst, resultKind, rangeChecked operation rDst st2)
  | otherwise = Nothing
 where
  resultKind = KindInt kind
  wide = specWidth spec == 64
  comparisons = if wide && not (specSigned spec) then unsigned64Ops else signedOps
  rangeChecked operation rDst st' = case specRange spec of
    Just code -> tChecked sp kind operation opCheckRange rDst code 0 st'
    Nothing -> st'

{-| `value << count` or `value >> count`. The count, of any integer kind, is
    checked against the value kind's width, and against zero when it is signed;
    a left shift below 64 bits wraps to the width. -}
emitShift :: Span -> Bool -> TaggedKind -> TaggedKind -> Word16 -> Word16 -> TState -> Maybe Emitted
emitShift sp toHigh valueKind countKind rValue rCount st = case (valueKind, countKind) of
  (KindInt kind, KindInt counted) -> do
    spec <- intSpec kind
    countSpec <- intSpec counted
    (rDst, st1) <- tAlloc st
    let negativeCheck = if specSigned countSpec then 0 else 1
        st2 = tChecked sp kind CheckedAdd opShiftCheck negativeCheck rCount (specWidth spec) st1
        unsigned64 = specWidth spec == 64 && not (specSigned spec)
        opc
          | toHigh = opShl
          | unsigned64 = opUshr
          | otherwise = opShr
        st3 = tEmit (Just sp) opc rDst rValue rCount st2
    pure $ case specRange spec of
      Just code | toHigh -> (rDst, valueKind, tEmit Nothing opWrap rDst rDst code st3)
      _ -> (rDst, valueKind, st3)
  _ -> Nothing

emitUnary :: Span -> Text -> TaggedKind -> Word16 -> TState -> Maybe Emitted
emitUnary sp op kind r st = case (op, kind) of
  ("!", KindBool) -> simple opNot KindBool
  ("-", KindFloat) -> simple opFneg KindFloat
  ("-", KindInt intKind) -> do
    spec <- intSpec intKind
    if specSigned spec
      then do
        (rDst, st1) <- tAlloc st
        let st2 = tChecked sp intKind CheckedNegate opNeg rDst r 0 st1
        pure (rDst, kind, maybe st2 (\code -> tChecked sp intKind CheckedNegate opCheckRange rDst code 0 st2) (specRange spec))
      else do
        (rZero, st1) <- tConst (CInt 0) st
        (rDst, st2) <- tAlloc st1
        let opc = if specWidth spec == 64 then opUsub else opSub
            st3 = tChecked sp intKind CheckedNegate opc rDst rZero r st2
        pure (rDst, kind, maybe st3 (\code -> tChecked sp intKind CheckedNegate opCheckRange rDst code 0 st3) (specRange spec))
  ("~", KindInt intKind) -> do
    spec <- intSpec intKind
    (rDst, st1) <- tAlloc st
    let st2 = tEmit Nothing opBitNot rDst r 0 st1
    pure $ case specRange spec of
      Just code | not (specSigned spec) -> (rDst, kind, tEmit Nothing opWrap rDst rDst code st2)
      _ -> (rDst, kind, st2)
  _ -> Nothing
 where
  simple opc resultKind = do
    (rDst, st1) <- tAlloc st
    pure (rDst, resultKind, tEmit (Just sp) opc rDst r 0 st1)
