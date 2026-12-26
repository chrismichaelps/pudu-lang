{-| @Eval.Vm.Tagged.Branch — Layer 3: `if`, `if let` and `match`. A `match`
    lowers only when its
    unguarded arms cover every value by construction, so control never falls
    out of the last arm. An arm binding a scalar gets its own register; one
    binding an aggregate shares the scrutinee's register and borrows it. -}
module Pudu.Eval.Vm.Tagged.Branch
  ( emitIfLet
  , emitIfLetValue
  , emitIfStmt
  , emitIfValue
  , emitLetPattern
  , emitMatchStmt
  , emitMatchValue
  , emitTry
  ) where

import Data.Char (ord)
import qualified Data.List.NonEmpty as NonEmpty
import qualified Data.Map.Strict as Map
import Data.Maybe (isJust)
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Data.Word (Word16, Word8)
import Pudu.Eval.Env (Evaluator, integerKindAt)
import Pudu.Eval.Match (integerLiteralValue)
import Pudu.Eval.Value (Value (..))
import Pudu.Eval.Vm.Tagged.Isa 
  ( opCmpEq, opCmpLe, opCmpLt, opGetPayload, opGetTag, opGetVariantField, opJmp, opJnz, opJz, opMov
  , opStrEq, opUcmpLe, opUcmpLt )
import Pudu.Eval.Vm.Tagged.Reason (patternBinders)
import Pudu.Eval.Vm.Tagged.Variant (tagCount, tagTest, variantIn)
import Pudu.Eval.Vm.Tagged.Kind 
  ( IntSpec (..), TaggedKind (..), intSpec, isCopiedKind, isInline, isNested, joinKind, sharesStorage, variantTagged
  , without )
import Pudu.Eval.Vm.Tagged.State
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Frontend.Syntax.Tree (Block, Expression (..), FieldPattern (..), MatchArm (..), Pattern (..))
import qualified Pudu.Frontend.Syntax.Tree as Tree
import Pudu.IntegerLiteral (integerKindFits)
import Pudu.Source (Span)

-- | What an arm's pattern covers, for deciding a `match` is exhaustive.
data Cover = CoverAll | CoverTag !Int | CoverTrue | CoverFalse
  deriving stock (Eq, Ord)

-- | A conditional jump to the next arm: its pc, opcode and tested register.
type Exit = (Int, Word8, Word16)

-- | Lowers an arm's body in the arm's layout; a value arm answers its register and kind.
type Body = Layout -> TState -> Evaluator (Maybe (Maybe (Word16, TaggedKind), TState))

emitIfValue :: Emitter -> Layout -> Located Expression -> Located Block -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitIfValue em layout cond thenBlk elseExpr st = do
  test <- emExpr em layout cond st
  case test >>= boolTest of
    Nothing -> pure Nothing
    Just (rCond, st1) -> case tAlloc st1 of
      Nothing -> pure Nothing
      Just (rDst, st2) -> do
        let jzPc = tPc st2
        let entered = tEmit Nothing opJz 0 rCond 0 st2
        taken <- orLeftOut layout entered <$> emBlockVal em layout thenBlk entered
        case taken of
          Just (rThen, kThen, st3) -> do
            let st4 = answers kThen rThen rDst st3
                jmpPc = tPc st4
                st5 = tEmit Nothing opJmp 0 0 0 st4
                st6 = tPatchJump jzPc opJz rCond (tPc st5) st5
            other <- case elseExpr of
              Located _ (BlockExpression blk) -> emBlockVal em layout blk st6
              _ -> emExpr em layout elseExpr st6
            pure $ do
              (rElse, kElse, st7) <- orLeftOut layout st6 other
              kind <- joinKind kThen kElse
              if isNested kind then Just () else Nothing
              let st8 = answers kElse rElse rDst st7
              pure (rDst, kind, tPatchJump jmpPc opJmp 0 (tPc st8) st8)
          _ -> pure Nothing

{-| A branch's value, or the branch left out: its answer is then pending and
    the other branches say the kind. -}
orLeftOut :: Layout -> TState -> Maybe Emitted -> Maybe Emitted
orLeftOut layout entered value = case value of
  Just emitted@(_, kind, _) | isNested kind -> Just emitted
  _ -> (0, KindPending,) <$> skipPart layout entered

-- | A branch's value put where the whole expression's is read; an aggregate is then held twice.
answers :: TaggedKind -> Word16 -> Word16 -> TState -> TState
answers kind from to st = if sharesStorage kind then borrow [from, to] moved else moved
 where
  moved = tEmit Nothing opMov to from 0 st

emitIfStmt :: Emitter -> Layout -> Located Expression -> Located Block -> Maybe (Located Expression) -> TState -> Evaluator (Maybe TState)
emitIfStmt em layout cond thenBlk mElse st = do
  test <- emExpr em layout cond st
  case test >>= boolTest of
    Nothing -> pure Nothing
    Just (rCond, st1) -> do
      let jzPc = tPc st1
      taken <- emBlock em layout thenBlk (tEmit Nothing opJz 0 rCond 0 st1)
      case (taken, mElse) of
        (Nothing, _) -> pure Nothing
        (Just (_, st2), Nothing) -> pure (Just (tPatchJump jzPc opJz rCond (tPc st2) st2))
        (Just (_, st2), Just elseExpr) -> do
          let jmpPc = tPc st2
              st3 = tEmit Nothing opJmp 0 0 0 st2
              st4 = tPatchJump jzPc opJz rCond (tPc st3) st3
          other <- emStmt em layout elseExpr st4
          pure ((\st5 -> tPatchJump jmpPc opJmp 0 (tPc st5) st5) <$> other)

boolTest :: Emitted -> Maybe (Word16, TState)
boolTest (r, KindBool, st) = Just (r, st)
boolTest _ = Nothing

emitIfLet
  :: Emitter -> Layout -> Span -> Located Pattern -> Located Expression -> Located Block -> Maybe (Located Expression) -> TState
  -> Evaluator (Maybe TState)
emitIfLet em layout sp pattern scrutinee body mElse st = do
  scrut <- emExpr em layout scrutinee st
  case scrut of
    Nothing -> pure Nothing
    Just (rS, kS, st1) ->
      fmap snd <$> emitArms em layout sp (rS, kS) False Nothing
        ((pattern, Nothing, statementBody em (blockExpr body))
          : [(Located sp WildcardPattern, Nothing, statementBody em other) | Just other <- [mElse]]) st1

emitIfLetValue
  :: Emitter -> Layout -> Span -> Located Pattern -> Located Expression -> Located Block -> Located Expression -> TState
  -> Evaluator (Maybe Emitted)
emitIfLetValue em layout sp pattern scrutinee body other =
  emitMatchValue' em layout sp scrutinee [(pattern, Nothing, blockExpr body), (Located sp WildcardPattern, Nothing, other)]

blockExpr :: Located Block -> Located Expression
blockExpr blk = Located (locatedSpan blk) (BlockExpression blk)

emitMatchStmt :: Emitter -> Layout -> Span -> Located Expression -> [Located MatchArm] -> TState -> Evaluator (Maybe TState)
emitMatchStmt em layout sp scrutinee arms st = do
  scrut <- emExpr em layout scrutinee st
  case scrut of
    Nothing -> pure Nothing
    Just (rS, kS, st1) ->
      fmap snd <$> emitArms em layout sp (rS, kS) True Nothing
        [(armPattern a, armGuard a, statementBody em (armBody a)) | Located _ a <- arms] st1

emitMatchValue :: Emitter -> Layout -> Span -> Located Expression -> [Located MatchArm] -> TState -> Evaluator (Maybe Emitted)
emitMatchValue em layout sp scrutinee arms =
  emitMatchValue' em layout sp scrutinee [(armPattern a, armGuard a, armBody a) | Located _ a <- arms]

emitMatchValue'
  :: Emitter -> Layout -> Span -> Located Expression -> [(Located Pattern, Maybe (Located Expression), Located Expression)] -> TState
  -> Evaluator (Maybe Emitted)
emitMatchValue' em layout sp scrutinee arms st = do
  scrut <- emExpr em layout scrutinee st
  case scrut of
    Nothing -> pure Nothing
    Just (rS, kS, st1) -> case tAlloc st1 of
      Nothing -> pure Nothing
      Just (rDst, st2) -> do
        ran <- emitArms em layout sp (rS, kS) True (Just rDst)
          [(pattern, guard, valueBody body) | (pattern, guard, body) <- arms] st2
        pure $ do
          (kind, st3) <- ran
          k <- kind
          if isNested k then Just () else Nothing
          pure (rDst, k, st3)
 where
  valueBody expr lay cur = do
    emitted <- emExpr em lay expr cur
    pure $ do
      (r, k, cur1) <- orLeftOut lay cur emitted
      Just (Just (r, k), cur1)

statementBody :: Emitter -> Located Expression -> Body
statementBody em expr lay cur = fmap (Nothing,) <$> emStmt em lay expr cur

{-| Lowers arms in order. Each arm's failed tests jump to the next arm; each
    finished body jumps past the last. With `rDst`, every body's answer is
    moved there and the answers' kinds are joined. -}
emitArms
  :: Emitter -> Layout -> Span -> (Word16, TaggedKind) -> Bool -> Maybe Word16
  -> [(Located Pattern, Maybe (Located Expression), Body)] -> TState
  -> Evaluator (Maybe (Maybe TaggedKind, TState))
emitArms em layout sp (rS, kS) exhaustive rDst arms st0 = case tagged of
  Nothing -> pure Nothing
  Just (rTag, st1) -> go rTag st1 Set.empty Nothing [] arms
 where
  -- The tag is read once, before the first arm that tests it.
  tagged
    | tagCount kS > 0 && any (\(pattern, _, _) -> testsTag pattern) arms = do
        (rTag, st1) <- tAlloc st0
        pure (Just rTag, tEmit Nothing opGetTag rTag rS 0 st1)
    | otherwise = Just (Nothing, st0)
  go _ st covers kind ends [] =
    pure $
      if exhaustive && not (covered kS covers)
        then Nothing
        else Just (kind, tPatchAll ends (tPc st) st)
  go rTag st covers kind ends ((pattern, guard, body) : rest) = do
    tested <- armTest sp (Scrutinee rS kS rTag) pattern st
    case tested of
      Nothing -> pure Nothing
      Just (Never cover) -> go rTag st (if guard == Nothing then Set.union cover covers else covers) kind ends rest
      Just (Tested exits binds cover st1) -> do
        let armLayout = foldr (uncurry Map.insert) layout binds
        guarded <- case guard of
          Nothing -> pure (Just (exits, st1))
          Just g -> do
            test <- emExpr em armLayout g st1
            pure $ do
              (rG, cur) <- test >>= boolTest
              pure ((tPc cur, opJz, rG) : exits, tEmit Nothing opJz 0 rG 0 cur)
        case guarded of
          Nothing -> pure Nothing
          Just (exits', st2) -> do
            ran <- body armLayout st2
            case ran of
              Nothing -> pure Nothing
              Just (answer, st3) -> case answerInto answer kind st3 of
                Nothing -> pure Nothing
                Just (kind', st4) -> do
                  let endPc = tPc st4
                      st5 = tEmit Nothing opJmp 0 0 0 st4
                      st6 = foldl (\cur (pc, op, r) -> tPatchJump pc op r (tPc st5) cur) st5 exits'
                      covers' = if guard == Nothing then Set.union cover covers else covers
                  go rTag st6 covers' kind' (endPc : ends) rest
  answerInto answer kind st = case (rDst, answer) of
    (Nothing, _) -> Just (kind, st)
    (Just dst, Just (r, k)) -> do
      joined <- maybe (Just k) (joinKind k) kind
      pure (Just joined, answers k r dst st)
    (Just _, Nothing) -> Nothing

covered :: TaggedKind -> Set Cover -> Bool
covered kind covers =
  Set.member CoverAll covers
    || case kind of
      _ | tagCount kind > 0 -> all ((`Set.member` covers) . CoverTag) [0 .. tagCount kind - 1]
      KindBool -> Set.member CoverTrue covers && Set.member CoverFalse covers
      _ -> False

-- | What the arms are tested against: its register, its kind, and its tag once read.
data Scrutinee = Scrutinee !Word16 !TaggedKind !(Maybe Word16)

testsTag :: Located Pattern -> Bool
testsTag (Located _ pattern) = case pattern of
  ConstructorPattern _ _ -> True
  BindingPattern (Located _ "None") -> True
  AlternativePattern options -> any testsTag options
  _ -> False

{-| What testing a pattern came to: the jumps taken when it does not match, the
    names it binds and what it covers; or that no value here is of the variant
    it asks for, so its arm is never run and is not lowered. -}
data ArmTest
  = Tested ![Exit] ![(Text, (Int, TaggedKind))] !(Set Cover) !TState
  | Never !(Set Cover)

-- | A part of a scrutinee: the pattern it is put against, its kind, and how it is read.
data Part = Part !(Located Pattern) !TaggedKind !(Word16 -> TState -> TState)

-- | The tests for one pattern against the scrutinee.
armTest :: Span -> Scrutinee -> Located Pattern -> TState -> Evaluator (Maybe ArmTest)
armTest sp scrutinee@(Scrutinee rS kS mTag) (Located patternSpan pattern) st = case (pattern, kS) of
  (WildcardPattern, _) -> pure (Just (Tested [] [] (Set.singleton CoverAll) st))
  (BindingPattern (Located _ "None"), KindOption _) -> variant "None" []
  (BindingPattern (Located _ name), _)
    | isCopiedKind kS -> pure $ do
        (rCopy, st1) <- tAlloc st
        pure (Tested [] [(name, (fromIntegral rCopy, kS))] (Set.singleton CoverAll) (tEmit Nothing opMov rCopy rS 0 st1))
    | otherwise -> pure (Just (Tested [] [(name, (fromIntegral rS, kS))] (Set.singleton CoverAll) (pin [rS] st)))
  (ConstructorPattern (ModuleName segments) items, _)
    | Just (owner, _) <- variantIn kS, Just label <- constructor owner segments -> variant label items
  (TuplePattern items, KindTuple kinds)
    | length items == length kinds -> parts CoverAll [] [Part item kind (field kind at) | (at, item, kind) <- zip3 [0 ..] items kinds] st
  (RecordPattern _ fields _, KindRecord _ kinds)
    | Just fieldParts <- traverse (fieldPart kinds) fields -> parts CoverAll [] fieldParts st
  (AlternativePattern options, _)
    | all (Set.null . patternBinders) options -> alternatives [] Set.empty options st
  (LiteralPattern (Tree.BoolValue flag), KindBool) ->
    let op = if flag then opJz else opJnz
     in pure (Just (Tested [(tPc st, op, rS)] [] (Set.singleton (if flag then CoverTrue else CoverFalse)) (tEmit Nothing op 0 rS 0 st)))
  (LiteralPattern (Tree.StringValue text), KindStr) -> pure (same opStrEq (tConst (CStr text) st))
  (LiteralPattern lit, _) -> do
    number <- numbered lit
    pure (number >>= \n -> same opCmpEq (tConst (CInt (fromInteger n)) st))
  (RangePattern low inclusive high, _) -> do
    ends <- (,) <$> numbered low <*> numbered high
    pure $ case ends of
      (Just from, Just to) -> do
        (rLow, st1) <- tConst (CInt (fromInteger from)) st
        (rHigh, st2) <- tConst (CInt (fromInteger to)) st1
        (exit1, st3) <- unless' (\d -> tEmit Nothing lessEqual d rLow rS) st2
        (exit2, st4) <- unless' (\d -> tEmit Nothing (if inclusive then lessEqual else less) d rS rHigh) st3
        pure (Tested [exit1, exit2] [] Set.empty st4)
      _ -> Nothing
  _ -> pure Nothing
 where
  field kind at d = tEmit (Just sp) (keptField kind) d rS (fromIntegral (at :: Int))
  fieldPart kinds (Located fieldSpan (FieldPattern name value)) = do
    (at, kind) <- Map.lookup (locatedValue name) kinds
    pure (Part (maybe (Located fieldSpan (BindingPattern name)) id value) kind (field kind at))

  -- The word a literal of the scrutinee's kind is compared as.
  numbered lit = case (lit, kS) of
    (Tree.CharValue c, KindChar) -> pure (Just (toInteger (ord c)))
    (Tree.ResolvedInteger _ n, KindInt kind) -> pure (fitting kind n)
    (Tree.IntegerValue _, KindInt kind) -> do
      selected <- integerKindAt patternSpan
      pure $ case integerLiteralValue selected lit of
        IntValue _ n -> fitting kind n
        _ -> Nothing
    _ -> pure Nothing
  fitting kind n = if isJust (intSpec kind) && integerKindFits kind n then Just n else Nothing
  (less, lessEqual) = case kS of
    KindInt kind | Just spec <- intSpec kind, specWidth spec == 64, not (specSigned spec) -> (opUcmpLt, opUcmpLe)
    _ -> (opCmpLt, opCmpLe)

  unless' test cur = do
    (rHolds, cur1) <- tAlloc cur
    let cur2 = test rHolds cur1
    pure ((tPc cur2, opJz, rHolds), tEmit Nothing opJz 0 rHolds 0 cur2)
  same op constant = do
    (rConst, st1) <- constant
    (exit, st2) <- unless' (\d -> tEmit (Just sp) op d rS rConst) st1
    pure (Tested [exit] [] Set.empty st2)

  -- The constructor a pattern names, read as the evaluator's matcher reads it.
  constructor owner segments = case NonEmpty.toList segments of
    [symbol]
      | Just label <- Text.stripPrefix (owner <> ".") symbol -> Just label
      | Text.isInfixOf "." symbol -> Nothing
    _ -> Just (NonEmpty.last segments)

  -- One variant, then what it holds against the patterns inside.
  variant label items = case variantIn kS >>= \(_, named) -> named label of
    Just (tag, kinds)
      | length kinds /= length items -> pure Nothing
      | KindPending `elem` kinds, not (all wild items) -> pure (Just (Never (Set.singleton (CoverTag tag))))
      | Just (rTag, st1) <- tagRead, Just (exit, st2) <- tagTest (tagCount kS) tag rTag st1 ->
          parts (CoverTag tag) [exit] [Part item kind (held kinds at) | (at, item, kind) <- zip3 [0 :: Int ..] items kinds] st2
    _ -> pure Nothing
  held kinds at d
    | isInline kinds = tNaming (kinds !! at) . tEmit Nothing opGetPayload d rS 0
    | otherwise = tNaming (kinds !! at) . tEmit (Just sp) opGetVariantField d rS (fromIntegral at)
  tagRead = case mTag of
    Just rTag -> Just (rTag, st)
    Nothing -> do
      (rTag, st1) <- tAlloc st
      pure (rTag, tEmit Nothing opGetTag rTag rS 0 st1)
  wild (Located _ inner) = inner == WildcardPattern

  {-| Each part read and tested in turn. The whole covers `cover` only when
      every pattern inside takes whatever its part is. -}
  parts cover exits held' cur = go (Set.singleton cover) exits [] held' cur
   where
    go covers out binds [] now = pure (Just (Tested out binds covers now))
    go covers out binds (Part inner kind part : rest) now
      | wild inner = go covers out binds rest now
      | otherwise = case tAlloc now of
          Nothing -> pure Nothing
          Just (rPart, now1) -> do
            let (_, _, now2) = heldTwice (rPart, kind, part rPart now1)
            case inner of
              Located _ (BindingPattern (Located _ name)) | not (name == "None" && isOption kind) ->
                go covers out ((name, (fromIntegral rPart, kind)) : binds) rest now2
              _ -> do
                tested <- armTest sp (Scrutinee rPart kind Nothing) inner now2
                case tested of
                  Nothing -> pure Nothing
                  Just (Never _) -> pure (Just (Never Set.empty))
                  Just (Tested more names inside now3) ->
                    go (if Set.member CoverAll inside then covers else Set.empty) (more <> out) (names <> binds) rest now3
  isOption kind = case kind of
    KindOption _ -> True
    _ -> False

  {-| Patterns that bind nothing, tried in order: one that matches jumps past
      the rest, and the last one's failed tests leave the arm. -}
  alternatives _ _ [] _ = pure Nothing
  alternatives matched covers (option : rest) cur = do
    tested <- armTest sp scrutinee option cur
    case tested of
      Nothing -> pure Nothing
      -- A pattern never matched still ends the list, so its place is a jump out.
      Just (Never cover)
        | null rest -> pure (tConst (CBool False) cur >>= \(rNo, st1) ->
            let st2 = tEmit Nothing opJz 0 rNo 0 st1
             in Just (Tested [(tPc st1, opJz, rNo)] [] (Set.union cover covers) (tPatchAll matched (tPc st2) st2)))
        | otherwise -> alternatives matched (Set.union cover covers) rest cur
      Just (Tested exits _ cover st1)
        | null rest -> pure (Just (Tested exits [] (Set.union cover covers) (tPatchAll matched (tPc st1) st1)))
        | otherwise ->
            let st2 = tEmit Nothing opJmp 0 0 0 st1
                st3 = foldl (\acc (pc, op, r) -> tPatchJump pc op r (tPc st2) acc) st2 exits
             in alternatives (tPc st1 : matched) (Set.union cover covers) rest st3

{-| `let PATTERN = value` for a pattern every value of its kind matches: the
    names it binds, added to the layout. -}
emitLetPattern :: Emitter -> Layout -> Located Pattern -> Located Expression -> TState -> Evaluator (Maybe (Layout, TState))
emitLetPattern em layout pattern value st = do
  emitted <- emExpr em layout value st
  case emitted of
    Nothing -> pure Nothing
    Just (reg, kind, st1) -> do
      tested <- armTest (locatedSpan pattern) (Scrutinee reg kind Nothing) pattern st1
      pure $ case tested of
        Just (Tested [] binds _ st2) -> Just (foldr (uncurry Map.insert) layout binds, st2)
        _ -> Nothing

{-| `value?`: what `Some` or `Ok` holds, while anything else is answered from
    the body being lowered as it is. -}
emitTry :: Emitter -> Layout -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitTry em layout value st = case tReturnDst st of
  Nothing -> pure Nothing
  Just (rRet, returned) -> do
    emitted <- emExpr em layout value st
    pure $ do
      (reg, kind, st1) <- emitted
      (tag, kept, leaving) <- case kind of
        KindOption held -> Just (1, held, KindOption KindPending)
        KindSum "Result" shape | Just (tag, [held]) <- variantTagged shape "Ok" -> Just (tag, held, KindSum "Result" (without tag shape))
        _ -> Nothing
      if kept == KindPending then Nothing else Just ()
      joined <- maybe (Just leaving) (joinKind leaving) returned
      (rTag, st2) <- tAlloc st1
      ((atTest, op, rTest), st3) <- tagTest 2 tag rTag (tEmit Nothing opGetTag rTag reg 0 st2)
      (rHeld, st4) <- tAlloc st3
      let read' = if isInline [kept] then tEmit Nothing opGetPayload rHeld reg 0 else tEmit Nothing opGetVariantField rHeld reg 0
          (_, _, st5) = heldTwice (rHeld, kept, tNaming kept (read' st4))
          over = tPc st5
          st6 = tEmit Nothing opMov rRet reg 0 (tPatchJump atTest op rTest (over + 1) (tEmit Nothing opJmp 0 0 0 st5))
          out = tPc st6
          st7 = tEmit Nothing opJmp 0 0 0 st6
          st8 = tPatchJump over opJmp 0 (tPc st7) st7
      pure (rHeld, kept, st8{tReturnDst = Just (rRet, Just joined), tReturnJumps = out : tReturnJumps st8})
