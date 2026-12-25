{-| @Eval.Vm.Tagged.Branch — Layer 3: `if`, `if let` and `match`. A `match`
    lowers only over an Option, a carried sum, a Bool or an integer, and only when its
    unguarded arms cover every value by construction, so control never falls
    out of the last arm. An arm binding a scalar gets its own register; one
    binding an aggregate shares the scrutinee's register and borrows it. -}
module Pudu.Eval.Vm.Tagged.Branch
  ( emitIfLet
  , emitIfLetValue
  , emitIfStmt
  , emitIfValue
  , emitMatchStmt
  , emitMatchValue
  ) where

import qualified Data.List.NonEmpty as NonEmpty
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Data.Word (Word16, Word8)
import Pudu.Eval.Env (Evaluator, integerKindAt)
import Pudu.Eval.Match (integerLiteralValue)
import Pudu.Eval.Value (Value (..))
import Pudu.Eval.Vm.Tagged.Arith (emitIntConst)
import Pudu.Eval.Vm.Tagged.Isa (opCmpEq, opGetPayload, opGetTag, opJmp, opJnz, opJz, opMov)
import Pudu.Eval.Vm.Tagged.Reason (patternBinders)
import Pudu.Eval.Vm.Tagged.Variant (tagCount, tagTest, variantIn)
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), isCopiedKind, isNested, joinKind, sharesStorage)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Frontend.Syntax.Tree (Block, Expression (..), MatchArm (..), Pattern (..))
import qualified Pudu.Frontend.Syntax.Tree as Tree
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
        taken <- emBlockVal em layout thenBlk (tEmit Nothing opJz 0 rCond 0 st2)
        case taken of
          Just (rThen, kThen, st3) | isNested kThen -> do
            let st4 = answers kThen rThen rDst st3
                jmpPc = tPc st4
                st5 = tEmit Nothing opJmp 0 0 0 st4
                st6 = tPatchJump jzPc opJz rCond (tPc st5) st5
            other <- case elseExpr of
              Located _ (BlockExpression blk) -> emBlockVal em layout blk st6
              _ -> emExpr em layout elseExpr st6
            pure $ do
              (rElse, kElse, st7) <- other
              kind <- joinKind kThen kElse
              if isNested kElse then Just () else Nothing
              let st8 = answers kElse rElse rDst st7
              pure (rDst, kind, tPatchJump jmpPc opJmp 0 (tPc st8) st8)
          _ -> pure Nothing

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
          pure (rDst, k, st3)
 where
  valueBody expr lay cur = do
    emitted <- emExpr em lay expr cur
    pure $ do
      (r, k, cur1) <- emitted
      if isNested k then Just (Just (r, k), cur1) else Nothing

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
      Just (exits, binds, cover, st1) -> do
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

{-| The tests for one pattern against the scrutinee: the jumps taken when it
    does not match, the names it binds, and what it covers. -}
armTest
  :: Span -> Scrutinee -> Located Pattern -> TState
  -> Evaluator (Maybe ([Exit], [(Text, (Int, TaggedKind))], Set Cover, TState))
armTest sp scrutinee@(Scrutinee rS kS mTag) (Located patternSpan pattern) st = case (pattern, kS) of
  (WildcardPattern, _) -> pure (Just ([], [], Set.singleton CoverAll, st))
  (BindingPattern (Located _ "None"), KindOption _) -> variant "None" []
  (BindingPattern (Located _ name), _)
    | isCopiedKind kS -> pure $ do
        (rCopy, st1) <- tAlloc st
        pure ([], [(name, (fromIntegral rCopy, kS))], Set.singleton CoverAll, tEmit Nothing opMov rCopy rS 0 st1)
    | otherwise -> pure (Just ([], [(name, (fromIntegral rS, kS))], Set.singleton CoverAll, pin [rS] st))
  (ConstructorPattern (ModuleName segments) items, _)
    | Just (owner, _) <- variantIn kS, Just label <- constructor owner segments -> variant label items
  (AlternativePattern options, _)
    | all (Set.null . patternBinders) options -> alternatives [] Set.empty options st
  (LiteralPattern (Tree.BoolValue flag), KindBool) ->
    let op = if flag then opJz else opJnz
     in pure (Just ([(tPc st, op, rS)], [], Set.singleton (if flag then CoverTrue else CoverFalse), tEmit Nothing op 0 rS 0 st))
  (LiteralPattern lit, KindInt kind) -> do
    value <- case lit of
      Tree.ResolvedInteger _ n -> pure (Just n)
      Tree.IntegerValue _ -> do
        selected <- integerKindAt patternSpan
        pure $ case integerLiteralValue selected lit of
          IntValue _ n -> Just n
          _ -> Nothing
      _ -> pure Nothing
    pure $ do
      n <- value
      (rConst, _, st1) <- emitIntConst kind n st
      (rEq, st2) <- tAlloc st1
      let st3 = tEmit (Just sp) opCmpEq rEq rS rConst st2
      pure ([(tPc st3, opJz, rEq)], [], Set.empty, tEmit Nothing opJz 0 rEq 0 st3)
  _ -> pure Nothing
 where
  -- The constructor a pattern names, read as the evaluator's matcher reads it.
  constructor owner segments = case NonEmpty.toList segments of
    [symbol]
      | Just label <- Text.stripPrefix (owner <> ".") symbol -> Just label
      | Text.isInfixOf "." symbol -> Nothing
    _ -> Just (NonEmpty.last segments)

  {-| One variant, then its payload against the pattern inside. The variant is
      covered only when that pattern takes every payload. -}
  variant label items = case (,) <$> mTag <*> (variantIn kS >>= \(_, named) -> named label) of
    Just (rTag, (tag, held)) | Just (exit, st1) <- tagTest (tagCount kS) tag rTag st -> case (held, items) of
      (Nothing, []) -> pure (Just ([exit], [], Set.singleton (CoverTag tag), st1))
      (Just _, [Located _ WildcardPattern]) -> pure (Just ([exit], [], Set.singleton (CoverTag tag), st1))
      (Just kind, [inner]) -> case tAlloc st1 of
        Nothing -> pure Nothing
        Just (rPayload, st2) -> do
          let st3 = tEmit Nothing opGetPayload rPayload rS 0 st2
          case inner of
            Located _ (BindingPattern (Located _ name)) ->
              pure (Just ([exit], [(name, (fromIntegral rPayload, kind))], Set.singleton (CoverTag tag), st3))
            _ -> do
              tested <- armTest sp (Scrutinee rPayload kind Nothing) inner st3
              pure ((\(exits, binds, _, st4) -> (exit : exits, binds, Set.empty, st4)) <$> tested)
      _ -> pure Nothing
    _ -> pure Nothing

  {-| Patterns that bind nothing, tried in order: one that matches jumps past
      the rest, and the last one's failed tests leave the arm. -}
  alternatives _ _ [] _ = pure Nothing
  alternatives matched covers (option : rest) cur = do
    tested <- armTest sp scrutinee option cur
    case tested of
      Nothing -> pure Nothing
      Just (exits, _, cover, st1)
        | null rest -> pure (Just (exits, [], Set.union cover covers, tPatchAll matched (tPc st1) st1))
        | otherwise ->
            let st2 = tEmit Nothing opJmp 0 0 0 st1
                st3 = foldl (\acc (pc, op, r) -> tPatchJump pc op r (tPc st2) acc) st2 exits
             in alternatives (tPc st1 : matched) (Set.union cover covers) rest st3
