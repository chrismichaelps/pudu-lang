{-| @Eval.Vm.Tagged.Emit — Layer 4: the dispatch from expressions, statements
    and blocks to the lowering modules, tied together as the one `Emitter`
    they all receive. A `let` of an aggregate shares the value's register; it
    borrows that register unless the value is a literal built fresh on every
    run. -}
module Pudu.Eval.Vm.Tagged.Emit (emitter) where

import Control.Applicative ((<|>))
import Data.Char (ord)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import GHC.Float (castDoubleToWord64)
import Pudu.Eval.Env (Evaluator, integerKindAt, lookupName)
import Pudu.Eval.Match (integerLiteralValue)
import Pudu.Eval.Value (Value (..))
import Pudu.Eval.Vm.Tagged.Aggregate
import Pudu.Eval.Vm.Tagged.Arith (emitBinOp, emitShift, emitUnary)
import Pudu.Eval.Vm.Tagged.Branch
import Pudu.Eval.Vm.Tagged.Call (emitCallInto, emitInlinedCall, emitSelfCall)
import Pudu.Eval.Vm.Tagged.Character (charFromCodeName, emitCharFromCode)
import Pudu.Eval.Vm.Tagged.Convert (emitConvert)
import Pudu.Eval.Vm.Tagged.Isa (opJmp, opJnz, opJz, opMov)
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), comparesByBits, intSpec, isCopiedKind, isNested, joinKind)
import Pudu.Eval.Vm.Tagged.Loops (emitForArray, emitForRange, emitLoop, emitWhile, whileLetBody)
import Pudu.Eval.Vm.Tagged.Numeric (emitKernel, kernelNamed)
import Pudu.Eval.Vm.Tagged.Path (emitPathAssign, emitPathGrow, isDeep)
import Pudu.Eval.Vm.Tagged.Reason (convertName, convertedTo)
import Pudu.Eval.Vm.Tagged.Qualified (qualifiedName)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Eval.Vm.Tagged.Text (emitShown, emitTextAfter, isShownText)
import Pudu.Eval.Vm.Tagged.Variant (emitNone, emitSome, emitVariant)
import Pudu.FloatLiteral (FloatWidth (..), ParsedFloat (..), parseFloatLiteral)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), namesOwner)
import Pudu.Frontend.Syntax.Tree (Block (..), Declaration (..), Expression (..), Pattern (..), Statement (..))
import qualified Pudu.Frontend.Syntax.Tree as Tree
import Pudu.IntegerLiteral (integerKindFits)

emitter :: Emitter
emitter = Emitter emitExpr emitBlock emitBlockVal emitStmt

constant :: TaggedConst -> TaggedKind -> TState -> Maybe Emitted
constant c kind st = (\(r, st1) -> (r, kind, st1)) <$> tConst c st

-- | A literal's constant and kind, for literals that fit one slot.
literalConst :: Located Expression -> Evaluator (Maybe (TaggedConst, TaggedKind))
literalConst (Located sp expr) = case expr of
  LiteralExpression (Tree.BoolValue b) -> pure (scalarConst (BoolValue b))
  LiteralExpression (Tree.StringValue txt) -> pure (scalarConst (StrValue txt))
  LiteralExpression (Tree.CharValue c) -> pure (scalarConst (CharValue c))
  LiteralExpression (Tree.FloatValue raw) -> pure $ case parseFloatLiteral raw of
    Just ParsedFloat{parsedFloatFits = True, parsedFloatWidth = Float64Width, parsedFloatValue = d} -> scalarConst (FloatValue Float64Width d)
    _ -> Nothing
  LiteralExpression (Tree.ResolvedInteger kind n) -> pure (scalarConst (IntValue kind n))
  LiteralExpression lit@(Tree.IntegerValue _) -> do
    selected <- integerKindAt sp
    pure (scalarConst (integerLiteralValue selected lit))
  _ -> pure Nothing

-- | A scalar value as a constant, for values that fit one slot.
scalarConst :: Value -> Maybe (TaggedConst, TaggedKind)
scalarConst value = case value of
  BoolValue b -> Just (CBool b, KindBool)
  StrValue text -> Just (CStr text, KindStr)
  CharValue c -> Just (CInt (fromIntegral (ord c)), KindChar)
  FloatValue Float64Width d -> Just (CFloat (castDoubleToWord64 d), KindFloat)
  IntValue kind n | Just _ <- intSpec kind, integerKindFits kind n -> Just (CInt (fromInteger n), KindInt kind)
  _ -> Nothing

emitExpr :: Layout -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitExpr layout located@(Located sp expr) st = case expr of
  LiteralExpression _ -> do
    lit <- literalConst located
    pure (lit >>= \(c, kind) -> constant c kind st)
  ArrayExpression elems | not (all isLiteral elems) || null elems -> emitArray emitter layout sp elems st
  ArrayExpression elems -> do
    lits <- traverse literalConst elems
    pure $ case sequence lits of
      Just ((c0, k0) : rest) | all ((== k0) . snd) rest -> constant (CArray (c0 : map fst rest)) (KindArray k0) st
      _ -> Nothing
  NameExpression (nm :| []) -> case Map.lookup nm layout of
    Just entry -> pure (Just (fromIntegral (fst entry), kindOf st entry, st))
    Nothing
      | nm == "None" -> pure (emitNone sp st)
      | otherwise -> do
          found <- lookupName nm
          case found of
            Just variant@(SumValue owner label []) -> emitVariant emitter layout sp owner label [] (relying (Held nm variant) st)
            Just value | tScoped st -> pure $ do
              (c, kind) <- scalarConst value
              constant c kind (relying (Held nm value) st)
            _ -> pure Nothing
  MemberExpression (Located _ (NameExpression (owner :| []))) (Located _ field)
    | namesOwner owner, not (Map.member owner layout) -> do
        found <- qualifiedName owner field
        pure $ do
          (path, value) <- found
          (c, kind) <- scalarConst value
          constant c kind (relying (Held path value) st)
  MemberExpression target (Located _ field) -> emitMember emitter layout sp target field st
  IndexExpression target index -> emitIndex emitter layout sp target index st
  CallExpression (Located _ (NameExpression ("Some" :| []))) [payload]
    | not (Map.member "Some" layout) -> emitSome emitter layout payload st
  CallExpression (Located _ (RecordExpression (ModuleName ("::constructor::" :| ["Option", "Some"])) [])) [payload] ->
    emitSome emitter layout payload st
  RecordExpression (ModuleName ("::constructor::" :| ["Option", "None"])) [] -> pure (emitNone sp st)
  CallExpression (Located _ (RecordExpression (ModuleName ("::constructor::" :| [owner, label])) [])) payload ->
    emitVariant emitter layout sp owner label payload st
  RecordExpression (ModuleName ("::constructor::" :| [owner, label])) [] -> emitVariant emitter layout sp owner label [] st
  CallExpression (Located _ (MemberExpression (Located _ (NameExpression (owner :| []))) (Located _ method))) args
    | tInlineDepth st > 0, namesOwner owner, not (Map.member owner layout) -> do
        found <- qualifiedName owner method
        maybe (pure Nothing) (\(path, _) -> emitInlinedCall emitter layout sp path args st) found
  CallExpression (Located _ (MemberExpression target (Located _ method))) args ->
    emitMethodCall emitter layout sp target method args st
  CallExpression (Located _ callee) [argument]
    | Just target <- convertedTo callee, not (Map.member convertName layout) ->
        emitConvert emitter layout sp target argument st
  CallExpression (Located _ (NameExpression (fnName :| []))) args
    | Just self <- tSelf st, selfName self == fnName, not (Map.member fnName layout) ->
        emitSelfCall emitter layout sp self args st
  CallExpression (Located _ (NameExpression (fnName :| []))) args
    | [argument] <- args, isShownText layout fnName ->
        emitShown emitter layout sp fnName argument st
    | [argument] <- args, fnName == charFromCodeName, not (Map.member fnName layout) ->
        emitCharFromCode emitter layout sp argument st
    | Just kernel <- kernelNamed fnName, not (Map.member fnName layout) ->
        emitKernel emitter layout sp fnName kernel args st
    | tInlineDepth st > 0, not (Map.member fnName layout) -> emitInlinedCall emitter layout sp fnName args st
  RecordExpression path fields -> emitRecord emitter layout sp path fields st
  TupleExpression items | not (null items) -> emitTuple emitter layout sp items st
  IfExpression cond thenBlk (Just elseExpr) -> emitIfValue emitter layout cond thenBlk elseExpr st
  MatchExpression scrutinee arms -> emitMatchValue emitter layout sp scrutinee arms st
  IfLetExpression pattern scrutinee body (Just other) -> emitIfLetValue emitter layout sp pattern scrutinee body other st
  BlockExpression blk -> emitBlockVal layout blk st
  TryExpression value -> emitTry emitter layout value st
  UnaryExpression "&" inner -> emitExpr layout inner st
  UnaryExpression "*" inner -> emitExpr layout inner st
  UnaryExpression op inner -> do
    res <- emitExpr layout inner st
    pure (res >>= \(r, kind, st1) -> emitUnary sp op kind r st1)
  BinaryExpression l "&&" r -> shortCircuit opJz l r
  BinaryExpression l "||" r -> shortCircuit opJnz l r
  BinaryExpression l op r -> do
    lhs <- (>>= holdAcross [r]) <$> emitExpr layout l st
    case lhs of
      Nothing -> pure Nothing
      Just (rL, KindStr, st1) | op == "+" -> emitTextAfter emitter layout sp rL r st1
      Just (rL, kL, st1) -> do
        rhs <- emitExpr layout r st1
        pure $ case rhs of
          Just (rR, kR, st2)
            | op == "<<" || op == ">>" -> emitShift sp (op == "<<") kL kR rL rR st2
            | kL == kR -> emitBinOp sp op kL rL rR st2
            | Just kind <- joinKind kL kR, comparesByBits kind -> emitBinOp sp op kind rL rR st2
          _ -> Nothing
  _ -> pure Nothing
 where
  shortCircuit jumpOp l r = do
    lhs <- emitExpr layout l st
    case lhs of
      Just (rL, KindBool, st1) -> case tAlloc st1 of
        Nothing -> pure Nothing
        Just (rDst, st2) -> do
          let st3 = tEmit Nothing opMov rDst rL 0 st2
              jumpPc = tPc st3
              entered = tEmit Nothing jumpOp 0 rL 0 st3
          rhs <- emitExpr layout r entered
          pure $ do
            (rR, KindBool, st4) <- rhs <|> (rL, KindBool,) <$> skipPart layout entered
            let st5 = tEmit Nothing opMov rDst rR 0 st4
            pure (rDst, KindBool, tPatchJump jumpPc jumpOp rL (tPc st5) st5)
      _ -> pure Nothing

emitBlockVal :: Layout -> Located Block -> TState -> Evaluator (Maybe Emitted)
emitBlockVal layout (Located _ (Block stmts mRes)) st = case mRes of
  Nothing -> pure Nothing
  Just resExpr -> do
    ran <- emitBlock layout (Located (locatedSpan resExpr) (Block stmts Nothing)) st
    case ran of
      Nothing -> pure Nothing
      Just (lay1, st1) -> emitExpr lay1 resExpr st1

emitBlock :: Layout -> Located Block -> TState -> Evaluator (Maybe (Layout, TState))
emitBlock layout (Located _ (Block stmts mRes)) st = do
  done <- go layout st stmts
  case (done, mRes) of
    (Just (lay1, st1), Just e) -> do
      ended <- emitStmt lay1 e st1
      pure (fmap (lay1,) (ended <|> skipPart lay1 st1))
    _ -> pure done
 where
  go lay cur [] = pure (Just (lay, cur))
  -- What follows a statement left out reads what it would have made.
  go lay cur (stmt : rest) = one lay cur stmt >>= maybe (pure ((lay,) <$> skipPart lay cur)) (\(lay1, st1) -> go lay1 st1 rest)
  one lay cur (Located _ stmt) = case stmt of
    ExpressionStatement e -> do
      stepped <- emitStmt lay e cur
      pure ((lay,) <$> stepped)
    BreakStatement Nothing Nothing | tAllowCtrl cur ->
      stepTo lay (jumpOut (\st1 pc -> st1{tBreaks = pc : tBreaks st1}) cur)
    ContinueStatement Nothing | tAllowCtrl cur ->
      stepTo lay (jumpOut (\st1 pc -> st1{tContinues = pc : tContinues st1}) cur)
    -- Only the loop itself: a called body that answers nothing is not lowered.
    ReturnStatement Nothing | null (tWithin cur), Nothing <- tSelf cur, Just (_, Nothing) <- tReturnDst cur ->
      stepTo lay (jumpOut (\st1 pc -> st1{tReturnJumps = pc : tReturnJumps st1}) cur)
    ReturnStatement (Just retExpr)
      | Just (rRet, mPrevKind) <- tReturnDst cur -> do
          res <- emitExpr lay retExpr cur
          case res of
            Just (rVal, kVal, st1)
              | isNested kVal
              , Just joined <- maybe (Just kVal) (joinKind kVal) mPrevKind ->
                  let (_, _, shared) = heldTwice (rVal, kVal, st1)
                      st2 = tEmit Nothing opMov rRet rVal 0 shared
                      st3 = jumpOut (\s pc -> s{tReturnJumps = pc : tReturnJumps s}) st2
                   in stepTo lay st3{tReturnDst = Just (rRet, Just joined)}
            _ -> pure Nothing
    DeclarationStatement (Located _ (BindingDeclaration _ _ (Located _ nm) _ rhs _)) -> do
      res <- emitExpr lay rhs cur
      case res of
        Nothing -> pure Nothing
        Just (rVal, k, st1)
          | isCopiedKind k -> case tAlloc st1 of
              Nothing -> pure Nothing
              Just (rSlot, st2) -> stepTo (Map.insert nm (fromIntegral rSlot, k) lay) (tEmit Nothing opMov rSlot rVal 0 st2)
          | isFresh rhs -> stepTo (Map.insert nm (fromIntegral rVal, k) lay) st1
          | otherwise -> case tAlloc st1 of
              Nothing -> pure Nothing
              Just (rSlot, st2) ->
                let st3 = borrow [rSlot, rVal] (tEmit Nothing opMov rSlot rVal 0 st2)
                 in stepTo (Map.insert nm (fromIntegral rSlot, k) lay) st3
    LetPatternStatement _ pattern _ rhs ->
      emitLetPattern emitter lay pattern rhs cur
    _ -> pure Nothing
  stepTo lay cur = pure (Just (lay, cur))
  jumpOut record cur = record (tEmit Nothing opJmp 0 0 0 cur) (tPc cur)

-- | Whether the expression builds a new aggregate every time it runs.
isFresh :: Located Expression -> Bool
isFresh (Located _ expr) = case expr of
  RecordExpression _ _ -> True
  TupleExpression _ -> True
  ArrayExpression elems -> null elems || not (all isLiteral elems)
  _ -> False

isLiteral :: Located Expression -> Bool
isLiteral (Located _ expr) = case expr of
  LiteralExpression _ -> True
  _ -> False

emitStmt :: Layout -> Located Expression -> TState -> Evaluator (Maybe TState)
emitStmt layout located@(Located sp expr) st = case expr of
  BinaryExpression (Located _ (NameExpression (nm :| []))) "=" rhs
    | Just entry@(pos, _) <- Map.lookup nm layout -> assign (fromIntegral pos) (kindOf st entry) nm rhs
  BinaryExpression target "=" rhs | isDeep target -> do
    grown <- emitPathGrow emitter layout target rhs st
    maybe (emitPathAssign emitter layout target rhs st) (pure . Just) grown
  BinaryExpression target@(Located _ (MemberExpression (Located _ (NameExpression (nm :| []))) (Located _ field))) "=" rhs
    | Just entry@(pos, _) <- Map.lookup nm layout ->
        growingFirst target rhs (emitFieldAssign emitter layout sp (fromIntegral pos) (kindOf st entry) field rhs st)
  BinaryExpression target@(Located _ (IndexExpression (Located _ (NameExpression (nm :| []))) idx)) "=" rhs
    | Just entry@(pos, _) <- Map.lookup nm layout
    , KindArray element <- kindOf st entry ->
        growingFirst target rhs (emitIndexAssign emitter layout sp (fromIntegral pos) element idx rhs st)
  LoopExpression Nothing body -> emitLoop emitter layout sp body st
  WhileLetExpression Nothing pattern subject body -> emitLoop emitter layout sp (whileLetBody sp pattern subject body) st
  WhileExpression Nothing cond body -> emitWhile emitter layout sp cond body st
  ForExpression Nothing binder (Located _ (RangeExpression (Just lowE) inclusive (Just highE))) body
    | Just mVar <- binderName binder -> emitForRange emitter layout sp mVar lowE inclusive highE body st
  ForExpression Nothing binder arrExpr body
    | Just mVar <- binderName binder -> emitForArray emitter layout sp mVar arrExpr body st
  IfExpression cond thenBlk mElse -> emitIfStmt emitter layout cond thenBlk mElse st
  IfLetExpression pattern scrutinee body mElse -> emitIfLet emitter layout sp pattern scrutinee body mElse st
  MatchExpression scrutinee arms -> emitMatchStmt emitter layout sp scrutinee arms st
  BlockExpression blk -> fmap snd <$> emitBlock layout blk st
  _ -> fmap (\(_, _, s) -> s) <$> emitExpr layout located st
 where
  growingFirst target rhs otherwise' = emitPathGrow emitter layout target rhs st >>= maybe otherwise' (pure . Just)
  assign pos kDst nm rhs = case kDst of
    KindArray element -> orWhole (emitArrayAssign emitter layout sp nm pos element rhs st)
    KindMap keyKind valueKind -> orWhole (emitMapAssign emitter layout sp nm pos keyKind valueKind rhs st)
    _ -> whole pos kDst rhs
   where
    orWhole special = special >>= maybe (called >>= maybe (whole pos kDst rhs) (pure . Just)) (pure . Just)
    called = case locatedValue rhs of
      CallExpression (Located _ (NameExpression (fnName :| []))) args | not (Map.member fnName layout) ->
        emitCallInto emitter layout (locatedSpan rhs) nm (pos, kDst) fnName args st
      _ -> pure Nothing
  whole pos kDst rhs = do
    res <- emitExpr layout rhs st
    pure $ do
      (rVal, kVal, st1) <- res
      joined <- joinKind kDst kVal
      let st2 = refine pos joined (tEmit Nothing opMov pos rVal 0 st1)
          st3 = if isCopiedKind joined || isFresh rhs then st2 else borrow [pos, rVal] st2
      Just (markWrite pos st3)

binderName :: Located Pattern -> Maybe (Maybe Text)
binderName (Located _ WildcardPattern) = Just Nothing
binderName (Located _ (BindingPattern (Located _ nm))) = Just (Just nm)
binderName _ = Nothing
