{-| @Eval.Vm.Tagged.Aggregate — Layer 3: arrays, records, tuples, Options and
    maps. Reads lower to field, element and table lookups.
    An aggregate inside another is shared: reading one borrows the register it
    is read into, and storing one borrows the register it came from. Writes
    change a register's storage in place, so they lower only on a register the
    region owns, never on one that is borrowed. A write that fills
    a pending part of a kind (the element of an empty array, the value of an
    empty map, the payload of `None`) refines the register's kind. -}
module Pudu.Eval.Vm.Tagged.Aggregate
  ( emitArray
  , emitArrayAssign
  , emitFieldAssign
  , emitIndex
  , emitIndexAssign
  , emitMapAssign
  , emitMember
  , emitMethodCall
  , emitRecord
  , emitTuple
  , owning
  , settled
  , storedAs
  ) where

import Data.List (sort)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Text (Text)
import Data.Word (Word16, Word8)
import Pudu.Eval.Env (Eval (..), Evaluator (..), integerKindAt, lookupName, envRecordFields)
import Pudu.Eval.Match (integerLiteralValue)
import Pudu.Eval.Value (Closure (..), Value (..))
import Pudu.Eval.Vm.Tagged.Call (bodySpan, emitInlinedMethod)
import Pudu.Eval.Vm.Tagged.Isa
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), isKeyKind, isNested, joinKind, mentions, platformInt, recordKind, sharesStorage)
import Pudu.Eval.Vm.Tagged.Numeric (emitNumericMethod, numericMethodOf)
import Pudu.Eval.Vm.Tagged.Reason (expressionAssigns, rootName)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Eval.Vm.Tagged.Variant (someWhen)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText)
import Pudu.Frontend.Syntax.Tree
  ( Block (..), Expression (..), FieldInit (..), Function (..), FunctionBody (..), Parameter (..) )
import qualified Pudu.Frontend.Syntax.Tree as Tree
import Pudu.Source (Span)
import Pudu.IntegerLiteral (IntegerKind (..))
import Pudu.TuplePart (tuplePart)

alloc1 :: TaggedKind -> (Word16 -> TState -> TState) -> TState -> Maybe Emitted
alloc1 kind emit st = do
  (rDst, st1) <- tAlloc st
  pure (rDst, kind, emit rDst st1)

{-| What becomes of an array or record read out of another: the register keeps
    it, or the next read passes through it and it is not read again. -}
data Use = Kept | Passing

emitMember :: Emitter -> Layout -> Span -> Located Expression -> Text -> TState -> Evaluator (Maybe Emitted)
emitMember = emitMemberFor Kept

emitMemberFor :: Use -> Emitter -> Layout -> Span -> Located Expression -> Text -> TState -> Evaluator (Maybe Emitted)
emitMemberFor use em layout sp target field st = do
  base <- emitPassing em layout target st
  pure $ case base of
    Just (rRec, KindRecord _ fields, st1) -> do
      (idx, kind) <- Map.lookup field fields
      fieldAt use sp rRec idx kind st1
    Just (rTup, KindTuple kinds, st1) -> do
      idx <- tuplePart (length kinds) field
      tupleAt use sp rTup kinds idx st1
    _ -> Nothing

fieldAt :: Use -> Span -> Word16 -> Int -> TaggedKind -> TState -> Maybe Emitted
fieldAt use sp base idx kind = readInner use (keptField kind) opViewField kind (\op d -> tEmit (Just sp) op d base (fromIntegral idx))

tupleAt :: Use -> Span -> Word16 -> [TaggedKind] -> Int -> TState -> Maybe Emitted
tupleAt use sp rTup kinds idx st
  | idx >= 0 && idx < length kinds = fieldAt use sp rTup idx (kinds !! idx) st
  | otherwise = Nothing

readInner :: Use -> Word8 -> Word8 -> TaggedKind -> (Word8 -> Word16 -> TState -> TState) -> TState -> Maybe Emitted
readInner use keeping viewing kind instruction st = case use of
  Passing | sharesStorage kind -> alloc1 kind (instruction viewing) st
  _ -> heldTwice <$> alloc1 kind (\d -> tNaming kind . instruction keeping d) st

{-| The value a read goes through. A field or element of a name in the layout is
    passed through without counting as held; anything else is evaluated as usual. -}
emitPassing :: Emitter -> Layout -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitPassing em layout located@(Located sp expr) st = case expr of
  MemberExpression target (Located _ field) | rooted target -> emitMemberFor Passing em layout sp target field st
  IndexExpression target index | rooted target, settled [index] -> emitIndexFor Passing em layout sp target index st
  _ -> emExpr em layout located st
 where
  rooted target = maybe False (`Map.member` layout) (rootName target)

emitIndex :: Emitter -> Layout -> Span -> Located Expression -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitIndex = emitIndexFor Kept

emitIndexFor :: Use -> Emitter -> Layout -> Span -> Located Expression -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitIndexFor use em layout sp target index st = do
  base <- (>>= holdAcross [index]) <$> (if settled [index] then emitPassing else emExpr) em layout target st
  case base of
    Just (rArr, KindArray element, st1) | element /= KindPending -> do
      ix <- emExpr em layout index st1
      pure $ case ix of
        Just (rIdx, KindInt _, st2) ->
          readInner use (keptItem element) opViewItem element (\op d -> tEmit (Just (locatedSpan index)) op d rArr rIdx) st2
        _ -> Nothing
    Just (rTup, KindTuple kinds, st1) -> case locatedValue index of
      LiteralExpression (Tree.ResolvedInteger _ n) -> pure (tupleAt use sp rTup kinds (fromInteger n) st1)
      LiteralExpression lit@(Tree.IntegerValue _) -> do
        selected <- integerKindAt (locatedSpan index)
        pure $ case integerLiteralValue selected lit of
          IntValue _ n -> tupleAt use sp rTup kinds (fromInteger n) st1
          _ -> Nothing
      _ -> pure Nothing
    _ -> pure Nothing

emitMethodCall
  :: Emitter -> Layout -> Span -> Located Expression -> Text -> [Located Expression] -> TState
  -> Evaluator (Maybe Emitted)
emitMethodCall em layout sp target method args st = do
  base <- (>>= holdAcross args) <$> (if measured || method == "at" && settled args then emitPassing else emExpr) em layout target st
  case base of
    Nothing -> pure Nothing
    Just received@(r, kind, st1) -> case (kind, method, args) of
      (KindArray _, "length", []) -> pure (measure opArrayLen r st1)
      (KindArray element, "at", [index]) | element /= KindPending -> do
        emitted <- emExpr em layout index st1
        pure $ case emitted of
          Just (rIndex, KindInt PlatformSigned, st2) -> itemAt r rIndex element st2
          _ -> Nothing
      (KindArray element, "first", []) | element /= KindPending -> pure $ do
        (rIndex, st2) <- tConst (CInt 0) st1
        itemAt r rIndex element st2
      (KindArray element, "last", []) | element /= KindPending -> pure $ do
        (rLen, _, st2) <- measure opArrayLen r st1
        (rOne, st3) <- tConst (CInt 1) st2
        (rIndex, st4) <- tAlloc st3
        itemAt r rIndex element (tEmit (Just sp) opSub rIndex rLen rOne st4)
      (KindBytes, "at", [index]) -> do
        emitted <- emExpr em layout index st1
        pure $ case emitted of
          Just (rIndex, KindInt PlatformSigned, st2) ->
            alloc1 (KindOption (KindInt (UnsignedKind 8))) (\d -> tEmit Nothing opBytesAt d r rIndex) st2
          _ -> Nothing
      (KindStr, "toInt", []) -> pure (alloc1 (KindOption platformInt) (\d -> tEmit Nothing opStrToInt d r 0) st1)
      (KindStr, "length", []) -> pure (measure opStrScalars r st1)
      (KindChar, "code", []) -> pure (Just (r, platformInt, st1))
      (KindBytes, "length", []) -> pure (measure opStrLen r st1)
      (KindMap _ _, "size", []) -> pure (measure opMapSize r st1)
      (KindArray _, "isEmpty", []) -> pure (empty opArrayLen r st1)
      (KindStr, "isEmpty", []) -> pure (empty opStrLen r st1)
      (KindBytes, "isEmpty", []) -> pure (empty opStrLen r st1)
      (KindMap _ _, "isEmpty", []) -> pure (empty opMapSize r st1)
      (KindMap keyKind valueKind, "get", [key]) -> lookupKey keyKind key r st1 opMapGet (KindOption valueKind)
      (KindMap keyKind _, "containsKey", [key]) -> lookupKey keyKind key r st1 opMapContains KindBool
      _ | Just known <- numericMethodOf kind method -> emitNumericMethod em layout sp known (r, kind) args st1
      (KindRecord _ _, _, _) | tInlineDepth st1 > 0 -> emitInlinedMethod em layout sp received method args st1
      (KindSum _ _, _, _) | tInlineDepth st1 > 0 -> emitInlinedMethod em layout sp received method args st1
      _ -> pure Nothing
 where
  measured = null args && method `elem` ["length", "isEmpty", "first", "last"]
  itemAt rArr rIndex element cur = do
    (rZero, cur1) <- tConst (CInt 0) cur
    (rLen, _, cur2) <- measure opArrayLen rArr cur1
    (rFrom, cur3) <- tAlloc cur2
    (rBelow, cur4) <- tAlloc (tEmit Nothing opCmpLe rFrom rZero rIndex cur3)
    (rInside, cur5) <- tAlloc (tEmit Nothing opCmpLt rBelow rIndex rLen cur4)
    let reading = readInner Kept (keptItem element) opViewItem element (\op d -> tEmit (Just sp) op d rArr rIndex)
    someWhen sp rInside reading (tEmit Nothing opBitAnd rInside rFrom rBelow cur5)
  measure opc r = alloc1 platformInt (\d -> tEmit (Just sp) opc d r 0)
  empty opc r cur = do
    (rLen, _, cur1) <- measure opc r cur
    alloc1 KindBool (\d -> tEmit Nothing opNot d rLen 0) cur1
  lookupKey keyKind key r cur opc answer = do
    emitted <- emExpr em layout key cur
    pure $ do
      (rKey, kKey, cur1) <- emitted
      _ <- if isKeyKind kKey then joinKind keyKind kKey else Nothing
      alloc1 answer (\d -> tEmit (Just sp) opc d r rKey) cur1

{-| A tuple literal, evaluated left to right; each item is
    held across the ones after it, as a call's arguments are. -}
emitTuple :: Emitter -> Layout -> Span -> [Located Expression] -> TState -> Evaluator (Maybe Emitted)
emitTuple em layout sp items st = build <$> emitItems items st
 where
  emitItems [] cur = pure (Just ([], cur))
  emitItems (e : es) cur = do
    emitted <- (>>= holdAcross es) <$> emExpr em layout e cur
    case heldTwice <$> emitted of
      Just (r, kind, cur1) | isNested kind -> fmap (\(vs, cur2) -> ((r, kind) : vs, cur2)) <$> emitItems es cur1
      _ -> pure Nothing
  build emitted = do
    (values, st1) <- emitted
    let count = length values
    (base, st2) <- tAllocRun count st1
    let st3 = foldl (\cur (i, (r, _)) -> tEmit Nothing opMov (base + i) r 0 cur) st2 (zip [0 ..] values)
    alloc1 (KindTuple (map snd values)) (\d -> tEmit (Just sp) opMakeRecord d base (fromIntegral count)) st3

{-| An array literal of evaluated items: an empty array of its own that each
    item is added to, so what it holds may later be changed in place. -}
emitArray :: Emitter -> Layout -> Span -> [Located Expression] -> TState -> Evaluator (Maybe Emitted)
emitArray em layout sp items st = (>>= build) <$> emitItems KindPending items st
 where
  emitItems kind [] cur = pure (Just ([], kind, cur))
  emitItems kind (e : es) cur = do
    emitted <- (>>= holdAcross es) <$> emExpr em layout e cur
    case emitted >>= storedAs kind of
      Just (r, joined, cur1) -> fmap (\(rs, final, cur2) -> (r : rs, final, cur2)) <$> emitItems joined es cur1
      Nothing -> pure Nothing
  build (values, kind, st1) = do
    (rEmpty, st2) <- tConst (CArray []) st1
    alloc1 (KindArray kind) (\d cur -> foldl (\acc r -> tEmit (Just sp) opArrayPush d r 0 acc) (tEmit Nothing opMov d rEmpty 0 cur) values) st2

{-| A record literal of a declared record, its fields evaluated in the order
    written and laid out in declaration order, as the evaluator stores them. -}
emitRecord :: Emitter -> Layout -> Span -> ModuleName -> [Located FieldInit] -> TState -> Evaluator (Maybe Emitted)
emitRecord em layout sp path fields st
  | NonEmpty.head segments `elem` ["::sum::", "::constructor::"] = pure Nothing
  | otherwise = do
      table <- Evaluator (\env -> pure (Done (envRecordFields env) env))
      case maybe (Map.lookup (NonEmpty.last segments) table) Just (Map.lookup owner table) of
        Just declared
          | not (null declared), sort declared == sort names -> do
              emitted <- emitFields fields st
              pure $ do
                (values, st1) <- emitted
                let byName = Map.fromList (zip names values)
                    count = length declared
                (base, st2) <- tAllocRun count st1
                let st3 = foldl (\cur (i, nm) -> tEmit Nothing opMov (base + i) (fst (byName Map.! nm)) 0 cur) st2 (zip [0 ..] declared)
                kind <- recordKind owner [(nm, snd (byName Map.! nm)) | nm <- declared]
                alloc1 kind (\d -> tEmit (Just sp) opMakeRecord d base (fromIntegral count)) st3
        _ -> pure Nothing
 where
  ModuleName segments = path
  owner = moduleNameText path
  names = map (locatedValue . fieldInitName . locatedValue) fields
  emitFields [] cur = pure (Just ([], cur))
  emitFields (Located fieldSpan field : rest) cur = do
    let value = maybe (Located fieldSpan (NameExpression (locatedValue (fieldInitName field) :| []))) id (fieldInitValue field)
    emitted <- emExpr em layout value cur
    case heldTwice <$> emitted of
      Just (r, kind, cur1) | isNested kind -> fmap (\(vs, cur2) -> ((r, kind) : vs, cur2)) <$> emitFields rest cur1
      _ -> pure Nothing

-- | Whether `rhs` is a call of `method` on the name `nm` itself.
selfCall :: Text -> Text -> Located Expression -> Maybe [Located Expression]
selfCall nm method (Located _ expr) = case expr of
  CallExpression (Located _ (MemberExpression (Located _ (NameExpression (recv :| []))) (Located _ called))) args
    | recv == nm, called == method -> Just args
  _ -> Nothing

-- | `nm.remove(i).insert(i, v)`, the array write the library spells as a pair.
removeInsert :: Text -> Located Expression -> Maybe (Located Expression, Located Expression)
removeInsert nm (Located _ expr) = case expr of
  CallExpression (Located _ (MemberExpression inner (Located _ "insert"))) [idx2, valExpr]
    | Just [idx1] <- selfCall nm "remove" inner, locatedValue idx1 == locatedValue idx2 -> Just (idx1, valExpr)
  _ -> Nothing

isSetHelperBody :: Text -> Text -> Text -> FunctionBody -> Bool
isSetHelperBody pArr pIdx pVal body = case body of
  ExpressionBody e -> matches e
  BlockBody (Located _ (Block [] (Just e))) -> matches e
  _ -> False
 where
  matches e = case removeInsert pArr e of
    Just (Located _ (NameExpression (i :| [])), Located _ (NameExpression (v :| []))) -> i == pIdx && v == pVal
    _ -> False

-- | The value's register and the kind the slot holds once it is stored.
storedAs :: TaggedKind -> Emitted -> Maybe (Word16, TaggedKind, TState)
storedAs slotKind emitted = do
  let (r, kind, st) = heldTwice emitted
  joined <- joinKind slotKind kind
  if isNested joined then Just (r, joined, st) else Nothing

emitArrayAssign :: Emitter -> Layout -> Span -> Text -> Word16 -> TaggedKind -> Located Expression -> TState -> Evaluator (Maybe TState)
emitArrayAssign em layout sp nm pos element rhs st0
  | isPinned pos st0 || not (settled [rhs]) = pure Nothing
  | Just (idx, val) <- removeInsert nm rhs = lowerSet idx val
  | Just [] <- selfCall nm "pop" rhs = pure (Just (markWrite pos (tEmit (Just sp) opArrayPop pos 0 0 st)))
  | Just [val] <- selfCall nm "push" rhs = do
      emitted <- emExpr em layout val st
      pure $ do
        (rVal, kind, st1) <- emitted >>= storedAs element
        pure (markWrite pos (refine pos (KindArray kind) (tEmit (Just sp) opArrayPush pos rVal 0 st1)))
  | otherwise = case locatedValue rhs of
      CallExpression (Located _ (MemberExpression (Located _ (NameExpression (_ :| []))) (Located _ "set")))
        [Located _ (UnaryExpression "&" (Located _ (NameExpression (arg :| [])))), idx, val]
          | arg == nm -> lowerSet idx val
      CallExpression (Located _ (NameExpression (fnName :| []))) [Located _ (NameExpression (arg :| [])), idx, val]
        | arg == nm, not (Map.member fnName layout) -> do
            found <- lookupName fnName
            case found of
              Just (FunctionValue closure)
                | let fn = closureFunction closure
                , not (functionAsync fn)
                , null (closureWitnesses closure)
                , [p0, p1, p2] <- map (locatedValue . parameterName . locatedValue) (functionParameters fn)
                , Just (Located _ body) <- functionBody fn
                , isSetHelperBody p0 p1 p2 body ->
                    emitIndexAssign em layout sp pos element idx val (relying (Inlined (ByName fnName) (bodySpan closure) []) st)
              _ -> pure Nothing
      _ -> pure Nothing
 where
  st = owning pos st0
  lowerSet idx val = emitIndexAssign em layout sp pos element idx val st

{-| An array or record register about to be written in place. A borrowed one is first
    given storage of its own, so the write reaches no other name. It stays
    borrowed, since a branch not taken leaves it shared: in a loop its guard
    says at each write whether the copy was made. A pinned register is never
    handed here. -}
owning :: Word16 -> TState -> TState
owning pos st
  | isOwned pos st = st
  | Just (guard, _) <- Map.lookup pos (tGuards st) = tEmit Nothing opArrayOwn pos guard 0 st
  | otherwise = tEmit Nothing opArrayCopy pos 0 0 st{tCopied = Set.insert pos (tCopied st)}

-- | `nm[idx] = val`; a borrowed array is copied first.
emitIndexAssign
  :: Emitter -> Layout -> Span -> Word16 -> TaggedKind -> Located Expression -> Located Expression -> TState
  -> Evaluator (Maybe TState)
emitIndexAssign em layout sp pos element idx val st0
  | isPinned pos st0 || not (settled [idx, val]) = pure Nothing
  | otherwise = do
      let st = owning pos st0
      ix <- emExpr em layout idx st
      case ix of
        Just (rIdx, KindInt _, st1) -> do
          emitted <- emExpr em layout val st1
          pure $ do
            (rVal, kind, st2) <- emitted >>= storedAs element
            pure (markWrite pos (refine pos (KindArray kind) (tEmit (Just sp) opArraySet pos rIdx rVal st2)))
        _ -> pure Nothing

{-| Whether evaluating these assigns no name. A write in place reads its index
    and whether its storage is shared before the written value is evaluated;
    a value that assigns may change either, and is left to the evaluator. -}
settled :: [Located Expression] -> Bool
settled = all (Set.null . expressionAssigns)

emitFieldAssign
  :: Emitter -> Layout -> Span -> Word16 -> TaggedKind -> Text -> Located Expression -> TState
  -> Evaluator (Maybe TState)
emitFieldAssign em layout sp pos held field rhs st0 = case held of
  KindRecord owner fields
    | not (isPinned pos st0), settled [rhs], Just (idx, fieldKind) <- Map.lookup field fields -> do
        emitted <- emExpr em layout rhs st
        pure $ do
          (rVal, kind, st1) <- emitted >>= storedAs fieldKind
          if isNested kind && not (mentions owner kind)
            then do
              let refined = KindRecord owner (Map.insert field (idx, kind) fields)
              pure (markWrite pos (refine pos refined (tEmit (Just sp) opSetField pos (fromIntegral idx) rVal st1)))
            else Nothing
  _ -> pure Nothing
 where
  st = owning pos st0

-- | `nm = nm.insert(key, value)` and `nm = nm.remove(key)` on an owned map register.
emitMapAssign
  :: Emitter -> Layout -> Span -> Text -> Word16 -> TaggedKind -> TaggedKind -> Located Expression -> TState
  -> Evaluator (Maybe TState)
emitMapAssign em layout sp nm pos keyKind valueKind rhs st
  | not (isOwned pos st && settled [rhs]) = pure Nothing
  | Just [key, value] <- selfCall nm "insert" rhs = do
      k <- emExpr em layout key st
      case k >>= keyed of
        Nothing -> pure Nothing
        Just (rKey, keyKind', st1) -> do
          v <- emExpr em layout value st1
          pure $ do
            (rVal, kind, st2) <- heldTwice <$> v
            valueKind' <- joinKind valueKind kind
            if isNested valueKind'
              then pure (written (KindMap keyKind' valueKind') (tEmit (Just sp) opMapInsert pos rKey rVal st2))
              else Nothing
  | Just [key] <- selfCall nm "remove" rhs = do
      k <- emExpr em layout key st
      pure $ do
        (rKey, keyKind', st1) <- k >>= keyed
        pure (written (KindMap keyKind' valueKind) (tEmit (Just sp) opMapRemove pos rKey 0 st1))
  | otherwise = pure Nothing
 where
  keyed (rKey, kind, cur)
    | isKeyKind kind = (\joined -> (rKey, joined, cur)) <$> joinKind keyKind kind
    | otherwise = Nothing
  written kind cur = markWrite pos (refine pos kind cur)
