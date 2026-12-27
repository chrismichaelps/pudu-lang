{-| @Eval.Vm.Tagged.Loops — Layer 3: loops nested inside a region. Each loop
    keeps its own `break` and `continue` lists. A `for` over an array reads
    the array's length once, as the evaluator walks the array it was given, so
    a body that assigns the iterated name stays off the VM. -}
module Pudu.Eval.Vm.Tagged.Loops
  ( emitForArray
  , emitForRange
  , emitLoop
  , emitWhile
  , whileLetBody
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Text (Text)
import Data.Word (Word16, Word8)
import Pudu.Eval.Env (Evaluator)
import Pudu.Eval.Vm.Tagged.Isa
import Pudu.Eval.Vm.Tagged.Kind (IntSpec (..), TaggedKind (..), intSpec, isCopiedKind)
import Pudu.Eval.Vm.Tagged.Reason (aliasedNames, assignedNames)
import Pudu.Eval.Vm.Tagged.Reclaim (Turn, closeTurn, openTurn)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Block (..), Expression (..), Pattern, Statement (..))
import Pudu.Source (Span)

{-| `while let P = s { body }` as the loop it means: each turn tests the
    pattern again, and a subject that no longer matches leaves the loop.
    `continue` reaches the test again and `break` leaves, as they do in the
    `while let` itself. -}
whileLetBody :: Span -> Located Pattern -> Located Expression -> Located Block -> Located Block
whileLetBody sp pattern subject body =
  Located sp (Block [Located sp (ExpressionStatement (Located sp (IfLetExpression pattern subject body (Just leave))))] Nothing)
 where
  leave = Located sp (BlockExpression (Located sp (Block [Located sp (BreakStatement Nothing Nothing)] Nothing)))

{-| The names a body plainly makes share an aggregate, borrowed before it is
    lowered. It saves `withTurns` a second lowering; what it misses is found
    there. -}
guardAliases :: Layout -> Located Block -> TState -> TState
guardAliases layout body =
  borrow
    [ fromIntegral pos
    | (holder, source) <- Set.toList (aliasedNames body)
    , Just (_, held) <- [Map.lookup holder layout]
    , not (isCopiedKind held)
    , name <- [holder, source]
    , Just (pos, _) <- [Map.lookup name layout]
    ]

{-| A loop's own scope, with an instruction before its head kept for a mark.
    A turn begins with what the one before it left: the registers it shared and
    the kinds it filled. A loop that ends with more of either than it began
    with is lowered again from there. Each time adds a register or fills part
    of a kind, so it ends. A part left out for a kind still pending must be in
    the last lowering. -}
withTurns :: Layout -> Located Block -> TState -> (Turn -> TState -> Evaluator (Maybe (TState, Int, Int))) -> Evaluator (Maybe TState)
withTurns layout block st body = case openTurn (guardAliases layout block st) of
  Nothing -> pure Nothing
  Just (turn, st1) -> fmap (\ended -> outOfLoop st ended{tSkipped = tSkipped st}) <$> steady turn st1{tSkipped = False}
 where
  steady turn start = do
    lowered <- withLoopScope start (body turn)
    case lowered of
      Just ended
        | Just again <- nextTurn layout start ended -> steady turn again
        | tSkipped ended -> pure Nothing
      _ -> pure lowered

emitLoop :: Emitter -> Layout -> Span -> Located Block -> TState -> Evaluator (Maybe TState)
emitLoop em layout sp body st = withTurns layout body st $ \turn st0 -> do
  let loopHead = tPc st0
  ran <- emBlock em layout body st0
  pure $ do
    (_, st1) <- ran
    let backPc = tPc st1
        st2 = tEmit (Just sp) opLoopBack 0 0 (fromIntegral loopHead) (closeTurn layout turn loopHead st1)
    pure (st2, tPc st2, backPc)

emitWhile :: Emitter -> Layout -> Span -> Located Expression -> Located Block -> TState -> Evaluator (Maybe TState)
emitWhile em layout sp cond body st = withTurns layout body st $ \turn st0 -> do
  let loopHead = tPc st0
  test <- emExpr em layout cond st0
  case test of
    Just (rCond, KindBool, st1) -> do
      let jzPc = tPc st1
      ran <- emBlock em layout body (tEmit Nothing opJz 0 rCond 0 st1)
      pure $ do
        (_, st2) <- ran
        let backPc = tPc st2
            st3 = tEmit (Just sp) opLoopBack 0 0 (fromIntegral loopHead) (closeTurn layout turn loopHead st2)
            exitPc = tPc st3
        pure (tPatchJump jzPc opJz rCond exitPc st3, exitPc, backPc)
    _ -> pure Nothing

{-| The comparison and step of a range over `kind`; 64-bit unsigned compares
    and steps as unsigned. -}
rangeOps :: TaggedKind -> Maybe (Word8, Word8, Word8)
rangeOps kind = case kind of
  KindInt intKind -> do
    spec <- intSpec intKind
    pure $
      if specWidth spec == 64 && not (specSigned spec)
        then (opUcmpLt, opUcmpLe, opUadd)
        else (opCmpLt, opCmpLe, opAdd)
  _ -> Nothing

emitForRange
  :: Emitter -> Layout -> Span -> Maybe Text -> Located Expression -> Bool -> Located Expression -> Located Block -> TState
  -> Evaluator (Maybe TState)
emitForRange em layout sp mVar lowE inclusive highE body st = do
  lowRes <- emExpr em layout lowE st
  case lowRes of
    Nothing -> pure Nothing
    Just (rLow, kLow, st1) -> do
      highRes <- emExpr em layout highE st1
      case highRes of
        Just (rHigh, kHigh, st2) | kHigh == kLow, Just ops <- rangeOps kLow -> case prepared rLow st2 of
          Nothing -> pure Nothing
          Just (rIdx, rStep, rCmp, st3) -> rangeLoop em layout sp mVar kLow ops inclusive rIdx rHigh rStep rCmp body st3
        _ -> pure Nothing
 where
  prepared rLow cur = do
    (rIdx, s1) <- tAlloc cur
    (rStep, s2) <- tConst (CInt 1) (tEmit Nothing opMov rIdx rLow 0 s1)
    (rCmp, s3) <- tAlloc s2
    pure (rIdx, rStep, rCmp, s3)

{-| The range loop proper. An inclusive range tests for its last value before
    stepping, so the step never passes the kind's end. -}
rangeLoop
  :: Emitter -> Layout -> Span -> Maybe Text -> TaggedKind -> (Word8, Word8, Word8) -> Bool
  -> Word16 -> Word16 -> Word16 -> Word16 -> Located Block -> TState
  -> Evaluator (Maybe TState)
rangeLoop em layout sp mVar kind (ltOp, leOp, addOp) inclusive rIdx rHigh rStep rCmp body st =
  withTurns layout body st $ \turn st0 -> do
    let loopHead = tPc st0
        st1 = tEmit Nothing (if inclusive then leOp else ltOp) rCmp rIdx rHigh st0
        jzPc = tPc st1
        bodyLayout = maybe layout (\nm -> Map.insert nm (fromIntegral rIdx, kind) layout) mVar
    ran <- emBlock em bodyLayout body (tEmit Nothing opJz 0 rCmp 0 st1)
    pure $ do
      (_, ended) <- ran
      let stepPc = tPc ended
          st2 = closeTurn layout turn (jzPc + 1) ended
      (st3, exitPc) <-
        if inclusive
          then do
            (rAtEnd, s1) <- tAlloc st2
            let s2 = tEmit Nothing opCmpEq rAtEnd rIdx rHigh s1
                jnzEnd = tPc s2
                s3 = tEmit Nothing opJnz 0 rAtEnd 0 s2
                s4 = tEmit (Just sp) addOp rIdx rIdx rStep s3
                s5 = tEmit (Just sp) opLoopBack 0 0 (fromIntegral loopHead) s4
            pure (tPatchJump jnzEnd opJnz rAtEnd (tPc s5) s5, tPc s5)
          else do
            let s1 = tEmit (Just sp) addOp rIdx rIdx rStep st2
                s2 = tEmit (Just sp) opLoopBack 0 0 (fromIntegral loopHead) s1
            pure (s2, tPc s2)
      pure (tPatchJump jzPc opJz rCmp exitPc st3, exitPc, stepPc)

emitForArray
  :: Emitter -> Layout -> Span -> Maybe Text -> Located Expression -> Located Block -> TState
  -> Evaluator (Maybe TState)
emitForArray em layout sp mVar arrExpr body st
  | Located _ (NameExpression (name :| [])) <- arrExpr, Set.member name (assignedNames body) = pure Nothing
  | otherwise = do
      arrRes <- emExpr em layout arrExpr st
      case arrRes of
        Just (rArr, KindArray element, st1) -> case prepared rArr st1 of
          Nothing -> pure Nothing
          Just (rIdx, rLen, rStep, rCmp, st2) -> withTurns layout body st2 $ \turn st3 -> do
            let loopHead = tPc st3
                st4 = tEmit Nothing opCmpLt rCmp rIdx rLen st3
                jzPc = tPc st4
                st5 = tEmit Nothing opJz 0 rCmp 0 st4
            bound <- case mVar of
              Nothing -> pure (Just (layout, st5))
              Just nm -> pure $ do
                (rElem, st6) <- tAlloc st5
                let (_, _, st7) = heldTwice (rElem, element, tNaming element (tEmit (Just sp) (keptItem element) rElem rArr rIdx st6))
                pure (Map.insert nm (fromIntegral rElem, element) layout, st7)
            case bound of
              Nothing -> pure Nothing
              Just (bodyLayout, st6) -> do
                ran <- emBlock em bodyLayout body st6
                pure $ do
                  (_, st7) <- ran
                  let stepPc = tPc st7
                      st8 = tEmit (Just sp) opAdd rIdx rIdx rStep (closeTurn layout turn (jzPc + 1) st7)
                      st9 = tEmit (Just sp) opLoopBack 0 0 (fromIntegral loopHead) st8
                      exitPc = tPc st9
                  pure (tPatchJump jzPc opJz rCmp exitPc st9, exitPc, stepPc)
        _ -> pure Nothing
 where
  prepared rArr cur = do
    (rZero, s1) <- tConst (CInt 0) cur
    (rIdx, s2) <- tAlloc s1
    (rLen, s3) <- tAlloc (tEmit Nothing opMov rIdx rZero 0 s2)
    (rStep, s4) <- tConst (CInt 1) (tEmit (Just sp) opArrayLen rLen rArr 0 s3)
    (rCmp, s5) <- tAlloc s4
    pure (rIdx, rLen, rStep, rCmp, s5)
