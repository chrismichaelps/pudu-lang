{-# LANGUAGE ForeignFunctionInterface #-}
{-| @Eval.Vm.Tagged — Layer 5 bridge into `pudu_vm_exec_tagged` for pure
    `while` and `for`-range loops mixing `Float64`, platform `Int`, and `Bool`. -}
module Pudu.Eval.Vm.Tagged
  ( TaggedKind (..)
  , TaggedRegion
  , classifyValue
  , executeTaggedRegion
  , planTaggedForArray
  , planTaggedForRange
  , planTaggedInfiniteLoop
  , planTaggedWhile
  , taggedWrittenNames
  ) where

import Data.Bits (shiftL, (.&.), (.|.))
import qualified Data.ByteString as BS
import qualified Data.ByteString.Unsafe as ByteString
import Data.Foldable (toList)
import Data.Int (Int32, Int64)
import Data.List.NonEmpty (NonEmpty (..))
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import qualified Data.Sequence as Seq
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding
import Text.Read (readMaybe)
import Data.Word (Word16, Word32, Word64, Word8)
import Foreign.Marshal.Alloc (alloca, allocaBytes)
import Foreign.Marshal.Array (withArray)
import Foreign.Ptr (Ptr, castPtr, nullPtr, plusPtr)
import Foreign.Storable (peek, poke)
import Pudu.Comptime.Limits (iterationLimit)
import Pudu.Diagnostic.Arithmetic
  ( CheckedOperation (..)
  , divideByZeroCode
  , divideByZeroMessage
  , overflowCode
  , overflowHelp
  , overflowMessage
  )
import Pudu.Eval.DeclaredOwner (declaredOwner)
import Pudu.Eval.Env (Env (..), Eval (..), Evaluator (..), abortAt, callLimit, integerKindAt, lookupMethod, lookupName)
import Pudu.Eval.Match (integerLiteralValue)
import Pudu.Eval.Value (Closure (..), Value (..))
import Pudu.FloatLiteral (FloatWidth (..), ParsedFloat (..), parseFloatLiteral)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , Declaration (..)
  , Expression (..)
  , Function (..)
  , FunctionBody (..)
  , Parameter (..)
  , Pattern (..)
  , Statement (..)
  )
import qualified Pudu.Frontend.Syntax.Tree as Tree
import Pudu.IntegerLiteral (IntegerKind (..))
import Pudu.Source (Span)

foreign import ccall unsafe "pudu_vm_exec_tagged"
  c_pudu_vm_exec_tagged
    :: Ptr Word64 -> Ptr Word8 -> Word32 -> Ptr Word8 -> Word64 -> Int64 -> Ptr Int32 -> IO Int32

data TaggedKind
  = KindBool
  | KindInt
  | KindFloat
  | KindStr
  | KindBytes
  | KindArray !TaggedKind
  | KindRecord !Text !(Map Text (Int, TaggedKind))
  | KindTuple ![TaggedKind]
  deriving stock (Eq, Ord, Show)

isScalarKind :: TaggedKind -> Bool
isScalarKind k = case k of
  KindBool -> True
  KindInt -> True
  KindFloat -> True
  _ -> False

classifyScalar :: Value -> Maybe TaggedKind
classifyScalar (BoolValue _) = Just KindBool
classifyScalar (IntValue PlatformSigned n)
  | n >= toInteger (minBound :: Int64), n <= toInteger (maxBound :: Int64) = Just KindInt
classifyScalar (FloatValue Float64Width _) = Just KindFloat
classifyScalar _ = Nothing

classifyElem :: Value -> Maybe TaggedKind
classifyElem (StrValue _) = Just KindStr
classifyElem v = classifyScalar v

classifyValue :: Value -> Maybe TaggedKind
classifyValue v = case classifyScalar v of
  Just k -> Just k
  Nothing -> case v of
    StrValue _ -> Just KindStr
    BytesValue _ -> Just KindBytes
    ArrayValue sq -> case Seq.viewl sq of
      Seq.EmptyL -> Nothing
      first Seq.:< rest -> do
        ek <- classifyElem first
        if all (\x -> classifyElem x == Just ek) rest
          then Just (KindArray ek)
          else Nothing
    RecordValue owner fields | not (null fields) -> do
      classified <- traverse (\(nm, fv) -> (nm,) <$> classifyScalar fv) fields
      let indexed = Map.fromList [(nm, (idx, fk)) | (idx, (nm, fk)) <- zip [0 ..] classified]
      Just (KindRecord owner indexed)
    TupleValue elems | not (null elems) -> do
      ks <- traverse classifyScalar elems
      Just (KindTuple ks)
    _ -> Nothing

-- Opcode table matching `cbits/vm/pudu_vm_isa.h`.
opHalt, opMov, opAdd, opSub, opMul, opDiv, opRem, opNeg :: Word8
opCmpLt, opCmpLe, opCmpGt, opCmpGe, opCmpEq, opCmpNe, opNot :: Word8
opJz, opJnz, opJmp, opLoopBack :: Word8
opBitAnd, opBitOr, opBitXor, opBitNot, opShl, opShr :: Word8
opFadd, opFsub, opFmul, opFdiv, opFneg, opFcmpLt, opFcmpLe, opFcmpEq :: Word8
opGetField, opArrayGet, opArrayLen, opStrLen, opStrEq, opArraySet, opArrayPush :: Word8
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
opFadd     = 26
opFsub     = 27
opFmul     = 28
opFdiv     = 29
opFneg     = 30
opFcmpLt   = 31
opFcmpLe   = 32
opFcmpEq   = 33
opGetField = 38
opArrayGet = 40
opArrayLen = 41
opStrLen      = 42
opStrEq       = 43
opArraySet    = 44
opArrayPush   = 47

encodeInsn :: Word8 -> Word16 -> Word16 -> Word16 -> Word64
encodeInsn op dst s1 s2 =
  fromIntegral op
    .|. (fromIntegral dst `shiftL` 8)
    .|. (fromIntegral s1 `shiftL` 24)
    .|. (fromIntegral s2 `shiftL` 40)

data TaggedConst
  = CInt !Int64
  | CFloat !Double
  | CBool !Bool
  | CStr !Text
  | CArray ![TaggedConst]
  deriving stock (Eq, Ord)

data TState = TState
  { tRevCode :: ![Word64]
  , tPc :: !Int
  , tNextReg :: !Int
  , tSpans :: !(Map Int Span)
  , tWrites :: !(Set Text)
  , tConsts :: !(Map TaggedConst Word16)
  , tBreaks :: ![Int]
  , tContinues :: ![Int]
  , tInlineDepth :: !Int
  , tAllowCtrl :: !Bool
  , tReturnDst :: !(Maybe (Word16, Maybe TaggedKind))
  , tReturnJumps :: ![Int]
  }

initTState :: Int -> TState
initTState baseRegs = TState [] 0 baseRegs Map.empty Set.empty Map.empty [] [] 4 True Nothing []

data TaggedRegion = TaggedRegion
  { trCode :: ![Word64]
  , trRegCount :: !Int
  , trSpans :: !(Map Int Span)
  , trSpan :: !Span
  , trWritten :: ![(Int, Text, TaggedKind)]
  , trWrittenNames :: !(Set Text)
  , trConsts :: ![(Int, TaggedConst)]
  , trNeedsArena :: !Bool
  }

taggedWrittenNames :: TaggedRegion -> Set Text
taggedWrittenNames = trWrittenNames

tAlloc :: TState -> Maybe (Word16, TState)
tAlloc st
  | tNextReg st >= 4096 = Nothing
  | otherwise = Just (fromIntegral (tNextReg st), st{tNextReg = tNextReg st + 1})

tConst :: TaggedConst -> TState -> Maybe (Word16, TState)
tConst c st = case Map.lookup c (tConsts st) of
  Just reg -> Just (reg, st)
  Nothing -> do
    (reg, st1) <- tAlloc st
    pure (reg, st1{tConsts = Map.insert c reg (tConsts st1)})

tEmit :: Maybe Span -> Word8 -> Word16 -> Word16 -> Word16 -> TState -> TState
tEmit mSp op dst s1 s2 st =
  let pc = tPc st
      sp' = maybe (tSpans st) (\s -> Map.insert pc s (tSpans st)) mSp
   in st{tRevCode = encodeInsn op dst s1 s2 : tRevCode st, tPc = pc + 1, tSpans = sp'}

tPatchJump :: Int -> Word8 -> Word16 -> Int -> TState -> TState
tPatchJump patchPc op s1 targetPc st =
  let idx = tPc st - 1 - patchPc
      patched = encodeInsn op 0 s1 (fromIntegral targetPc)
   in st{tRevCode = replaceAt idx patched (tRevCode st)}
 where
  replaceAt 0 v (_ : xs) = v : xs
  replaceAt n v (x : xs) = x : replaceAt (n - 1) v xs
  replaceAt _ _ [] = []

finishRegion :: Span -> Map Text (Int, TaggedKind) -> TState -> Maybe TaggedRegion
finishRegion sp layout st
  | tPc st >= 65535 = Nothing
  | otherwise =
      let written =
            [ (pos, nm, k)
            | (nm, (pos, k)) <- Map.toAscList layout
            , Set.member nm (tWrites st)
            ]
          consts = [(fromIntegral r, c) | (c, r) <- Map.toList (tConsts st)]
       in Just TaggedRegion
            { trCode = reverse (tRevCode st)
            , trRegCount = tNextReg st
            , trSpans = tSpans st
            , trSpan = sp
            , trWritten = written
            , trWrittenNames = tWrites st
            , trConsts = consts
            , trNeedsArena = any (\w -> fromIntegral (w .&. 0xFF) == opArrayPush) (tRevCode st)
            }

planTaggedForArray
  :: Span -> Map Text (Int, TaggedKind) -> Maybe Text -> TaggedKind -> Located Block
  -> Evaluator (Maybe TaggedRegion)
planTaggedForArray sp layout mVar elemKind body =
  case setup of
    Nothing -> pure Nothing
    Just (rArr, rIdx, rLen, rStep, st0) -> do
      let outerKeys = Map.keysSet layout
          loopHead = tPc st0
      case tAlloc st0 of
        Nothing -> pure Nothing
        Just (rCmp, st1) -> do
          let st2 = tEmit Nothing opCmpLt rCmp rIdx rLen st1
              jzPc = tPc st2
              st3 = tEmit Nothing opJz 0 rCmp 0 st2
          case mVar of
            Nothing -> do
              ran <- emitBlock outerKeys layout body st3
              pure (finishForArray sp layout loopHead jzPc rCmp rIdx rStep =<< ran)
            Just nm -> case tAlloc st3 of
              Nothing -> pure Nothing
              Just (rElem, st4) -> do
                let st5 = tEmit (Just sp) opArrayGet rElem rArr rIdx st4
                    bodyLayout = Map.insert nm (fromIntegral rElem, elemKind) layout
                ran <- emitBlock outerKeys bodyLayout body st5
                pure (finishForArray sp layout loopHead jzPc rCmp rIdx rStep =<< ran)
 where
  setup = do
    let rArr = fromIntegral (Map.size layout) :: Word16
        initSt = initTState (Map.size layout + 1)
    (rZero, s1) <- tConst (CInt 0) initSt
    (rIdx, s2) <- tAlloc s1
    let s3 = tEmit Nothing opMov rIdx rZero 0 s2
    (rLen, s4) <- tAlloc s3
    let s5 = tEmit (Just sp) opArrayLen rLen rArr 0 s4
    (rStep, s6) <- tConst (CInt 1) s5
    pure (rArr, rIdx, rLen, rStep, s6)
  finishForArray sp' lay' loopHead' jzPc' rCmp' rIdx' rStep' (_, st4) =
    let stepPc = tPc st4
        st5 = tEmit (Just sp') opAdd rIdx' rIdx' rStep' st4
        st6 = tEmit (Just sp') opLoopBack 0 0 (fromIntegral loopHead') st5
        haltPc = tPc st6
        st7 = tEmit Nothing opHalt 0 0 0 st6
        st8 = tPatchJump jzPc' opJz rCmp' haltPc st7
        st9 = foldl (\acc pc -> tPatchJump pc opJmp 0 haltPc acc) st8 (tBreaks st8)
        st10 = foldl (\acc pc -> tPatchJump pc opJmp 0 stepPc acc) st9 (tContinues st9)
     in finishRegion sp' lay' st10

planTaggedInfiniteLoop
  :: Span -> Map Text (Int, TaggedKind) -> Located Block
  -> Evaluator (Maybe TaggedRegion)
planTaggedInfiniteLoop sp layout body = do
  let outerKeys = Map.keysSet layout
      initSt = initTState (Map.size layout)
      loopHead = 0 :: Int
  ran <- emitBlock outerKeys layout body initSt
  pure $ do
    (_, st1) <- ran
    let backPc = tPc st1
        st2 = tEmit (Just sp) opLoopBack 0 0 (fromIntegral loopHead) st1
        haltPc = tPc st2
        st3 = tEmit Nothing opHalt 0 0 0 st2
        st4 = foldl (\acc pc -> tPatchJump pc opJmp 0 haltPc acc) st3 (tBreaks st3)
        st5 = foldl (\acc pc -> tPatchJump pc opJmp 0 backPc acc) st4 (tContinues st4)
    finishRegion sp layout st5

planTaggedWhile
  :: Span -> Map Text (Int, TaggedKind) -> Located Expression -> Located Block
  -> Evaluator (Maybe TaggedRegion)
planTaggedWhile sp layout cond body = do
  let outerKeys = Map.keysSet layout
      initSt = initTState (Map.size layout)
      loopHead = 0 :: Int
  test <- emitExpr outerKeys layout cond initSt
  case test of
    Just (rCond, KindBool, st1) -> do
      let jzPc = tPc st1
          st2 = tEmit Nothing opJz 0 rCond 0 st1
      ran <- emitBlock outerKeys layout body st2
      pure $ do
        (_, st3) <- ran
        let backPc = tPc st3
            st4 = tEmit (Just sp) opLoopBack 0 0 (fromIntegral loopHead) st3
            haltPc = tPc st4
            st5 = tEmit Nothing opHalt 0 0 0 st4
            st6 = tPatchJump jzPc opJz rCond haltPc st5
            st7 = foldl (\acc pc -> tPatchJump pc opJmp 0 haltPc acc) st6 (tBreaks st6)
            st8 = foldl (\acc pc -> tPatchJump pc opJmp 0 backPc acc) st7 (tContinues st7)
        finishRegion sp layout st8
    _ -> pure Nothing

planTaggedForRange
  :: Span -> Map Text (Int, TaggedKind) -> Maybe Text -> Int64 -> Int64 -> Bool -> Located Block
  -> Evaluator (Maybe TaggedRegion)
planTaggedForRange sp layout mVar low high inclusive body =
  case setup of
    Nothing -> pure Nothing
    Just (bodyLayout, rIdx, rHigh, rStep, st0) -> do
      let outerKeys = Map.keysSet layout
          loopHead = tPc st0
          cmpOp = if inclusive then opCmpLe else opCmpLt
      case tAlloc st0 of
        Nothing -> pure Nothing
        Just (rCmp, st1) -> do
          let st2 = tEmit Nothing cmpOp rCmp rIdx rHigh st1
              jzPc = tPc st2
              st3 = tEmit Nothing opJz 0 rCmp 0 st2
          ran <- emitBlock outerKeys bodyLayout body st3
          pure $ do
            (_, st4) <- ran
            let stepPc = tPc st4
            st5 <- if inclusive
              then do
                (rAtEnd, s1) <- tAlloc st4
                let s2 = tEmit Nothing opCmpEq rAtEnd rIdx rHigh s1
                    jnzEnd = tPc s2
                    s3 = tEmit Nothing opJnz 0 rAtEnd 0 s2
                    s4 = tEmit (Just sp) opAdd rIdx rIdx rStep s3
                    s5 = tEmit (Just sp) opLoopBack 0 0 (fromIntegral loopHead) s4
                    haltPc = tPc s5
                    s6 = tEmit Nothing opHalt 0 0 0 s5
                    s7 = tPatchJump jnzEnd opJnz rAtEnd haltPc s6
                pure (s7, haltPc)
              else do
                let s1 = tEmit (Just sp) opAdd rIdx rIdx rStep st4
                    s2 = tEmit (Just sp) opLoopBack 0 0 (fromIntegral loopHead) s1
                    haltPc = tPc s2
                    s3 = tEmit Nothing opHalt 0 0 0 s2
                pure (s3, haltPc)
            let (stEnd, haltPc) = st5
                st6 = tPatchJump jzPc opJz rCmp haltPc stEnd
                st7 = foldl (\acc pc -> tPatchJump pc opJmp 0 haltPc acc) st6 (tBreaks st6)
                st8 = foldl (\acc pc -> tPatchJump pc opJmp 0 stepPc acc) st7 (tContinues st7)
            finishRegion sp layout st8
 where
  setup = do
    let initSt = initTState (Map.size layout)
    (rLow, s1) <- tConst (CInt low) initSt
    (rIdx, s2) <- tAlloc s1
    let s3 = tEmit Nothing opMov rIdx rLow 0 s2
    (rHigh, s4) <- tConst (CInt high) s3
    (rStep, s5) <- tConst (CInt 1) s4
    let bodyLayout = maybe layout (\nm -> Map.insert nm (fromIntegral rIdx, KindInt) layout) mVar
    pure (bodyLayout, rIdx, rHigh, rStep, s5)

emitExpr
  :: Set Text -> Map Text (Int, TaggedKind) -> Located Expression -> TState
  -> Evaluator (Maybe (Word16, TaggedKind, TState))
emitExpr outerKeys layout (Located sp expr) st = case expr of
  LiteralExpression (Tree.BoolValue flag) -> pure $ do
    (r, st1) <- tConst (CBool flag) st
    pure (r, KindBool, st1)
  LiteralExpression (Tree.FloatValue raw) -> pure $ case parseFloatLiteral raw of
    Just ParsedFloat{parsedFloatFits = True, parsedFloatWidth = Float64Width, parsedFloatValue = d} -> do
      (r, st1) <- tConst (CFloat d) st
      pure (r, KindFloat, st1)
    _ -> Nothing
  LiteralExpression (Tree.StringValue txt) -> pure $ do
    (r, st1) <- tConst (CStr txt) st
    pure (r, KindStr, st1)
  LiteralExpression (Tree.ResolvedInteger PlatformSigned n)
    | n >= toInteger (minBound :: Int64), n <= toInteger (maxBound :: Int64) -> pure $ do
        (r, st1) <- tConst (CInt (fromInteger n)) st
        pure (r, KindInt, st1)
  LiteralExpression lit@(Tree.IntegerValue _) -> do
    selected <- integerKindAt sp
    pure $ case integerLiteralValue selected lit of
      IntValue PlatformSigned n
        | n >= toInteger (minBound :: Int64), n <= toInteger (maxBound :: Int64) -> do
            (r, st1) <- tConst (CInt (fromInteger n)) st
            pure (r, KindInt, st1)
      _ -> Nothing
  ArrayExpression elems@(_ : _) -> do
    mConstElems <- traverse evalConstElem elems
    pure $ case sequence mConstElems of
      Just ((c0, k0) : rest) | all ((== k0) . snd) rest -> do
        (r, st1) <- tConst (CArray (c0 : map fst rest)) st
        pure (r, KindArray k0, st1)
      _ -> Nothing
  NameExpression (nm :| []) -> pure $ do
    (pos, k) <- Map.lookup nm layout
    pure (fromIntegral pos, k, st)
  MemberExpression recExpr (Located _ field) -> do
    base <- emitExpr outerKeys layout recExpr st
    pure $ case base of
      Just (rRec, KindRecord _ fields, st1) -> do
        (idx, fk) <- Map.lookup field fields
        (rDst, st2) <- tAlloc st1
        pure (rDst, fk, tEmit (Just sp) opGetField rDst rRec (fromIntegral idx) st2)
      Just (rTup, KindTuple ks, st1) -> do
        idx <- readMaybe (Text.unpack field) :: Maybe Int
        if idx >= 0 && idx < length ks
          then do
            (rDst, st2) <- tAlloc st1
            pure (rDst, ks !! idx, tEmit (Just sp) opGetField rDst rTup (fromIntegral idx) st2)
          else Nothing
      _ -> Nothing
  IndexExpression arrExpr idxExpr -> emitArrayGet sp outerKeys layout arrExpr idxExpr st
  CallExpression (Located _ (MemberExpression arrExpr (Located _ "length"))) [] -> do
    base <- emitExpr outerKeys layout arrExpr st
    pure $ case base of
      Just (rArr, KindArray _, st1) -> do
        (rDst, st2) <- tAlloc st1
        pure (rDst, KindInt, tEmit (Just sp) opArrayLen rDst rArr 0 st2)
      Just (rBytes, KindBytes, st1) -> do
        (rDst, st2) <- tAlloc st1
        pure (rDst, KindInt, tEmit (Just sp) opStrLen rDst rBytes 0 st2)
      _ -> Nothing
  CallExpression (Located _ (MemberExpression objExpr (Located _ "isEmpty"))) [] -> do
    base <- emitExpr outerKeys layout objExpr st
    pure $ case base of
      Just (rObj, KindArray _, st1) -> do
        (rLen, st2) <- tAlloc st1
        let st3 = tEmit (Just sp) opArrayLen rLen rObj 0 st2
        (rDst, st4) <- tAlloc st3
        pure (rDst, KindBool, tEmit Nothing opNot rDst rLen 0 st4)
      Just (rObj, KindStr, st1) -> do
        (rLen, st2) <- tAlloc st1
        let st3 = tEmit (Just sp) opStrLen rLen rObj 0 st2
        (rDst, st4) <- tAlloc st3
        pure (rDst, KindBool, tEmit Nothing opNot rDst rLen 0 st4)
      Just (rObj, KindBytes, st1) -> do
        (rLen, st2) <- tAlloc st1
        let st3 = tEmit (Just sp) opStrLen rLen rObj 0 st2
        (rDst, st4) <- tAlloc st3
        pure (rDst, KindBool, tEmit Nothing opNot rDst rLen 0 st4)
      _ -> Nothing
  CallExpression (Located _ (MemberExpression recvExpr (Located _ methodName))) args
    | tInlineDepth st > 0 ->
        emitInlinedMethodCall outerKeys layout recvExpr methodName args st
  CallExpression (Located _ (NameExpression (fnName :| []))) args
    | tInlineDepth st > 0, not (Map.member fnName layout) ->
        emitInlinedCall outerKeys layout fnName args st
  IfExpression cond thenBlk (Just elseExpr) -> do
    test <- emitExpr outerKeys layout cond st
    case test of
      Just (rCond, KindBool, st1) -> case tAlloc st1 of
        Nothing -> pure Nothing
        Just (rDst, st2) -> do
          let jzPc = tPc st2
              st3 = tEmit Nothing opJz 0 rCond 0 st2
          tRes <- emitBlockVal outerKeys layout thenBlk st3
          case tRes of
            Just (rThen, kThen, st4) | isScalarKind kThen -> do
              let st5 = tEmit Nothing opMov rDst rThen 0 st4
                  jmpPc = tPc st5
                  st6 = tEmit Nothing opJmp 0 0 0 st5
                  st7 = tPatchJump jzPc opJz rCond (tPc st6) st6
              eRes <- case elseExpr of
                Located _ (BlockExpression blk) -> emitBlockVal outerKeys layout blk st7
                _ -> emitExpr outerKeys layout elseExpr st7
              pure $ case eRes of
                Just (rElse, kElse, st8) | kElse == kThen ->
                  let st9 = tEmit Nothing opMov rDst rElse 0 st8
                   in Just (rDst, kThen, tPatchJump jmpPc opJmp 0 (tPc st9) st9)
                _ -> Nothing
            _ -> pure Nothing
      _ -> pure Nothing
  UnaryExpression "&" inner -> emitExpr outerKeys layout inner st
  UnaryExpression "*" inner -> emitExpr outerKeys layout inner st
  UnaryExpression "!" inner -> do
    res <- emitExpr outerKeys layout inner st
    pure $ do
      (r, KindBool, st1) <- res
      (rDst, st2) <- tAlloc st1
      pure (rDst, KindBool, tEmit Nothing opNot rDst r 0 st2)
  UnaryExpression "-" inner -> do
    res <- emitExpr outerKeys layout inner st
    pure $ case res of
      Just (r, KindInt, st1) -> do
        (rDst, st2) <- tAlloc st1
        pure (rDst, KindInt, tEmit (Just sp) opNeg rDst r 0 st2)
      Just (r, KindFloat, st1) -> do
        (rDst, st2) <- tAlloc st1
        pure (rDst, KindFloat, tEmit (Just sp) opFneg rDst r 0 st2)
      _ -> Nothing
  UnaryExpression "~" inner -> do
    res <- emitExpr outerKeys layout inner st
    pure $ do
      (r, KindInt, st1) <- res
      (rDst, st2) <- tAlloc st1
      pure (rDst, KindInt, tEmit Nothing opBitNot rDst r 0 st2)
  BinaryExpression l op r
    | op == "&&" -> do
        lhs <- emitExpr outerKeys layout l st
        case lhs of
          Just (rL, KindBool, st1) -> case tAlloc st1 of
            Nothing -> pure Nothing
            Just (rDst, st2) -> do
              let st3 = tEmit Nothing opMov rDst rL 0 st2
                  jzPc = tPc st3
                  st4 = tEmit Nothing opJz 0 rL 0 st3
              rhs <- emitExpr outerKeys layout r st4
              pure $ do
                (rR, KindBool, st5) <- rhs
                let st6 = tEmit Nothing opMov rDst rR 0 st5
                pure (rDst, KindBool, tPatchJump jzPc opJz rL (tPc st6) st6)
          _ -> pure Nothing
    | op == "||" -> do
        lhs <- emitExpr outerKeys layout l st
        case lhs of
          Just (rL, KindBool, st1) -> case tAlloc st1 of
            Nothing -> pure Nothing
            Just (rDst, st2) -> do
              let st3 = tEmit Nothing opMov rDst rL 0 st2
                  jnzPc = tPc st3
                  st4 = tEmit Nothing opJnz 0 rL 0 st3
              rhs <- emitExpr outerKeys layout r st4
              pure $ do
                (rR, KindBool, st5) <- rhs
                let st6 = tEmit Nothing opMov rDst rR 0 st5
                pure (rDst, KindBool, tPatchJump jnzPc opJnz rL (tPc st6) st6)
          _ -> pure Nothing
    | otherwise -> do
        lhs <- emitExpr outerKeys layout l st
        case lhs of
          Nothing -> pure Nothing
          Just (rL, kL, st1) -> do
            rhs <- emitExpr outerKeys layout r st1
            pure $ case rhs of
              Just (rR, kR, st2) | kL == kR -> emitBinOp sp op kL rL rR st2
              _ -> Nothing
  _ -> pure Nothing

emitBinOp :: Span -> Text -> TaggedKind -> Word16 -> Word16 -> TState -> Maybe (Word16, TaggedKind, TState)
emitBinOp sp op KindInt rL rR st = case op of
  "+"  -> bin opAdd KindInt
  "-"  -> bin opSub KindInt
  "*"  -> bin opMul KindInt
  "/"  -> bin opDiv KindInt
  "%"  -> bin opRem KindInt
  "&"  -> bin opBitAnd KindInt
  "|"  -> bin opBitOr KindInt
  "^"  -> bin opBitXor KindInt
  "<<" -> bin opShl KindInt
  ">>" -> bin opShr KindInt
  "<"  -> bin opCmpLt KindBool
  "<=" -> bin opCmpLe KindBool
  ">"  -> bin opCmpGt KindBool
  ">=" -> bin opCmpGe KindBool
  "==" -> bin opCmpEq KindBool
  "!=" -> bin opCmpNe KindBool
  _    -> Nothing
 where
  bin opc k = do
    (rDst, st1) <- tAlloc st
    pure (rDst, k, tEmit (Just sp) opc rDst rL rR st1)
emitBinOp sp op KindFloat rL rR st = case op of
  "+"  -> bin opFadd KindFloat rL rR
  "-"  -> bin opFsub KindFloat rL rR
  "*"  -> bin opFmul KindFloat rL rR
  "/"  -> bin opFdiv KindFloat rL rR
  "<"  -> bin opFcmpLt KindBool rL rR
  "<=" -> bin opFcmpLe KindBool rL rR
  ">"  -> bin opFcmpLt KindBool rR rL
  ">=" -> bin opFcmpLe KindBool rR rL
  "==" -> bin opFcmpEq KindBool rL rR
  "!=" -> do
    (rEq, st1) <- tAlloc st
    let st2 = tEmit (Just sp) opFcmpEq rEq rL rR st1
    (rDst, st3) <- tAlloc st2
    pure (rDst, KindBool, tEmit Nothing opNot rDst rEq 0 st3)
  _    -> Nothing
 where
  bin opc k a b = do
    (rDst, st1) <- tAlloc st
    pure (rDst, k, tEmit (Just sp) opc rDst a b st1)
emitBinOp sp op KindBool rL rR st = case op of
  "==" -> do (rDst, st1) <- tAlloc st; pure (rDst, KindBool, tEmit (Just sp) opCmpEq rDst rL rR st1)
  "!=" -> do (rDst, st1) <- tAlloc st; pure (rDst, KindBool, tEmit (Just sp) opCmpNe rDst rL rR st1)
  _    -> Nothing
emitBinOp sp op KindStr rL rR st = case op of
  "==" -> do (rDst, st1) <- tAlloc st; pure (rDst, KindBool, tEmit (Just sp) opStrEq rDst rL rR st1)
  "!=" -> do
    (rEq, st1) <- tAlloc st
    let st2 = tEmit (Just sp) opStrEq rEq rL rR st1
    (rDst, st3) <- tAlloc st2
    pure (rDst, KindBool, tEmit Nothing opNot rDst rEq 0 st3)
  _    -> Nothing
emitBinOp sp op KindBytes rL rR st = emitBinOp sp op KindStr rL rR st
emitBinOp _ _ _ _ _ _ = Nothing

emitInlinedMethodCall
  :: Set Text -> Map Text (Int, TaggedKind) -> Located Expression -> Text -> [Located Expression] -> TState
  -> Evaluator (Maybe (Word16, TaggedKind, TState))
emitInlinedMethodCall outerKeys layout recvExpr methodName args st = do
  currentDepth <- Evaluator (\env -> pure (Done (envDepth env) env))
  if currentDepth >= callLimit
    then pure Nothing
    else do
      recvRes <- emitExpr outerKeys layout recvExpr st
      case recvRes of
        Just (rRecv, kRecv@(KindRecord owner _), st0) -> do
          found <- lookupMethod (declaredOwner owner <> "." <> methodName)
          case found of
            Just (FunctionValue closure)
              | let fn = closureFunction closure
              , not (functionAsync fn)
              , null (closureWitnesses closure)
              , let params = map locatedValue (functionParameters fn)
              , length params == length args + 1
              , all (maybe True (const False) . parameterDefault) params
              , Just (Located _ body) <- functionBody fn -> do
                  argRes <- emitArgs st0 args
                  case argRes of
                    Nothing -> pure Nothing
                    Just (argPairs, st1) -> do
                      let paramNames = map (locatedValue . parameterName) params
                          allPairs = (rRecv, kRecv) : argPairs
                          innerLayout = Map.fromList (zip paramNames (map (\(r, k) -> (fromIntegral r, k)) allPairs))
                          prevDepth = tInlineDepth st1
                          prevCtrl = tAllowCtrl st1
                          prevRetDst = tReturnDst st1
                          prevRetJumps = tReturnJumps st1
                      case body of
                        ExpressionBody expr -> do
                          let stCall = st1{tInlineDepth = prevDepth - 1, tAllowCtrl = False, tReturnDst = Nothing, tReturnJumps = []}
                          res <- emitExpr Set.empty innerLayout expr stCall
                          pure $ (\(r, k, st2) -> (r, k, st2{tInlineDepth = prevDepth, tAllowCtrl = prevCtrl, tReturnDst = prevRetDst, tReturnJumps = prevRetJumps})) <$> res
                        BlockBody blk -> case tAlloc st1 of
                          Nothing -> pure Nothing
                          Just (rRet, st1') -> do
                            let stCall = st1'{tInlineDepth = prevDepth - 1, tAllowCtrl = False, tReturnDst = Just (rRet, Nothing), tReturnJumps = []}
                            res <- emitBlockVal Set.empty innerLayout blk stCall
                            pure $ case res of
                              Just (rFinal, kFinal, st2) ->
                                let okKind = case tReturnDst st2 of
                                      Just (_, Just kPrev) -> kPrev == kFinal
                                      _ -> True
                                 in if not okKind
                                      then Nothing
                                      else
                                        let st3 = tEmit Nothing opMov rRet rFinal 0 st2
                                            exitPc = tPc st3
                                            st4 = foldl (\acc pc -> tPatchJump pc opJmp 0 exitPc acc) st3 (tReturnJumps st3)
                                         in Just (rRet, kFinal, st4{tInlineDepth = prevDepth, tAllowCtrl = prevCtrl, tReturnDst = prevRetDst, tReturnJumps = prevRetJumps})
                              Nothing -> Nothing
            _ -> pure Nothing
        _ -> pure Nothing
 where
  emitArgs cur [] = pure (Just ([], cur))
  emitArgs cur (e : es) = do
    first <- emitExpr outerKeys layout e cur
    case first of
      Nothing -> pure Nothing
      Just (r, k, cur1)
        | isScalarKind k -> case tAlloc cur1 of
            Nothing -> pure Nothing
            Just (rCopy, cur2) -> do
              let cur3 = tEmit Nothing opMov rCopy r 0 cur2
              rest <- emitArgs cur3 es
              pure ((\(rs, cur4) -> ((rCopy, k) : rs, cur4)) <$> rest)
        | otherwise -> do
            rest <- emitArgs cur1 es
            pure ((\(rs, cur2) -> ((r, k) : rs, cur2)) <$> rest)

emitInlinedCall
  :: Set Text -> Map Text (Int, TaggedKind) -> Text -> [Located Expression] -> TState
  -> Evaluator (Maybe (Word16, TaggedKind, TState))
emitInlinedCall outerKeys layout fnName args st = do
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
                Just (argPairs, st1) -> do
                  let paramNames = map (locatedValue . parameterName) params
                      innerLayout = Map.fromList (zip paramNames (map (\(r, k) -> (fromIntegral r, k)) argPairs))
                      prevDepth = tInlineDepth st1
                      prevCtrl = tAllowCtrl st1
                      prevRetDst = tReturnDst st1
                      prevRetJumps = tReturnJumps st1
                  case body of
                    ExpressionBody expr -> do
                      let stCall = st1{tInlineDepth = prevDepth - 1, tAllowCtrl = False, tReturnDst = Nothing, tReturnJumps = []}
                      res <- emitExpr Set.empty innerLayout expr stCall
                      pure $ (\(r, k, st2) -> (r, k, st2{tInlineDepth = prevDepth, tAllowCtrl = prevCtrl, tReturnDst = prevRetDst, tReturnJumps = prevRetJumps})) <$> res
                    BlockBody blk -> case tAlloc st1 of
                      Nothing -> pure Nothing
                      Just (rRet, st1') -> do
                        let stCall = st1'{tInlineDepth = prevDepth - 1, tAllowCtrl = False, tReturnDst = Just (rRet, Nothing), tReturnJumps = []}
                        res <- emitBlockVal Set.empty innerLayout blk stCall
                        pure $ case res of
                          Just (rFinal, kFinal, st2) ->
                            let okKind = case tReturnDst st2 of
                                  Just (_, Just kPrev) -> kPrev == kFinal
                                  _ -> True
                             in if not okKind
                                  then Nothing
                                  else
                                    let st3 = tEmit Nothing opMov rRet rFinal 0 st2
                                        exitPc = tPc st3
                                        st4 = foldl (\acc pc -> tPatchJump pc opJmp 0 exitPc acc) st3 (tReturnJumps st3)
                                     in Just (rRet, kFinal, st4{tInlineDepth = prevDepth, tAllowCtrl = prevCtrl, tReturnDst = prevRetDst, tReturnJumps = prevRetJumps})
                          Nothing -> Nothing
        _ -> pure Nothing
 where
  emitArgs cur [] = pure (Just ([], cur))
  emitArgs cur (e : es) = do
    first <- emitExpr outerKeys layout e cur
    case first of
      Nothing -> pure Nothing
      Just (r, k, cur1)
        | isScalarKind k -> case tAlloc cur1 of
            Nothing -> pure Nothing
            Just (rCopy, cur2) -> do
              let cur3 = tEmit Nothing opMov rCopy r 0 cur2
              rest <- emitArgs cur3 es
              pure ((\(rs, cur4) -> ((rCopy, k) : rs, cur4)) <$> rest)
        | otherwise -> do
            rest <- emitArgs cur1 es
            pure ((\(rs, cur2) -> ((r, k) : rs, cur2)) <$> rest)

emitArrayGet
  :: Span -> Set Text -> Map Text (Int, TaggedKind)
  -> Located Expression -> Located Expression -> TState
  -> Evaluator (Maybe (Word16, TaggedKind, TState))
emitArrayGet sp outerKeys layout arrExpr idxExpr st = do
  base <- emitExpr outerKeys layout arrExpr st
  case base of
    Just (rArr, KindArray ek, st1) -> do
      ix <- emitExpr outerKeys layout idxExpr st1
      pure $ case ix of
        Just (rIdx, KindInt, st2) -> do
          (rDst, st3) <- tAlloc st2
          pure (rDst, ek, tEmit (Just sp) opArrayGet rDst rArr rIdx st3)
        _ -> Nothing
    Just (rTup, KindTuple ks, st1) -> case locatedValue idxExpr of
      LiteralExpression (Tree.ResolvedInteger PlatformSigned n)
        | n >= 0 && n < toInteger (length ks) -> pure $ do
            let idx = fromInteger n :: Int
            (rDst, st2) <- tAlloc st1
            pure (rDst, ks !! idx, tEmit (Just sp) opGetField rDst rTup (fromIntegral idx) st2)
      LiteralExpression lit@(Tree.IntegerValue _) -> do
        selected <- integerKindAt (locatedSpan idxExpr)
        pure $ case integerLiteralValue selected lit of
          IntValue PlatformSigned n | n >= 0 && n < toInteger (length ks) -> do
            let idx = fromInteger n :: Int
            (rDst, st2) <- tAlloc st1
            pure (rDst, ks !! idx, tEmit (Just sp) opGetField rDst rTup (fromIntegral idx) st2)
          _ -> Nothing
      _ -> pure Nothing
    _ -> pure Nothing

emitBlockVal
  :: Set Text -> Map Text (Int, TaggedKind) -> Located Block -> TState
  -> Evaluator (Maybe (Word16, TaggedKind, TState))
emitBlockVal outerKeys layout (Located _ (Block stmts mRes)) st = case mRes of
  Nothing -> pure Nothing
  Just resExpr -> do
    ran <- emitBlock outerKeys layout (Located (locatedSpan resExpr) (Block stmts Nothing)) st
    case ran of
      Nothing -> pure Nothing
      Just (lay1, st1) -> emitExpr outerKeys lay1 resExpr st1

emitBlock
  :: Set Text -> Map Text (Int, TaggedKind) -> Located Block -> TState
  -> Evaluator (Maybe (Map Text (Int, TaggedKind), TState))
emitBlock outerKeys layout (Located _ (Block stmts mRes)) st =
  case mRes of
    Nothing -> go layout st stmts
    Just e -> do
      done <- go layout st stmts
      case done of
        Nothing -> pure Nothing
        Just (lay1, st1) -> fmap (lay1,) <$> emitStmtExpr outerKeys lay1 e st1
 where
  go lay cur [] = pure (Just (lay, cur))
  go lay cur (Located _ stmt : rest) = case stmt of
    ExpressionStatement e -> do
      stepped <- emitStmtExpr outerKeys lay e cur
      case stepped of
        Nothing -> pure Nothing
        Just st1 -> go lay st1 rest
    BreakStatement Nothing Nothing | tAllowCtrl cur ->
      let pc = tPc cur
          st1 = tEmit Nothing opJmp 0 0 0 cur
       in go lay st1{tBreaks = pc : tBreaks st1} rest
    ContinueStatement Nothing | tAllowCtrl cur ->
      let pc = tPc cur
          st1 = tEmit Nothing opJmp 0 0 0 cur
       in go lay st1{tContinues = pc : tContinues st1} rest
    ReturnStatement (Just retExpr)
      | Just (rRet, mPrevKind) <- tReturnDst cur -> do
          res <- emitExpr outerKeys lay retExpr cur
          case res of
            Just (rVal, kVal, st1)
              | isScalarKind kVal, maybe True (== kVal) mPrevKind ->
                  let st2 = tEmit Nothing opMov rRet rVal 0 st1
                      jmpPc = tPc st2
                      st3 = tEmit Nothing opJmp 0 0 0 st2
                   in go lay st3{tReturnDst = Just (rRet, Just kVal), tReturnJumps = jmpPc : tReturnJumps st3} rest
            _ -> pure Nothing
    DeclarationStatement (Located _ (BindingDeclaration _ _ (Located _ nm) _ rhs _)) -> do
      res <- emitExpr outerKeys lay rhs cur
      case res of
        Nothing -> pure Nothing
        Just (rVal, k, st1)
          | isScalarKind k -> case tAlloc st1 of
              Nothing -> pure Nothing
              Just (rSlot, st2) ->
                let st3 = tEmit Nothing opMov rSlot rVal 0 st2
                 in go (Map.insert nm (fromIntegral rSlot, k) lay) st3 rest
          | otherwise ->
              go (Map.insert nm (fromIntegral rVal, k) lay) st1 rest
    _ -> pure Nothing

binderNameOf :: Located Pattern -> Maybe (Maybe Text)
binderNameOf (Located _ WildcardPattern) = Just Nothing
binderNameOf (Located _ (BindingPattern (Located _ nm))) = Just (Just nm)
binderNameOf _ = Nothing

finishNestedArr
  :: Span -> Int -> Int -> Word16 -> Word16 -> Word16 -> [Int] -> [Int] -> Bool
  -> (Map Text (Int, TaggedKind), TState) -> TState
finishNestedArr sp' loopHead' jzPc' rCmp' rIdx' rStep' prevB prevC prevCtrl (_, st4) =
  let stepPc = tPc st4
      st5 = tEmit (Just sp') opAdd rIdx' rIdx' rStep' st4
      st6 = tEmit (Just sp') opLoopBack 0 0 (fromIntegral loopHead') st5
      exitPc = tPc st6
      st7 = tPatchJump jzPc' opJz rCmp' exitPc st6
      st8 = foldl (\acc pc -> tPatchJump pc opJmp 0 exitPc acc) st7 (tBreaks st7)
      st9 = foldl (\acc pc -> tPatchJump pc opJmp 0 stepPc acc) st8 (tContinues st8)
   in st9{tBreaks = prevB, tContinues = prevC, tAllowCtrl = prevCtrl}

compoundOp :: Text -> Maybe Text
compoundOp op = case op of
  "+=" -> Just "+"
  "-=" -> Just "-"
  "*=" -> Just "*"
  "/=" -> Just "/"
  "%=" -> Just "%"
  _    -> Nothing

evalConstElem :: Located Expression -> Evaluator (Maybe (TaggedConst, TaggedKind))
evalConstElem (Located sp e) = case e of
  LiteralExpression (Tree.BoolValue b) -> pure (Just (CBool b, KindBool))
  LiteralExpression (Tree.StringValue txt) -> pure (Just (CStr txt, KindStr))
  LiteralExpression (Tree.FloatValue raw) -> pure $ case parseFloatLiteral raw of
    Just ParsedFloat{parsedFloatFits = True, parsedFloatWidth = Float64Width, parsedFloatValue = d} ->
      Just (CFloat d, KindFloat)
    _ -> Nothing
  LiteralExpression (Tree.ResolvedInteger PlatformSigned n)
    | n >= toInteger (minBound :: Int64), n <= toInteger (maxBound :: Int64) ->
        pure (Just (CInt (fromInteger n), KindInt))
  LiteralExpression lit@(Tree.IntegerValue _) -> do
    selected <- integerKindAt sp
    pure $ case integerLiteralValue selected lit of
      IntValue PlatformSigned n
        | n >= toInteger (minBound :: Int64), n <= toInteger (maxBound :: Int64) ->
            Just (CInt (fromInteger n), KindInt)
      _ -> Nothing
  _ -> pure Nothing

matchRemoveInsert :: Text -> Located Expression -> Maybe (Located Expression, Located Expression)
matchRemoveInsert target (Located _ expr) = case expr of
  CallExpression
    (Located _ (MemberExpression
      (Located _ (CallExpression
        (Located _ (MemberExpression (Located _ (NameExpression (recv :| []))) (Located _ "remove")))
        [idx1]))
      (Located _ "insert")))
    [idx2, valExpr]
    | recv == target, locatedValue idx1 == locatedValue idx2 -> Just (idx1, valExpr)
  _ -> Nothing

isSetHelperBody :: Text -> Text -> Text -> FunctionBody -> Bool
isSetHelperBody pArr pIdx pVal body = case body of
  ExpressionBody e -> matchesBody e
  BlockBody (Located _ (Block [] (Just e))) -> matchesBody e
  _ -> False
 where
  matchesBody e = case matchRemoveInsert pArr e of
    Just (Located _ (NameExpression (i :| [])), Located _ (NameExpression (v :| []))) ->
      i == pIdx && v == pVal
    _ -> False

emitArraySetAssign
  :: Span -> Set Text -> Map Text (Int, TaggedKind)
  -> Text -> Int -> TaggedKind -> Located Expression -> TState
  -> Evaluator (Maybe TState)
emitArraySetAssign sp outerKeys layout nm pos elemKind rhs st =
  case matchRemoveInsert nm rhs of
    Just (idxExpr, valExpr) -> lowerSet idxExpr valExpr
    Nothing -> case locatedValue rhs of
      CallExpression (Located _ (MemberExpression (Located _ (NameExpression (recv :| []))) (Located _ "push"))) [valExpr]
        | recv == nm -> do
            vr <- emitExpr outerKeys layout valExpr st
            pure $ case vr of
              Just (rVal, kVal, st1)
                | kVal == elemKind ->
                    let st2 = tEmit (Just sp) opArrayPush (fromIntegral pos) rVal 0 st1
                        w' = if Set.member nm outerKeys then Set.insert nm (tWrites st2) else tWrites st2
                     in Just st2{tWrites = w'}
              _ -> Nothing
      CallExpression (Located _ (MemberExpression (Located _ (NameExpression (_ :| []))) (Located _ "set")))
        [Located _ (UnaryExpression "&" (Located _ (NameExpression (argArr :| [])))), idxExpr, valExpr]
        | argArr == nm -> lowerSet idxExpr valExpr
      CallExpression (Located _ (NameExpression (fnName :| []))) [Located _ (NameExpression (argArr :| [])), idxExpr, valExpr]
        | argArr == nm, not (Map.member fnName layout) -> do
            found <- lookupName fnName
            case found of
              Just (FunctionValue closure)
                | let fn = closureFunction closure
                , not (functionAsync fn)
                , null (closureWitnesses closure)
                , [p0, p1, p2] <- map (locatedValue . parameterName . locatedValue) (functionParameters fn)
                , Just (Located _ body) <- functionBody fn
                , isSetHelperBody p0 p1 p2 body -> lowerSet idxExpr valExpr
              _ -> pure Nothing
      _ -> pure Nothing
 where
  lowerSet idxExpr valExpr = do
    ix <- emitExpr outerKeys layout idxExpr st
    case ix of
      Just (rIdx, KindInt, st1) -> do
        vr <- emitExpr outerKeys layout valExpr st1
        pure $ case vr of
          Just (rVal, kVal, st2)
            | kVal == elemKind ->
                let st3 = tEmit (Just sp) opArraySet (fromIntegral pos) rIdx rVal st2
                    w' = if Set.member nm outerKeys then Set.insert nm (tWrites st3) else tWrites st3
                 in Just st3{tWrites = w'}
          _ -> Nothing
      _ -> pure Nothing

emitStmtExpr
  :: Set Text -> Map Text (Int, TaggedKind) -> Located Expression -> TState
  -> Evaluator (Maybe TState)
emitStmtExpr outerKeys layout located@(Located _ expr) st = case expr of
  BinaryExpression (Located _ (NameExpression (nm :| []))) op rhs
    | Just baseOp <- compoundOp op
    , Just (pos, kDst) <- Map.lookup nm layout, isScalarKind kDst -> do
        res <- emitExpr outerKeys layout rhs st
        pure $ do
          (rVal, kVal, st1) <- res
          if kVal /= kDst
            then Nothing
            else do
              (rRes, _, st2) <- emitBinOp (locatedSpan located) baseOp kDst (fromIntegral pos) rVal st1
              let st3 = tEmit Nothing opMov (fromIntegral pos) rRes 0 st2
                  w' = if Set.member nm outerKeys then Set.insert nm (tWrites st3) else tWrites st3
              Just st3{tWrites = w'}
  BinaryExpression (Located _ (NameExpression (nm :| []))) "=" rhs
    | Just (pos, kDst) <- Map.lookup nm layout, isScalarKind kDst -> do
        res <- emitExpr outerKeys layout rhs st
        pure $ do
          (rVal, kVal, st1) <- res
          if kVal /= kDst
            then Nothing
            else
              let st2 = tEmit Nothing opMov (fromIntegral pos) rVal 0 st1
                  w' = if Set.member nm outerKeys then Set.insert nm (tWrites st2) else tWrites st2
               in Just st2{tWrites = w'}
  BinaryExpression (Located _ (NameExpression (nm :| []))) "=" rhs
    | Just (pos, KindArray elemKind) <- Map.lookup nm layout ->
        emitArraySetAssign (locatedSpan located) outerKeys layout nm pos elemKind rhs st
  LoopExpression Nothing body -> do
    let prevBreaks = tBreaks st
        prevContinues = tContinues st
        prevCtrl = tAllowCtrl st
        st0 = st{tBreaks = [], tContinues = [], tAllowCtrl = True}
        loopHead = tPc st0
    ran <- emitBlock outerKeys layout body st0
    pure $ do
      (_, st1) <- ran
      let backPc = tPc st1
          st2 = tEmit (Just (locatedSpan located)) opLoopBack 0 0 (fromIntegral loopHead) st1
          exitPc = tPc st2
          st3 = foldl (\acc pc -> tPatchJump pc opJmp 0 exitPc acc) st2 (tBreaks st2)
          st4 = foldl (\acc pc -> tPatchJump pc opJmp 0 backPc acc) st3 (tContinues st3)
      pure st4{tBreaks = prevBreaks, tContinues = prevContinues, tAllowCtrl = prevCtrl}
  ForExpression Nothing binder (Located _ (RangeExpression (Just lowE) inclusive (Just highE))) body ->
    case binderNameOf binder of
      Nothing -> pure Nothing
      Just mVar -> do
        lowRes <- emitExpr outerKeys layout lowE st
        case lowRes of
          Just (rLow, KindInt, st1) -> do
            highRes <- emitExpr outerKeys layout highE st1
            case highRes of
              Just (rHigh, KindInt, st2) -> case do
                (rIdx, s1) <- tAlloc st2
                let s2 = tEmit Nothing opMov rIdx rLow 0 s1
                (rStep, s3) <- tConst (CInt 1) s2
                (rCmp, s4) <- tAlloc s3
                pure (rIdx, rStep, rCmp, s4) of
                Nothing -> pure Nothing
                Just (rIdx, rStep, rCmp, st3) -> do
                  let prevBreaks = tBreaks st3
                      prevContinues = tContinues st3
                      prevCtrl = tAllowCtrl st3
                      st4 = st3{tBreaks = [], tContinues = [], tAllowCtrl = True}
                      loopHead = tPc st4
                      cmpOp = if inclusive then opCmpLe else opCmpLt
                      st5 = tEmit Nothing cmpOp rCmp rIdx rHigh st4
                      jzPc = tPc st5
                      st6 = tEmit Nothing opJz 0 rCmp 0 st5
                      bodyLayout = maybe layout (\nm -> Map.insert nm (fromIntegral rIdx, KindInt) layout) mVar
                  ran <- emitBlock outerKeys bodyLayout body st6
                  pure $ do
                    (_, st7) <- ran
                    let stepPc = tPc st7
                    (stEnd, exitPc) <- if inclusive
                      then do
                        (rAtEnd, s1) <- tAlloc st7
                        let s2 = tEmit Nothing opCmpEq rAtEnd rIdx rHigh s1
                            jnzEnd = tPc s2
                            s3 = tEmit Nothing opJnz 0 rAtEnd 0 s2
                            s4 = tEmit (Just (locatedSpan located)) opAdd rIdx rIdx rStep s3
                            s5 = tEmit (Just (locatedSpan located)) opLoopBack 0 0 (fromIntegral loopHead) s4
                            ep = tPc s5
                        pure (tPatchJump jnzEnd opJnz rAtEnd ep s5, ep)
                      else do
                        let s1 = tEmit (Just (locatedSpan located)) opAdd rIdx rIdx rStep st7
                            s2 = tEmit (Just (locatedSpan located)) opLoopBack 0 0 (fromIntegral loopHead) s1
                        pure (s2, tPc s2)
                    let st8 = tPatchJump jzPc opJz rCmp exitPc stEnd
                        st9 = foldl (\acc pc -> tPatchJump pc opJmp 0 exitPc acc) st8 (tBreaks st8)
                        st10 = foldl (\acc pc -> tPatchJump pc opJmp 0 stepPc acc) st9 (tContinues st9)
                    pure st10{tBreaks = prevBreaks, tContinues = prevContinues, tAllowCtrl = prevCtrl}
              _ -> pure Nothing
          _ -> pure Nothing
  ForExpression Nothing binder arrExpr body ->
    case binderNameOf binder of
      Nothing -> pure Nothing
      Just mVar -> do
        arrRes <- emitExpr outerKeys layout arrExpr st
        case arrRes of
          Just (rArr, KindArray elemKind, st1) -> case do
            (rZero, s1) <- tConst (CInt 0) st1
            (rIdx, s2) <- tAlloc s1
            let s3 = tEmit Nothing opMov rIdx rZero 0 s2
            (rLen, s4) <- tAlloc s3
            let s5 = tEmit (Just (locatedSpan located)) opArrayLen rLen rArr 0 s4
            (rStep, s6) <- tConst (CInt 1) s5
            (rCmp, s7) <- tAlloc s6
            pure (rIdx, rLen, rStep, rCmp, s7) of
            Nothing -> pure Nothing
            Just (rIdx, rLen, rStep, rCmp, st2) -> do
              let prevBreaks = tBreaks st2
                  prevContinues = tContinues st2
                  prevCtrl = tAllowCtrl st2
                  st3 = st2{tBreaks = [], tContinues = [], tAllowCtrl = True}
                  loopHead = tPc st3
                  st4 = tEmit Nothing opCmpLt rCmp rIdx rLen st3
                  jzPc = tPc st4
                  st5 = tEmit Nothing opJz 0 rCmp 0 st4
              case mVar of
                Nothing -> do
                  ran <- emitBlock outerKeys layout body st5
                  pure (finishNestedArr (locatedSpan located) loopHead jzPc rCmp rIdx rStep prevBreaks prevContinues prevCtrl <$> ran)
                Just nm -> case tAlloc st5 of
                  Nothing -> pure Nothing
                  Just (rElem, st6) -> do
                    let st7 = tEmit (Just (locatedSpan located)) opArrayGet rElem rArr rIdx st6
                        bodyLayout = Map.insert nm (fromIntegral rElem, elemKind) layout
                    ran <- emitBlock outerKeys bodyLayout body st7
                    pure (finishNestedArr (locatedSpan located) loopHead jzPc rCmp rIdx rStep prevBreaks prevContinues prevCtrl <$> ran)
          _ -> pure Nothing
  WhileExpression Nothing cond body -> do
    let prevBreaks = tBreaks st
        prevContinues = tContinues st
        prevCtrl = tAllowCtrl st
        st0 = st{tBreaks = [], tContinues = [], tAllowCtrl = True}
        loopHead = tPc st0
    test <- emitExpr outerKeys layout cond st0
    case test of
      Just (rCond, KindBool, st1) -> do
        let jzPc = tPc st1
            st2 = tEmit Nothing opJz 0 rCond 0 st1
        ran <- emitBlock outerKeys layout body st2
        pure $ do
          (_, st3) <- ran
          let backPc = tPc st3
              st4 = tEmit (Just (locatedSpan located)) opLoopBack 0 0 (fromIntegral loopHead) st3
              exitPc = tPc st4
              st5 = tPatchJump jzPc opJz rCond exitPc st4
              st6 = foldl (\acc pc -> tPatchJump pc opJmp 0 exitPc acc) st5 (tBreaks st5)
              st7 = foldl (\acc pc -> tPatchJump pc opJmp 0 backPc acc) st6 (tContinues st6)
          pure st7{tBreaks = prevBreaks, tContinues = prevContinues, tAllowCtrl = prevCtrl}
      _ -> pure Nothing
  IfExpression cond thenBlk mElse -> do
    test <- emitExpr outerKeys layout cond st
    case test of
      Just (rCond, KindBool, st1) -> do
        let jzPc = tPc st1
            st2 = tEmit Nothing opJz 0 rCond 0 st1
        taken <- emitBlock outerKeys layout thenBlk st2
        case taken of
          Nothing -> pure Nothing
          Just (_, st3) -> case mElse of
            Nothing -> pure (Just (tPatchJump jzPc opJz rCond (tPc st3) st3))
            Just elseExpr -> do
              let jmpPc = tPc st3
                  st4 = tEmit Nothing opJmp 0 0 0 st3
                  st5 = tPatchJump jzPc opJz rCond (tPc st4) st4
              alt <- case elseExpr of
                Located _ (BlockExpression blk) -> fmap snd <$> emitBlock outerKeys layout blk st5
                _ -> emitStmtExpr outerKeys layout elseExpr st5
              pure $ do
                st6 <- alt
                pure (tPatchJump jmpPc opJmp 0 (tPc st6) st6)
      _ -> pure Nothing
  _ -> fmap (\(_, _, s) -> s) <$> emitExpr outerKeys layout located st

pokeTaggedSlot :: Ptr Word8 -> Int -> Value -> IO ()
pokeTaggedSlot base idx val = do
  let slot = base `plusPtr` (idx * 16)
  case val of
    BoolValue b -> do
      poke (castPtr slot :: Ptr Word32) (1 :: Word32)
      poke (castPtr (slot `plusPtr` 4) :: Ptr Word32) (0 :: Word32)
      poke (castPtr (slot `plusPtr` 8) :: Ptr Int64) (if b then 1 else 0)
    IntValue _ n -> do
      poke (castPtr slot :: Ptr Word32) (2 :: Word32)
      poke (castPtr (slot `plusPtr` 4) :: Ptr Word32) (0 :: Word32)
      poke (castPtr (slot `plusPtr` 8) :: Ptr Int64) (fromInteger n)
    FloatValue _ d -> do
      poke (castPtr slot :: Ptr Word32) (3 :: Word32)
      poke (castPtr (slot `plusPtr` 4) :: Ptr Word32) (0 :: Word32)
      poke (castPtr (slot `plusPtr` 8) :: Ptr Double) d
    _ -> pure ()

pokeTaggedConst :: Ptr Word8 -> Int -> TaggedConst -> IO ()
pokeTaggedConst base idx c = case c of
  CBool b  -> pokeTaggedSlot base idx (BoolValue b)
  CInt i   -> pokeTaggedSlot base idx (IntValue PlatformSigned (toInteger i))
  CFloat d -> pokeTaggedSlot base idx (FloatValue Float64Width d)
  CStr _   -> pure ()
  CArray _ -> pure ()

constToValue :: TaggedConst -> Value
constToValue c = case c of
  CBool b   -> BoolValue b
  CInt i    -> IntValue PlatformSigned (toInteger i)
  CFloat d  -> FloatValue Float64Width d
  CStr txt  -> StrValue txt
  CArray cs -> ArrayValue (Seq.fromList (map constToValue cs))

peekTaggedSlot :: Ptr Word8 -> Int -> TaggedKind -> IO Value
peekTaggedSlot base idx k = do
  let slot = base `plusPtr` (idx * 16)
      payload = slot `plusPtr` 8
  case k of
    KindBool -> do
      v <- peek (castPtr payload :: Ptr Int64)
      pure (BoolValue (v /= 0))
    KindInt -> do
      v <- peek (castPtr payload :: Ptr Int64)
      pure (IntValue PlatformSigned (toInteger v))
    KindFloat -> do
      d <- peek (castPtr payload :: Ptr Double)
      pure (FloatValue Float64Width d)
    KindStr -> do
      len <- peek (castPtr (slot `plusPtr` 4) :: Ptr Word32)
      ptr <- peek (castPtr payload :: Ptr (Ptr Word8))
      if len == 0 || ptr == nullPtr
        then pure (StrValue Text.empty)
        else do
          bs <- BS.packCStringLen (castPtr ptr, fromIntegral len)
          pure (StrValue (Encoding.decodeUtf8 bs))
    KindArray ek -> do
      len <- peek (castPtr (slot `plusPtr` 4) :: Ptr Word32)
      buf <- peek (castPtr payload :: Ptr (Ptr Word8))
      if len == 0 || buf == nullPtr
        then pure (ArrayValue Seq.empty)
        else do
          elems <- mapM (\i -> peekTaggedSlot buf i ek) [0 .. fromIntegral len - 1]
          pure (ArrayValue (Seq.fromList elems))
    _ -> pure UnitValue

withPackedValues :: Ptr Word8 -> [(Int, Value)] -> IO a -> IO a
withPackedValues _ [] action = action
withPackedValues valPtr ((idx, val) : rest) action = case val of
  StrValue txt ->
    let bs = Encoding.encodeUtf8 txt
        slot = valPtr `plusPtr` (idx * 16)
     in ByteString.unsafeUseAsCStringLen bs $ \(cptr, len) -> do
          poke (castPtr slot :: Ptr Word32) (4 :: Word32)
          poke (castPtr (slot `plusPtr` 4) :: Ptr Word32) (fromIntegral len :: Word32)
          poke (castPtr (slot `plusPtr` 8) :: Ptr (Ptr Word8)) (if len == 0 then nullPtr else castPtr cptr)
          withPackedValues valPtr rest action
  ArrayValue sq ->
    let elems = toList sq
        n = length elems
        slot = valPtr `plusPtr` (idx * 16)
     in allocaBytes (max 1 n * 16) $ \buf ->
          withPackedValues buf (zip [0 ..] elems) $ do
            poke (castPtr slot :: Ptr Word32) (6 :: Word32)
            poke (castPtr (slot `plusPtr` 4) :: Ptr Word32) (fromIntegral n :: Word32)
            poke (castPtr (slot `plusPtr` 8) :: Ptr (Ptr Word8)) buf
            withPackedValues valPtr rest action
  BytesValue bs ->
    let slot = valPtr `plusPtr` (idx * 16)
     in ByteString.unsafeUseAsCStringLen bs $ \(cptr, len) -> do
          poke (castPtr slot :: Ptr Word32) (5 :: Word32)
          poke (castPtr (slot `plusPtr` 4) :: Ptr Word32) (fromIntegral len :: Word32)
          poke (castPtr (slot `plusPtr` 8) :: Ptr (Ptr Word8)) (if len == 0 then nullPtr else castPtr cptr)
          withPackedValues valPtr rest action
  TupleValue elems ->
    let n = length elems
        slot = valPtr `plusPtr` (idx * 16)
     in allocaBytes (max 1 n * 16) $ \buf -> do
          mapM_ (\(i, ev) -> pokeTaggedSlot buf i ev) (zip [0 ..] elems)
          poke (castPtr slot :: Ptr Word32) (7 :: Word32)
          poke (castPtr (slot `plusPtr` 4) :: Ptr Word32) (fromIntegral n :: Word32)
          poke (castPtr (slot `plusPtr` 8) :: Ptr (Ptr Word8)) buf
          withPackedValues valPtr rest action
  RecordValue _ fields ->
    let n = length fields
        slot = valPtr `plusPtr` (idx * 16)
     in allocaBytes (max 1 n * 16) $ \buf -> do
          mapM_ (\(i, (_, fv)) -> pokeTaggedSlot buf i fv) (zip [0 ..] fields)
          poke (castPtr slot :: Ptr Word32) (7 :: Word32)
          poke (castPtr (slot `plusPtr` 4) :: Ptr Word32) (fromIntegral n :: Word32)
          poke (castPtr (slot `plusPtr` 8) :: Ptr (Ptr Word8)) buf
          withPackedValues valPtr rest action
  _ -> do
    pokeTaggedSlot valPtr idx val
    withPackedValues valPtr rest action

executeTaggedRegion :: TaggedRegion -> Env -> [Value] -> Bool -> IO (Either (Eval Value) [(Text, Value)])
executeTaggedRegion region env initial limited =
  let arenaSize = if trNeedsArena region then 262144 else 64
   in withArray (trCode region) $ \codePtr ->
    allocaBytes (regCount * 16) $ \valPtr ->
      allocaBytes arenaSize $ \arenaPtr ->
        alloca $ \faultPcPtr ->
          withPackedValues valPtr (zip [0 ..] initial ++ strConsts) $ do
            mapM_ (\(i, c) -> pokeTaggedConst valPtr i c) (trConsts region)
            let limit = if limited then fromIntegral iterationLimit else (-1 :: Int64)
            fault <- c_pudu_vm_exec_tagged codePtr valPtr (fromIntegral regCount) arenaPtr (fromIntegral arenaSize) limit faultPcPtr
            case fault of
              0 -> do
                finals <- mapM (\(pos, nm, k) -> (nm,) <$> peekTaggedSlot valPtr pos k) (trWritten region)
                pure (Right finals)
              code -> do
                fpc <- fromIntegral <$> peek faultPcPtr
                let sp = Map.findWithDefault (trSpan region) fpc (trSpans region)
                stopped <- faultToEval env sp code
                pure (Left stopped)
 where
  regCount = max 1 (max (length initial) (trRegCount region))
  strConsts =
    [ (i, constToValue c)
    | (i, c) <- trConsts region
    , case c of CStr _ -> True; CArray _ -> True; _ -> False
    ]

faultToEval :: Env -> Span -> Int32 -> IO (Eval Value)
faultToEval env sp code =
  let Evaluator action = case code of
        1 -> abortAt (Just sp) divideByZeroCode divideByZeroMessage Nothing
        2 -> overflow CheckedAdd
        3 -> overflow CheckedSubtract
        4 -> overflow CheckedMultiply
        5 -> overflow CheckedDivide
        6 -> overflow CheckedNegate
        9 -> abortAt (Just sp) "E7004" "index out of range" Nothing
        _ -> abortAt (Just sp) "E7002" "loop exceeded the evaluation step limit"
              (Just "a constant is folded while the compiler runs; restructure the loop")
   in action env
 where
  overflow op =
    abortAt (Just sp) overflowCode
      (overflowMessage PlatformSigned op)
      (Just overflowHelp)
