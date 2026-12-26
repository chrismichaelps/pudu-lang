{-| @Eval.Vm.Tagged.Call — Layer 3: calls to closed module functions and
    record methods, lowered by inlining their bodies a bounded number of levels
    deep. Scalar arguments are copied into fresh registers; aggregate arguments
    share the caller's register, borrowed while the body is lowered so the
    callee never changes the caller's value in place. -}
module Pudu.Eval.Vm.Tagged.Call
  ( bodySpan
  , emitArgs
  , emitCallInto
  , emitInlinedCall
  , emitInlinedMethod
  , emitSelfCall
  , inlinedStill
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Text (Text)
import Data.Maybe (isJust)
import Data.Word (Word16)
import Pudu.Diagnostic (Call (..))
import Pudu.Eval.DeclaredOwner (declaredOwner)
import Pudu.Eval.Env (Env (..), Eval (..), Evaluator (..), callLimit, lookupMethod, lookupName, withCaptured)
import Pudu.Eval.Place (exclusiveParameters)
import Pudu.Eval.Value (Closure (..), Value (..))
import Pudu.Eval.Vm.Tagged.Isa (opCall, opMov)
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), isCopiedKind, joinKind, sameScalar, sharesStorage)
import Pudu.Eval.Vm.Tagged.Reason (expressionAssigns)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Eval.Vm.Tagged.Variant (emitVariant)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  (Block (..), Declaration (..), Expression (..), Function (..), FunctionBody (..), Parameter (..), Statement (..))
import Pudu.Source (Span)

emitInlinedCall :: Emitter -> Layout -> Span -> Text -> [Located Expression] -> TState -> Evaluator (Maybe Emitted)
emitInlinedCall em layout sp fnName args st = guarded $ do
  found <- lookupName fnName
  case found of
    Just (FunctionValue closure)
      | closureSelf closure == Nothing -> do
          prepared <- emitArgs em layout args st
          case prepared of
            Just (pairs, st1) ->
              recorded (ByName fnName) closure st1 <$> inline em sp closure pairs st1{tInlined = []}
            Nothing -> pure Nothing
    Just variant@(SumValue owner label []) -> emitVariant em layout sp owner label args (relying (Held fnName variant) st)
    _ -> pure Nothing

{-| `nm = f(…, nm, …)` for an array or map `nm`: the body is lowered with that
    parameter standing for `nm` itself, and its answer assigned to it. What
    `nm` held is not read after the call, so the body may change it where it
    stands. A body that returns early is lowered as any other call. -}
emitCallInto :: Emitter -> Layout -> Span -> Text -> (Word16, TaggedKind) -> Text -> [Located Expression] -> TState -> Evaluator (Maybe TState)
emitCallInto em layout sp nm (pos, kind) fnName args st
  | isPinned pos st || not (all (Set.null . expressionAssigns) args) || length (filter isTarget args) /= 1 || fmap selfName (tSelf st) == Just fnName = pure Nothing
  | otherwise = guarded $ do
      found <- lookupName fnName
      case found of
        Just (FunctionValue closure)
          | closureSelf closure == Nothing, inlinable closure args st
          , [target] <- [param | (param, arg) <- zip (parameterNames closure) args, isTarget arg]
          , Just body <- closureAnswer closure >>= assignedTo target -> do
              prepared <- emitArgs em layout (filter (not . isTarget) args) st
              case prepared of
                Just (others, st1) | pos `notElem` map fst others -> do
                  let rest = zip (filter (/= target) (parameterNames closure)) others
                      inner = Map.fromList [(name, (fromIntegral r, k)) | (name, (r, k)) <- (target, (pos, kind)) : rest]
                  ran <- withCaptured (closureCaptured closure) $ do
                    self <- plannedSelf (tSelf st1)
                    emBlock em inner body (entering sp closure others st1{tInlined = []} self Nothing st1{tInlined = []})
                  pure $ do
                    (_, st2) <- ran
                    let st3 = leaving others st1 st2
                    pure (relying (Inlined (ByName fnName) (bodySpan closure) (tInlined st3)) st3{tInlined = tInlined st1})
                _ -> pure Nothing
        _ -> pure Nothing
 where
  isTarget (Located _ (NameExpression (name :| []))) = name == nm
  isTarget _ = False

-- | A body as a block, when it has an answer at its end.
closureAnswer :: Closure -> Maybe (Located Block)
closureAnswer closure = case functionBody (closureFunction closure) of
  Just (Located at (ExpressionBody expr)) -> Just (Located at (Block [] (Just expr)))
  Just (Located _ (BlockBody block@(Located _ (Block _ (Just _))))) -> Just block
  _ -> Nothing

{-| The block with its answer assigned to `name`, in each branch of an answer
    that chooses; a branch that answers `name` leaves it as it is. `Nothing`
    when a block may declare the name again, which then means another value. -}
assignedTo :: Text -> Located Block -> Maybe (Located Block)
assignedTo name (Located at (Block statements result))
  | any (declares . locatedValue) statements = Nothing
  | otherwise = Located at . Block statements <$> traverse answered result
 where
  declares statement = case statement of
    DeclarationStatement (Located _ (BindingDeclaration _ _ (Located _ declared) _ _ _)) -> declared == name
    DeclarationStatement _ -> True
    LetPatternStatement{} -> True
    _ -> False
  answered whole@(Located sp expr) = Located sp <$> case expr of
    IfExpression condition yes (Just no) -> IfExpression condition <$> assignedTo name yes <*> (Just <$> answered no)
    BlockExpression block -> BlockExpression <$> assignedTo name block
    NameExpression (held :| []) | held == name -> Just (BlockExpression (Located sp (Block [] Nothing)))
    _ -> Just (BinaryExpression (Located sp (NameExpression (name :| []))) "=" whole)

-- | An inlined body's answer, its calls kept under the name that reached it.
recorded :: Reached -> Closure -> TState -> Maybe Emitted -> Maybe Emitted
recorded reached closure before =
  fmap (\(r, k, st) -> (r, k, relying (Inlined reached (bodySpan closure) (tInlined st)) st{tInlined = tInlined before}))

{-| A call of the function being planned: its arguments must have the kinds
    its frame was planned with. The argument moves and the CALL are left as
    placeholders until the frame width is known, one move per argument and
    per shared constant. -}
emitSelfCall :: Emitter -> Layout -> Span -> SelfCall -> [Located Expression] -> TState -> Evaluator (Maybe Emitted)
emitSelfCall em layout sp self args st = do
  prepared <- emitArgs em layout args st
  pure $ do
    (pairs, st1) <- prepared
    -- An argument may leave pending what its parameter was planned with, not the reverse.
    if zipWith joinKind (selfParams self) (map snd pairs) == map Just (selfParams self) then Just () else Nothing
    (rDst, st2) <- tAlloc st1
    let moves = length pairs + length (selfShared self)
        st3 = iterate (tEmit Nothing opMov 0 0 0) st2 !! moves
        site = CallSite (tPc st3) rDst (map fst pairs)
        st4 = tEmit (Just sp) opCall rDst 0 0 st3
        -- What the call was given may be part of what it answers.
        given = if isCopiedKind (selfResult self) then [] else [r | (r, kind) <- pairs, sharesStorage kind]
    pure (heldTwice (rDst, selfResult self, borrow given st4{tCallSites = site : tCallSites st4}))

-- | The span of the body a closure runs, which names the function it is.
bodySpan :: Closure -> Maybe Span
bodySpan = fmap locatedSpan . functionBody . closureFunction

{-| Whether every name the region inlined still holds the function whose body
    was inlined, each read in the scope of the body that calls it. -}
inlinedStill :: [Inlined] -> Evaluator Bool
inlinedStill inlined = and <$> mapM holds inlined
 where
  holds (Held name value) = maybe False (sameScalar value) <$> lookupName name
  holds (Inlined reached expected within) = do
    found <- case reached of
      ByName name -> lookupName name
      ByMethod key -> lookupMethod key
    case found of
      Just (FunctionValue closure)
        | closureSelf closure == Nothing, bodySpan closure == expected ->
            if null within then pure True else withCaptured (closureCaptured closure) (inlinedStill within)
      _ -> pure False

emitInlinedMethod :: Emitter -> Layout -> Span -> Emitted -> Text -> [Located Expression] -> TState -> Evaluator (Maybe Emitted)
emitInlinedMethod em layout sp (rRecv, kRecv, _) methodName args st = case kRecv of
  KindRecord owner _ -> called owner (const True)
  -- A sum is copied into its slot, so a method that changes it would change a copy.
  KindSum owner _ -> called owner (null . exclusiveParameters . closureFunction)
  _ -> pure Nothing
 where
  called owner admitted = guarded $ do
    let key = declaredOwner owner <> "." <> methodName
    found <- lookupMethod key
    case found of
      Just (FunctionValue closure) | admitted closure -> do
        prepared <- emitArgs em layout args st
        case prepared of
          Just (pairs, st1) ->
            recorded (ByMethod key) closure st1 <$> inline em sp closure ((rRecv, kRecv) : pairs) st1{tInlined = []}
          Nothing -> pure Nothing
      _ -> pure Nothing

guarded :: Evaluator (Maybe a) -> Evaluator (Maybe a)
guarded body = do
  depth <- Evaluator (\env -> pure (Done (envDepth env) env))
  if depth >= callLimit then pure Nothing else body

emitArgs :: Emitter -> Layout -> [Located Expression] -> TState -> Evaluator (Maybe ([(Word16, TaggedKind)], TState))
emitArgs _ _ [] st = pure (Just ([], st))
emitArgs em layout (e : es) st = do
  first <- (>>= holdAcross es) <$> emExpr em layout e st
  case first of
    Nothing -> pure Nothing
    Just (r, k, st1)
      | isCopiedKind k -> case tAlloc st1 of
          Nothing -> pure Nothing
          Just (rCopy, st2) -> continue (rCopy, k) (tEmit Nothing opMov rCopy r 0 st2)
      | otherwise -> continue (r, k) st1
 where
  continue pair st' = fmap (\(rest, st'') -> (pair : rest, st'')) <$> emitArgs em layout es st'

{-| Lowers the closure's body with its parameters bound to `pairs`. A block
    body's `return`s jump to one exit that moves the answer into a fresh
    register; every return must agree on the kind. The body's names are read
    where the closure was declared, and a call of the function being planned
    is one only when its name still means that function there. -}
inline :: Emitter -> Span -> Closure -> [(Word16, TaggedKind)] -> TState -> Evaluator (Maybe Emitted)
inline em sp closure pairs st
  | not (inlinable closure pairs st) = pure Nothing
  | otherwise = withCaptured (closureCaptured closure) (plannedSelf (tSelf st) >>= lowered)
 where
  lowered self = case functionBody fn of
      Just (Located _ (ExpressionBody expr)) -> do
        res <- emExpr em inner expr (enter self Nothing st)
        pure (fmap (\(r, k, st1) -> (r, k, leave st1)) res)
      Just (Located _ (BlockBody blk)) -> case tAlloc st of
        Nothing -> pure Nothing
        Just (rRet, st1) -> do
          res <- emBlockVal em inner blk (enter self (Just (rRet, Nothing)) st1)
          pure $ do
            (rFinal, kFinal, st2) <- res
            kind <- maybe (Just kFinal) (joinKind kFinal) (tReturnDst st2 >>= snd)
            let st3 = answered kind rFinal rRet (tEmit Nothing opMov rRet rFinal 0 st2)
                st4 = tPatchAll (tReturnJumps st3) (tPc st3) st3
            pure (rRet, kind, leave st4)
      Nothing -> pure Nothing
  -- An aggregate answer may be an argument, or part of the caller's by now.
  answered kind from to cur = if isCopiedKind kind then cur else borrow [from, to] cur
  fn = closureFunction closure
  inner = Map.fromList (zip (parameterNames closure) [(fromIntegral r, k) | (r, k) <- pairs])
  enter = entering sp closure pairs st
  leave = leaving pairs st

-- | Whether a call with these arguments may be lowered in place.
inlinable :: Closure -> [a] -> TState -> Bool
inlinable closure args st =
  not (functionAsync fn)
    && null (closureWitnesses closure)
    && length params == length args
    && not (any (isJust . parameterDefault) params)
    && tInlineDepth st > 0
 where
  fn = closureFunction closure
  params = map locatedValue (functionParameters fn)

parameterNames :: Closure -> [Text]
parameterNames = map (locatedValue . parameterName . locatedValue) . functionParameters . closureFunction

-- | The function being planned, while its name still means it where a called body stands.
plannedSelf :: Maybe SelfCall -> Evaluator (Maybe SelfCall)
plannedSelf = maybe (pure Nothing) $ \self -> do
  still <- inlinedStill [Inlined (ByName (selfName self)) (Just (selfBody self)) []]
  pure (if still then Just self else Nothing)

-- | The arguments whose storage the caller owns, and those not pinned yet.
lentBy, pinnedBy :: [(Word16, TaggedKind)] -> TState -> [Word16]
lentBy pairs st = [r | (r, k) <- pairs, not (isCopiedKind k), isOwned r st]
pinnedBy pairs st = [r | (r, k) <- pairs, not (isCopiedKind k), not (isPinned r st)]

-- | The state a called body is lowered in; `before` is the caller's.
entering
  :: Span -> Closure -> [(Word16, TaggedKind)] -> TState -> Maybe SelfCall -> Maybe (Word16, Maybe TaggedKind) -> TState -> TState
entering sp closure pairs before self returnDst cur =
  (pin (pinnedBy pairs before) (lend (lentBy pairs before) cur))
    { tSelf = self, tScoped = tScoped before || isJust (closureCaptured closure), tInlineDepth = tInlineDepth before - 1
    , tAllowCtrl = False, tReturnDst = returnDst, tReturnJumps = []
    , tWithin = Call (closureName closure) (Just sp) : tWithin before }

-- | The caller's state again, after a body lowered from `before`.
leaving :: [(Word16, TaggedKind)] -> TState -> TState -> TState
leaving pairs before cur =
  cur
    { tInlineDepth = tInlineDepth before
    , tSelf = tSelf before
    , tScoped = tScoped before
    , tWithin = tWithin before
    , tAllowCtrl = tAllowCtrl before
    , tReturnDst = tReturnDst before
    , tReturnJumps = tReturnJumps before
    , tBorrowed = foldr Set.delete (tBorrowed cur) (filter (`Set.notMember` tShared cur) (lentBy pairs before))
    , tPinned = foldr Set.delete (tPinned cur) (pinnedBy pairs before)
    }
