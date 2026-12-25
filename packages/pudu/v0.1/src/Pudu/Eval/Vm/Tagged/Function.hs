{-| @Eval.Vm.Tagged.Function — Layer 5: a whole self-calling function planned
    as one tagged region. The body runs in register windows of one width; a
    call to the function's own name moves its arguments, and the constants
    every frame shares, into the next window and runs the body there. The
    answer leaves the outermost frame in register 0. -}
module Pudu.Eval.Vm.Tagged.Function (planTaggedFunction) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Data.Word (Word16, Word64)
import Pudu.Eval.Env (Evaluator)
import Pudu.Eval.Vm.Tagged.Emit (emitter)
import Pudu.Eval.Vm.Tagged.Isa (encodeInsn, opCall, opHalt, opMov, opRet)
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), isCopiedKind, platformInt)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Block (..), FunctionBody (..), Statement (..))
import Pudu.Source (Span)

-- | The widest frame a function region may use, in registers.
frameLimit :: Int
frameLimit = 1024

-- | How many times planning may start again with what the last plan learned.
planAttempts :: Int
planAttempts = 3

{-| Plans `body` with `params` in the first registers; a body that never
    calls itself is left to the evaluator, which runs it as cheaply. The answer kind and
    the shared constants are only known once the body is planned, so a plan
    that assumed others starts again with what it found. `scoped` says the
    function has a declaring scope, whose scalars the plan may hold. -}
planTaggedFunction :: Bool -> Text -> Span -> [(Text, TaggedKind)] -> FunctionBody -> Evaluator (Maybe TaggedRegion)
planTaggedFunction scoped name bodySpan params body = firstPlan answerGuesses
 where
  -- A wrong guess can stop the body from planning at all, so each is tried.
  firstPlan [] = pure Nothing
  firstPlan (guess : rest) = attempt planAttempts guess [] >>= maybe (firstPlan rest) (pure . Just)
  layout = Map.fromList [(nm, (i, k)) | (i, (nm, k)) <- zip [0 ..] params]
  arity = length params
  attempt 0 _ _ = pure Nothing
  attempt n assumed shared = do
    planned <- planOnce assumed shared
    case planned of
      Nothing -> pure Nothing
      Just (kind, agreed, st)
        | agreed && kind == assumed && Map.keys (tConsts st) == shared -> pure (finish kind st)
        | otherwise -> attempt (n - 1) kind (Map.keys (tConsts st))
  planOnce assumed shared = case seeded shared of
    Nothing -> pure Nothing
    Just (st0, sharedRegs) -> case tAlloc st0 of
      Nothing -> pure Nothing
      Just (rRet, st1) -> do
        let self = SelfCall name bodySpan (map snd params) assumed sharedRegs
            entered = st1{tSelf = Just self, tScoped = scoped, tAllowCtrl = False, tReturnDst = Just (rRet, Nothing)}
        res <- case body of
          ExpressionBody expr -> fmap tailValue <$> emExpr emitter layout expr entered
          BlockBody blk@(Located _ (Block stmts Nothing))
            | endsInReturn stmts -> fmap (\(_, st2) -> (Nothing, st2)) <$> emBlock emitter layout blk entered
          BlockBody blk -> fmap tailValue <$> emBlockVal emitter layout blk entered
        pure $ do
          (tailed, st2) <- res
          let returned = tReturnDst st2 >>= snd
          -- Where the tail and a `return` disagree, the one not read from the
          -- assumed kind is what the next attempt assumes.
          (kind, agreed) <- case (tailed, returned) of
            (Just (_, kFinal), Just kReturned)
              | kReturned /= kFinal -> Just (if kFinal == assumed then kReturned else kFinal, False)
            (Just (_, kFinal), _) -> Just (kFinal, True)
            (Nothing, found) -> (,True) <$> found
          if answerable kind then Just () else Nothing
          let st3 = maybe st2 (\(rFinal, _) -> tEmit Nothing opMov rRet rFinal 0 st2) tailed
              st4 = tPatchAll (tReturnJumps st3) (tPc st3) st3
              st5 = tEmit Nothing opRet 0 rRet 0 st4
          pure (kind, agreed, tEmit Nothing opHalt 0 0 0 st5)
  -- The shared constants take the registers after the parameters, in order.
  -- An aggregate argument shares its caller's storage, so no frame writes it in place.
  start = borrow [fromIntegral i | (i, (_, k)) <- zip [0 :: Int ..] params, not (isCopiedKind k)] (initTState arity arity)
  seeded shared = go shared start []
   where
    go [] st regs = Just (st, reverse regs)
    go (c : cs) st regs = do
      (reg, st1) <- tConst c st
      go cs st1 (reg : regs)
  finish kind st
    | null (tCallSites st) || stride <= 0 || stride > frameLimit = Nothing
    | otherwise = do
        region <- finishRegion bodySpan Map.empty st{tRevCode = reverse (patchCalls stride sharedRegs (reverse (tRevCode st)) (tCallSites st))}
        pure region{trResult = Just kind, trInlined = Inlined (ByName name) (Just bodySpan) [] : trInlined region}
   where
    stride = tNextReg st
    sharedRegs = Map.elems (tConsts st)

tailValue :: Emitted -> (Maybe (Word16, TaggedKind), TState)
tailValue (r, kind, st) = (Just (r, kind), st)

-- | A block that never reaches its end: its last statement returns.
endsInReturn :: [Located Statement] -> Bool
endsInReturn stmts = case reverse stmts of
  Located _ (ReturnStatement (Just _)) : _ -> True
  _ -> False

-- | The answer kinds tried first, before planning has seen the body's own.
answerGuesses :: [TaggedKind]
answerGuesses = [platformInt, KindFloat, KindBool, KindStr]

-- | A kind register 0 can hand back to the evaluator.
answerable :: TaggedKind -> Bool
answerable kind = isCopiedKind kind || kind == KindStr

{-| Fills each call's placeholders: the arguments move to the start of the
    next window, the shared constants to their own registers in it, and the
    CALL names the window width and the body's first instruction. -}
patchCalls :: Int -> [Word16] -> [Word64] -> [CallSite] -> [Word64]
patchCalls stride sharedRegs = foldl patchOne
 where
  width = fromIntegral stride :: Word16
  patchOne code (CallSite callPc rDst args) =
    let moves =
          [encodeInsn opMov (width + i) r 0 | (i, r) <- zip [0 ..] args]
            ++ [encodeInsn opMov (width + r) r 0 | r <- sharedRegs]
        start = callPc - length moves
        (before, rest) = splitAt start code
     in before ++ moves ++ [encodeInsn opCall rDst width 0] ++ drop (length moves + 1) rest
