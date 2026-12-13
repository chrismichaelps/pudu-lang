{-# LANGUAGE BangPatterns, ForeignFunctionInterface #-}
{-| @Eval.Loop.Unboxed — computed-goto C11 register bytecode VM for proven pure
    integer loop regions inside the interpreter. -}
module Pudu.Eval.Loop.Unboxed
  ( Region
  , executeRegion
  , planForRange
  , planInfiniteLoop
  , planRegion
  , platformIntValue
  , regionWrittenNames
  ) where

import Data.Bits (shiftL, (.|.))
import Data.Int (Int32, Int64)
import Data.List.NonEmpty (NonEmpty (..))
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Data.Word (Word8, Word16, Word64)
import Foreign.Marshal.Alloc (alloca)
import Foreign.Marshal.Array (allocaArray, peekArray, pokeArray, withArray)
import Foreign.Ptr (Ptr)
import Foreign.Storable (peek, pokeElemOff)
import Pudu.Comptime.Limits (iterationLimit)
import Pudu.Diagnostic.Arithmetic
  ( CheckedOperation (..)
  , divideByZeroCode
  , divideByZeroMessage
  , overflowCode
  , overflowHelp
  , overflowMessage
  )
import Pudu.Eval.Env
  ( Env (..), Eval (..), Evaluator (..), abortAt, callLimit, integerKindAt, lookupName )
import Pudu.Eval.Match (integerLiteralValue)
import Pudu.Eval.Value (Closure (..), Value (..))
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( BindingKind (..)
  , Block (..)
  , Declaration (..)
  , Expression (..)
  , Function (..)
  , FunctionBody (..)
  , Parameter (..)
  , Statement (..)
  )
import qualified Pudu.Frontend.Syntax.Tree as Tree
import Pudu.IntegerLiteral (IntegerKind (..))
import Pudu.Source (Span)

foreign import ccall unsafe "pudu_vm_exec"
  c_pudu_vm_exec :: Ptr Word64 -> Ptr Int64 -> Int64 -> Ptr Int32 -> IO Int32

-- Opcode table matching `cbits/vm/pudu_vm_isa.h`.
opHalt, opMov, opAdd, opSub, opMul, opDiv, opRem, opNeg :: Word8
opCmpLt, opCmpLe, opCmpGt, opCmpGe, opCmpEq, opCmpNe, opNot :: Word8
opJz, opJnz, opJmp, opLoopBack :: Word8
opBitAnd, opBitOr, opBitXor, opBitNot, opShl, opShr :: Word8
opHalt     = 0
opMov      = 2
opAdd      = 3
opSub      = 4
opMul      = 5
opDiv      = 6
opRem      = 7
opNeg      = 8
opCmpLt    = 9
opCmpLe    = 10
opCmpGt    = 11
opCmpGe    = 12
opCmpEq    = 13
opCmpNe    = 14
opNot      = 15
opJz       = 16
opJnz      = 17
opJmp      = 18
opLoopBack = 19
opBitAnd   = 20
opBitOr    = 21
opBitXor   = 22
opBitNot   = 23
opShl      = 24
opShr      = 25

encodeInsn :: Word8 -> Word16 -> Word16 -> Word16 -> Word64
encodeInsn op dst src1 src2 =
  fromIntegral op
    .|. (fromIntegral dst `shiftL` 8)
    .|. (fromIntegral src1 `shiftL` 24)
    .|. (fromIntegral src2 `shiftL` 40)

data VmState = VmState
  { vmRevCode :: ![Word64]
  , vmPc :: !Int
  , vmNextReg :: !Int
  , vmSpans :: !(Map Int Span)
  , vmWrites :: !(Set Text)
  , vmConsts :: !(Map Int64 Word16)
  , vmBreaks :: ![Int]
  , vmContinues :: ![Int]
  }

data Region = Region
  { regionCode :: ![Word64]
  , regionRegCount :: !Int
  , regionSpans :: !(Map Int Span)
  , regionWritten :: ![(Int, Text)]
  , regionConsts :: ![(Int, Int64)]
  , regionSpan :: !Span
  }

regionWrittenNames :: Region -> Set Text
regionWrittenNames = Set.fromList . map snd . regionWritten

platformIntValue :: Value -> Maybe Integer
platformIntValue (IntValue PlatformSigned number)
  | number >= toInteger (minBound :: Int64), number <= toInteger (maxBound :: Int64) = Just number
platformIntValue _ = Nothing

maxInlineDepth :: Int
maxInlineDepth = 4

allocReg :: VmState -> Maybe (Word16, VmState)
allocReg st
  | vmNextReg st >= 65535 = Nothing
  | otherwise = Just (fromIntegral (vmNextReg st), st{vmNextReg = vmNextReg st + 1})

emitAt :: Maybe Span -> Word8 -> Word16 -> Word16 -> Word16 -> VmState -> VmState
emitAt mSpan op dst src1 src2 st =
  let pc = vmPc st
      spans' = maybe (vmSpans st) (\sp -> Map.insert pc sp (vmSpans st)) mSpan
   in st{vmRevCode = encodeInsn op dst src1 src2 : vmRevCode st, vmPc = pc + 1, vmSpans = spans'}

allocConst :: Int64 -> VmState -> Maybe (Word16, VmState)
allocConst imm st = case Map.lookup imm (vmConsts st) of
  Just r -> Just (r, st)
  Nothing -> do
    (r, st1) <- allocReg st
    pure (r, st1{vmConsts = Map.insert imm r (vmConsts st1)})

{-| Patch a previously emitted jump instruction at `patchPc` with `targetPc`. -}
patchJump :: Int -> Word8 -> Word16 -> Int -> VmState -> VmState
patchJump patchPc op src1 targetPc st =
  let total = vmPc st
      idxFromHead = total - 1 - patchPc
      patched = encodeInsn op 0 src1 (fromIntegral targetPc)
   in st{vmRevCode = replaceAt idxFromHead patched (vmRevCode st)}
 where
  replaceAt 0 v (_ : xs) = v : xs
  replaceAt n v (x : xs) = x : replaceAt (n - 1) v xs
  replaceAt _ _ [] = []

{-| Plan a complete `while` loop into a flat register bytecode program. -}
planRegion :: Span -> Map Text Int -> Located Expression -> Located Block -> Evaluator (Maybe Region)
planRegion spanValue layout condition body = do
  let outerKeys = Map.keysSet layout
      baseRegs = Map.size layout
      initSt = VmState [] 0 baseRegs Map.empty Set.empty Map.empty [] []
  condRes <- emitBool maxInlineDepth outerKeys layout condition initSt
  case condRes of
    Nothing -> pure Nothing
    Just (rCond, st1) -> do
      let jzPc = vmPc st1
          st2 = emitAt Nothing opJz 0 rCond 0 st1
      bodyRes <- emitBlock maxInlineDepth True outerKeys layout body st2
      pure $ case bodyRes of
        Nothing -> Nothing
        Just (_, st3) ->
          let loopBackPc = vmPc st3
              st4 = emitAt (Just spanValue) opLoopBack 0 0 0 st3
              exitPc = vmPc st4
              stPatched =
                patchMany (vmContinues st4) loopBackPc
                  (patchMany (vmBreaks st4) exitPc (patchJump jzPc opJz rCond exitPc st4))
              st5 = emitAt Nothing opHalt 0 0 0 stPatched
           in if exitPc >= 65535
                then Nothing
                else
                  let allWritten = Set.intersection outerKeys (vmWrites st5)
                      writtenByPos =
                        [(pos, nm) | (nm, pos) <- Map.toList layout, nm `Set.member` allWritten]
                      consts =
                        [(fromIntegral r, imm) | (imm, r) <- Map.toList (vmConsts st5)]
                   in Just Region
                        { regionCode = reverse (vmRevCode st5)
                        , regionRegCount = vmNextReg st5
                        , regionSpans = vmSpans st5
                        , regionWritten = writtenByPos
                        , regionConsts = consts
                        , regionSpan = spanValue
                        }

{-| Plan a pure integer `loop { ... break ... }` region into the C11 register VM. -}
planInfiniteLoop :: Span -> Map Text Int -> Located Block -> Evaluator (Maybe Region)
planInfiniteLoop spanValue layout body = do
  let outerKeys = Map.keysSet layout
      baseRegs = Map.size layout
      initSt = VmState [] 0 baseRegs Map.empty Set.empty Map.empty [] []
  bodyRes <- emitBlock maxInlineDepth True outerKeys layout body initSt
  pure $ case bodyRes of
    Nothing -> Nothing
    Just (_, st1) ->
      let loopBackPc = vmPc st1
          st2 = emitAt (Just spanValue) opLoopBack 0 0 0 st1
          exitPc = vmPc st2
          stPatched =
            patchMany (vmContinues st2) loopBackPc
              (patchMany (vmBreaks st2) exitPc st2)
          st3 = emitAt Nothing opHalt 0 0 0 stPatched
       in if exitPc >= 65535
            then Nothing
            else
              let allWritten = Set.intersection outerKeys (vmWrites st3)
                  writtenByPos =
                    [(pos, nm) | (nm, pos) <- Map.toList layout, nm `Set.member` allWritten]
                  consts =
                    [(fromIntegral r, imm) | (imm, r) <- Map.toList (vmConsts st3)]
               in Just Region
                    { regionCode = reverse (vmRevCode st3)
                    , regionRegCount = vmNextReg st3
                    , regionSpans = vmSpans st3
                    , regionWritten = writtenByPos
                    , regionConsts = consts
                    , regionSpan = spanValue
                    }

patchMany :: [Int] -> Int -> VmState -> VmState
patchMany pcs target st = foldl (\acc pc -> patchJump pc opJmp 0 target acc) st pcs

{-| Plan a pure integer `for x in start..end` (or `start..=end`) range loop into
    the C11 register bytecode VM with zero list materialization or heap allocation. -}
planForRange
  :: Span -> Map Text Int -> Maybe Text -> Int64 -> Int64 -> Bool -> Located Block
  -> Evaluator (Maybe Region)
planForRange spanValue outerLayout mVar startVal endVal inclusive body
  | inclusive && endVal == maxBound = pure Nothing
  | otherwise = do
      let outerKeys = Map.keysSet outerLayout
          baseRegs = Map.size outerLayout
          initSt0 = VmState [] 0 baseRegs Map.empty Set.empty Map.empty [] []
      case do
        (rVar, st1) <- allocReg initSt0
        (rEnd, st2) <- allocConst endVal st1
        (rOne, st3) <- allocConst 1 st2
        (rCond, st4) <- allocReg st3
        pure (rVar, rEnd, rOne, rCond, st4) of
        Nothing -> pure Nothing
        Just (rVar, rEnd, rOne, rCond, st4) -> do
          let cmpOp = if inclusive then opCmpLe else opCmpLt
              loopTop = vmPc st4
              st5 = emitAt Nothing cmpOp rCond rVar rEnd st4
              jzPc = vmPc st5
              st6 = emitAt Nothing opJz 0 rCond 0 st5
              bodyLayout = maybe outerLayout (\v -> Map.insert v (fromIntegral rVar) outerLayout) mVar
          bodyRes <- emitBlock maxInlineDepth True outerKeys bodyLayout body st6
          pure $ case bodyRes of
            Nothing -> Nothing
            Just (_, st7) ->
              let stepPc = vmPc st7
                  st8 = emitAt Nothing opAdd rVar rVar rOne st7
                  st9 = emitAt (Just spanValue) opLoopBack 0 0 (fromIntegral loopTop) st8
                  exitPc = vmPc st9
                  stPatched =
                    patchMany (vmContinues st9) stepPc
                      (patchMany (vmBreaks st9) exitPc (patchJump jzPc opJz rCond exitPc st9))
                  st10 = emitAt Nothing opHalt 0 0 0 stPatched
               in if exitPc >= 65535
                    then Nothing
                    else
                      let allWritten = Set.intersection outerKeys (vmWrites st10)
                          writtenByPos =
                            [(pos, nm) | (nm, pos) <- Map.toList outerLayout, nm `Set.member` allWritten]
                          consts =
                            (fromIntegral rVar, startVal)
                              : [(fromIntegral r, imm) | (imm, r) <- Map.toList (vmConsts st10)]
                       in Just Region
                            { regionCode = reverse (vmRevCode st10)
                            , regionRegCount = vmNextReg st10
                            , regionSpans = vmSpans st10
                            , regionWritten = writtenByPos
                            , regionConsts = consts
                            , regionSpan = spanValue
                            }

emitBool :: Int -> Set Text -> Map Text Int -> Located Expression -> VmState -> Evaluator (Maybe (Word16, VmState))
emitBool depth outerKeys layout (Located _ expression) st = case expression of
  LiteralExpression (Tree.BoolValue flag) -> pure $
    allocConst (if flag then 1 else 0) st
  UnaryExpression "!" operand -> do
    res <- emitBool depth outerKeys layout operand st
    pure $ do
      (rOp, st1) <- res
      (rDst, st2) <- allocReg st1
      pure (rDst, emitAt Nothing opNot rDst rOp 0 st2)
  BinaryExpression left operator right
    | operator == "&&" -> do
        lhs <- emitBool depth outerKeys layout left st
        case lhs of
          Nothing -> pure Nothing
          Just (rL, st1) -> case allocReg st1 of
            Nothing -> pure Nothing
            Just (rDst, st2) -> do
              let st3 = emitAt Nothing opMov rDst rL 0 st2
                  jzPc = vmPc st3
                  st4 = emitAt Nothing opJz 0 rL 0 st3
              rhs <- emitBool depth outerKeys layout right st4
              pure $ do
                (rR, st5) <- rhs
                let st6 = emitAt Nothing opMov rDst rR 0 st5
                    endPc = vmPc st6
                pure (rDst, patchJump jzPc opJz rL endPc st6)
    | operator == "||" -> do
        lhs <- emitBool depth outerKeys layout left st
        case lhs of
          Nothing -> pure Nothing
          Just (rL, st1) -> case allocReg st1 of
            Nothing -> pure Nothing
            Just (rDst, st2) -> do
              let st3 = emitAt Nothing opMov rDst rL 0 st2
                  jnzPc = vmPc st3
                  st4 = emitAt Nothing opJnz 0 rL 0 st3
              rhs <- emitBool depth outerKeys layout right st4
              pure $ do
                (rR, st5) <- rhs
                let st6 = emitAt Nothing opMov rDst rR 0 st5
                    endPc = vmPc st6
                pure (rDst, patchJump jnzPc opJnz rL endPc st6)
    | Just cmpOp <- compareOpcode operator -> do
        lhs <- emitInt depth outerKeys layout left st
        case lhs of
          Nothing -> pure Nothing
          Just (rL0, st1) -> case snapshotLeft right rL0 st1 of
            Nothing -> pure Nothing
            Just (rL, st1') -> do
              rhs <- emitInt depth outerKeys layout right st1'
              pure $ do
                (rR, st2) <- rhs
                (rDst, st3) <- allocReg st2
                pure (rDst, emitAt Nothing cmpOp rDst rL rR st3)
  _ -> pure Nothing

compareOpcode :: Text -> Maybe Word8
compareOpcode op = case op of
  "<"  -> Just opCmpLt
  "<=" -> Just opCmpLe
  ">"  -> Just opCmpGt
  ">=" -> Just opCmpGe
  "==" -> Just opCmpEq
  "!=" -> Just opCmpNe
  _    -> Nothing

arithOpcode :: Text -> Maybe Word8
arithOpcode op = case op of
  "+"  -> Just opAdd
  "-"  -> Just opSub
  "*"  -> Just opMul
  "/"  -> Just opDiv
  "%"  -> Just opRem
  "&"  -> Just opBitAnd
  "|"  -> Just opBitOr
  "^"  -> Just opBitXor
  "<<" -> Just opShl
  ">>" -> Just opShr
  _    -> Nothing

mayMutateExpr :: Located Expression -> Bool
mayMutateExpr (Located _ expr) = case expr of
  LiteralExpression _ -> False
  NameExpression _ -> False
  UnaryExpression _ inner -> mayMutateExpr inner
  BinaryExpression a _ b -> mayMutateExpr a || mayMutateExpr b
  _ -> True

{-| True iff evaluating this expression is guaranteed to yield a fresh temporary
    or read-only constant register rather than aliasing an existing mutable variable. -}
isFreshRegExpr :: Located Expression -> Bool
isFreshRegExpr (Located _ expr) = case expr of
  LiteralExpression _ -> True
  UnaryExpression "-" _ -> True
  UnaryExpression "~" _ -> True
  BinaryExpression _ op _ -> op /= "="
  IfExpression _ _ (Just _) -> True
  _ -> False

snapshotLeft :: Located Expression -> Word16 -> VmState -> Maybe (Word16, VmState)
snapshotLeft right rL st
  | not (mayMutateExpr right) = Just (rL, st)
  | otherwise = do
      (rSnap, st1) <- allocReg st
      pure (rSnap, emitAt Nothing opMov rSnap rL 0 st1)

emitInt :: Int -> Set Text -> Map Text Int -> Located Expression -> VmState -> Evaluator (Maybe (Word16, VmState))
emitInt depth outerKeys layout (Located spanValue expression) st = case expression of
  LiteralExpression literal -> do
    selected <- integerKindAt spanValue
    pure $ do
      num <- platformIntValue (integerLiteralValue selected literal)
      allocConst (fromInteger num) st
  NameExpression (name :| []) -> pure $ do
    pos <- Map.lookup name layout
    pure (fromIntegral pos, st)
  UnaryExpression operator operand | operator `elem` ["&", "*", "-", "~"] -> do
    res <- emitInt depth outerKeys layout operand st
    pure $ case operator of
      "-" -> do
        (rOp, st1) <- res
        (rDst, st2) <- allocReg st1
        pure (rDst, emitAt (Just spanValue) opNeg rDst rOp 0 st2)
      "~" -> do
        (rOp, st1) <- res
        (rDst, st2) <- allocReg st1
        pure (rDst, emitAt Nothing opBitNot rDst rOp 0 st2)
      _ -> res
  BinaryExpression left operator right
    | Just aOp <- arithOpcode operator -> do
        lhs <- emitInt depth outerKeys layout left st
        case lhs of
          Nothing -> pure Nothing
          Just (rL0, st1) -> case snapshotLeft right rL0 st1 of
            Nothing -> pure Nothing
            Just (rL, st1') -> do
              rhs <- emitInt depth outerKeys layout right st1'
              pure $ do
                (rR, st2) <- rhs
                (rDst, st3) <- allocReg st2
                pure (rDst, emitAt (Just spanValue) aOp rDst rL rR st3)
  BlockExpression block -> do
    res <- emitBlock depth False outerKeys layout block st
    pure $ do
      (Just rVal, st1) <- res
      pure (rVal, st1)
  IfExpression cond thenBlk (Just elseExpr) -> do
    test <- emitBool depth outerKeys layout cond st
    case test of
      Nothing -> pure Nothing
      Just (rCond, st1) -> case allocReg st1 of
        Nothing -> pure Nothing
        Just (rDst, st2) -> do
          let jzPc = vmPc st2
              st3 = emitAt Nothing opJz 0 rCond 0 st2
          taken <- emitBlock depth False outerKeys layout thenBlk st3
          case taken of
            Just (Just rT, st4) -> do
              let st5 = emitAt Nothing opMov rDst rT 0 st4
                  jmpPc = vmPc st5
                  st6 = emitAt Nothing opJmp 0 0 0 st5
                  elsePc = vmPc st6
                  st7 = patchJump jzPc opJz rCond elsePc st6
              alt <- emitInt depth outerKeys layout elseExpr st7
              pure $ do
                (rE, st8) <- alt
                let st9 = emitAt Nothing opMov rDst rE 0 st8
                    endPc = vmPc st9
                pure (rDst, patchJump jmpPc opJmp 0 endPc st9)
            _ -> pure Nothing
  CallExpression (Located _ (NameExpression (fnName :| []))) args
    | depth > 0, not (Map.member fnName layout) ->
        emitInlinedCall (depth - 1) outerKeys layout fnName args st
  _ -> pure Nothing

emitInlinedCall
  :: Int -> Set Text -> Map Text Int -> Text -> [Located Expression] -> VmState
  -> Evaluator (Maybe (Word16, VmState))
emitInlinedCall depth outerKeys layout fnName args st = do
  currentDepth <- Evaluator (\env -> pure (Done (envDepth env) env))
  if currentDepth >= callLimit
    then pure Nothing
    else do
      found <- lookupName fnName
      case found of
        Just (FunctionValue closure)
          | let fn = closureFunction closure
          , not (functionAsync fn)
          , null (closureWitnesses closure)
          , closureSelf closure == Nothing
          , let params = map locatedValue (functionParameters fn)
          , length params == length args
          , all (maybe True (const False) . parameterDefault) params
          , Just (Located _ body) <- functionBody fn -> do
              argRes <- emitArgs st args
              case argRes of
                Nothing -> pure Nothing
                Just (argRegs, st1) -> do
                  let paramNames = map (locatedValue . parameterName) params
                      innerLayout = Map.fromList (zip paramNames (map fromIntegral argRegs))
                  case body of
                    ExpressionBody expr -> emitInt depth Set.empty innerLayout expr st1
                    BlockBody blk -> do
                      res <- emitBlock depth False Set.empty innerLayout blk st1
                      pure $ do
                        (Just rVal, st2) <- res
                        pure (rVal, st2)
        _ -> pure Nothing
 where
  emitArgs cur [] = pure (Just ([], cur))
  emitArgs cur (e : es) = do
    first <- emitInt (depth + 1) outerKeys layout e cur
    case first of
      Nothing -> pure Nothing
      Just (r, cur1)
        | not (any mayMutateExpr es) -> do
            rest <- emitArgs cur1 es
            pure ((\(rs, cur2) -> (r : rs, cur2)) <$> rest)
        | otherwise -> case allocReg cur1 of
            Nothing -> pure Nothing
            Just (rSnap, cur2) -> do
              let cur3 = emitAt Nothing opMov rSnap r 0 cur2
              rest <- emitArgs cur3 es
              pure ((\(rs, cur4) -> (rSnap : rs, cur4)) <$> rest)

emitBlock
  :: Int -> Bool -> Set Text -> Map Text Int -> Located Block -> VmState
  -> Evaluator (Maybe (Maybe Word16, VmState))
emitBlock depth allowCtrl outerKeys layout (Located _ block) st =
  go layout st (blockStatements block)
 where
  go curLayout curSt [] = case blockResult block of
    Nothing -> pure (Just (Nothing, curSt))
    Just resExpr -> do
      asInt <- emitInt depth outerKeys curLayout resExpr curSt
      case asInt of
        Just (rVal, st1) -> pure (Just (Just rVal, st1))
        Nothing -> do
          asStmt <- emitStmtExpr depth allowCtrl outerKeys curLayout resExpr curSt
          pure (fmap (Nothing,) asStmt)
  go curLayout curSt (stmt : rest) = do
    stepped <- emitStatement depth allowCtrl outerKeys curLayout stmt curSt
    case stepped of
      Nothing -> pure Nothing
      Just (nextLayout, nextSt) -> go nextLayout nextSt rest

emitStatement
  :: Int -> Bool -> Set Text -> Map Text Int -> Located Statement -> VmState
  -> Evaluator (Maybe (Map Text Int, VmState))
emitStatement depth allowCtrl outerKeys layout (Located _ statement) st = case statement of
  ExpressionStatement expr ->
    fmap (layout,) <$> emitStmtExpr depth allowCtrl outerKeys layout expr st
  BreakStatement Nothing Nothing | allowCtrl ->
    let brkPc = vmPc st
        st1 = emitAt Nothing opJmp 0 0 0 st
     in pure (Just (layout, st1{vmBreaks = brkPc : vmBreaks st1}))
  ContinueStatement Nothing | allowCtrl ->
    let contPc = vmPc st
        st1 = emitAt Nothing opJmp 0 0 0 st
     in pure (Just (layout, st1{vmContinues = contPc : vmContinues st1}))
  DeclarationStatement (Located _ (BindingDeclaration _ mutability (Located _ name) _ rhs _)) -> do
    res <- emitInt depth outerKeys layout rhs st
    pure $ do
      (rVal, st1) <- res
      if mutability == Immutable && isFreshRegExpr rhs
        then pure (Map.insert name (fromIntegral rVal) layout, st1)
        else do
          (rSlot, st2) <- allocReg st1
          let st3 = emitAt Nothing opMov rSlot rVal 0 st2
          pure (Map.insert name (fromIntegral rSlot) layout, st3)
  _ -> pure Nothing

emitStmtExpr
  :: Int -> Bool -> Set Text -> Map Text Int -> Located Expression -> VmState
  -> Evaluator (Maybe VmState)
emitStmtExpr depth allowCtrl outerKeys layout located@(Located _ expression) st = case expression of
  BinaryExpression (Located _ (NameExpression (name :| []))) "=" right
    | Just pos <- Map.lookup name layout -> do
        res <- emitInt depth outerKeys layout right st
        pure $ do
          (rVal, st1) <- res
          let st2 = emitAt Nothing opMov (fromIntegral pos) rVal 0 st1
              writes' = if Set.member name outerKeys then Set.insert name (vmWrites st2) else vmWrites st2
          pure st2{vmWrites = writes'}
  IfExpression cond thenBlk mElse -> do
    test <- emitBool depth outerKeys layout cond st
    case test of
      Nothing -> pure Nothing
      Just (rCond, st1) -> do
        let jzPc = vmPc st1
            st2 = emitAt Nothing opJz 0 rCond 0 st1
        taken <- emitBlock depth allowCtrl outerKeys layout thenBlk st2
        case taken of
          Nothing -> pure Nothing
          Just (_, st3) -> case mElse of
            Nothing ->
              let endPc = vmPc st3
               in pure (Just (patchJump jzPc opJz rCond endPc st3))
            Just elseExpr -> do
              let jmpPc = vmPc st3
                  st4 = emitAt Nothing opJmp 0 0 0 st3
                  elsePc = vmPc st4
                  st5 = patchJump jzPc opJz rCond elsePc st4
              alt <- case elseExpr of
                Located _ (BlockExpression elseBlk) -> fmap snd <$> emitBlock depth allowCtrl outerKeys layout elseBlk st5
                _ -> emitStmtExpr depth allowCtrl outerKeys layout elseExpr st5
              pure $ do
                st6 <- alt
                let endPc = vmPc st6
                pure (patchJump jmpPc opJmp 0 endPc st6)
  _ -> fmap snd <$> emitInt depth outerKeys layout located st

{-| Execute the compiled bytecode program inside `cbits/pudu_vm.c` with zero
    Haskell heap allocations during the loop, mapping any VM fault back to the
    exact source span and Pudu diagnostic. -}
executeRegion :: Region -> Env -> [Integer] -> Bool -> IO (Either (Eval Value) [(Text, Value)])
executeRegion region env initial limited =
  withArray (regionCode region) $ \codePtr ->
    allocaArray regCount $ \regPtr ->
      alloca $ \faultPcPtr -> do
        pokeArray regPtr (map fromInteger initial <> replicate (regCount - length initial) 0)
        mapM_ (\(pos, imm) -> pokeElemOff regPtr pos imm) (regionConsts region)
        let limit = if limited then fromIntegral iterationLimit else (-1 :: Int64)
        fault <- c_pudu_vm_exec codePtr regPtr limit faultPcPtr
        case fault of
          0 -> do
            vals <- peekArray regCount regPtr
            let finals =
                  [ (nm, IntValue PlatformSigned (toInteger (vals !! pos)))
                  | (pos, nm) <- regionWritten region
                  ]
            pure (Right finals)
          code -> do
            fpc <- fromIntegral <$> peek faultPcPtr
            let sp = Map.findWithDefault (regionSpan region) fpc (regionSpans region)
            stopped <- faultToEval env sp code
            pure (Left stopped)
 where
  regCount = max 1 (max (length initial) (regionRegCount region))

faultToEval :: Env -> Span -> Int32 -> IO (Eval Value)
faultToEval env sp code =
  let Evaluator action = case code of
        1 -> abortAt (Just sp) divideByZeroCode divideByZeroMessage Nothing
        2 -> overflow CheckedAdd
        3 -> overflow CheckedSubtract
        4 -> overflow CheckedMultiply
        5 -> overflow CheckedDivide
        6 -> overflow CheckedNegate
        _ -> abortAt (Just sp) "E7002" "loop exceeded the evaluation step limit"
              (Just "a constant is folded while the compiler runs; restructure the loop")
   in action env
 where
  overflow op = abortAt (Just sp) overflowCode (overflowMessage PlatformSigned op) (Just overflowHelp)
