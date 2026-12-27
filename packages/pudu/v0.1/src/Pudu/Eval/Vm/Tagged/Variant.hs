{-| @Eval.Vm.Tagged.Variant — Layer 3: building and testing the variants of an
    Option, a Result or a declared sum. A variant is one slot: its tag, and
    beside it nothing, one scalar, or where its parts stand. -}
module Pudu.Eval.Vm.Tagged.Variant
  ( emitNone
  , emitSome
  , emitVariant
  , someOf
  , someWhen
  , tagCount
  , tagTest
  , variantIn
  ) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Data.Word (Word16, Word8)
import Pudu.Eval.Env (Evaluator, carriedSums)
import Pudu.Eval.Vm.Tagged.Isa (opCmpEq, opJnz, opJz, opMakeRecord, opMakeVariant, opMov)
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), isInline, isNested, shapeOf, sumKind, variantTagged, variantTags)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Expression)
import Pudu.Source (Span)

{-| A variant of `kind` holding `parts`, whose registers are read now. Parts that
    do not fit the slot are laid out as a record's fields are, and the slot
    points at them. -}
make :: Span -> TaggedKind -> Int -> [(Word16, TaggedKind)] -> TState -> Maybe Emitted
make sp kind tag parts st = do
  (rHeld, st1) <- case parts of
    [] -> tConst (CInt 0) st
    [(reg, _)] | isInline (map snd parts) -> Just (reg, st)
    _ -> do
      let count = length parts
      (base, moved) <- tAllocRun count st
      (rParts, cur) <- tAlloc (foldl (\acc (at, (reg, _)) -> tEmit Nothing opMov (base + at) reg 0 acc) moved (zip [0 ..] parts))
      pure (rParts, tEmit (Just sp) opMakeRecord rParts base (fromIntegral count) cur)
  (rDst, st2) <- tAlloc st1
  pure (rDst, kind, tEmit Nothing opMakeVariant rDst (fromIntegral tag) rHeld st2)

emitSome :: Emitter -> Layout -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitSome em layout payload st = do
  emitted <- emExpr em layout payload st
  pure $ do
    (rPayload, kind, st1) <- heldTwice <$> emitted
    if isNested kind then someOf (locatedSpan payload) (rPayload, kind) st1 else Nothing

-- | `Some` of a value already in a register.
someOf :: Span -> (Word16, TaggedKind) -> TState -> Maybe Emitted
someOf sp part@(_, kind) = make sp (KindOption kind) someTag [part]

{-| `Some` of what `part` reads when the register `holds` is true, and `None`,
    with nothing read, when it is false. -}
someWhen :: Span -> Word16 -> (TState -> Maybe Emitted) -> TState -> Maybe Emitted
someWhen sp holds part st = do
  (rNone, _, st1) <- emitNone sp st
  (rDst, st2) <- tAlloc st1
  let st3 = tEmit Nothing opMov rDst rNone 0 st2
      leaving = tPc st3
  (rPart, kind, st4) <- part (tEmit Nothing opJz 0 holds 0 st3)
  (rSome, held, st5) <- someOf sp (rPart, kind) st4
  let st6 = tEmit Nothing opMov rDst rSome 0 st5
  pure (rDst, held, tPatchJump leaving opJz holds (tPc st6) st6)

emitNone :: Span -> TState -> Maybe Emitted
emitNone sp = make sp (KindOption KindPending) noneTag []

{-| A variant of a sum given its parts, evaluated left to right. One the VM
    does not carry, or a part of another kind than declared, keeps the region
    out. -}
emitVariant :: Emitter -> Layout -> Span -> Text -> Text -> [Located Expression] -> TState -> Evaluator (Maybe Emitted)
emitVariant em layout sp owner label payload st = do
  sums <- carriedSums
  case shapeOf sums owner >>= \shape -> (shape,) <$> variantTagged shape label of
    Just (shape, (tag, declared)) | length declared == length payload -> do
      emitted <- parts payload st
      pure $ do
        (held, st1) <- emitted
        kind <- sumKind owner shape tag (map snd held)
        make sp kind tag held st1
    _ -> pure Nothing
 where
  parts [] cur = pure (Just ([], cur))
  parts (e : es) cur = do
    emitted <- (>>= holdAcross es) <$> emExpr em layout e cur
    case heldTwice <$> emitted of
      Just (r, kind, cur1) | isNested kind -> fmap (\(rest, cur2) -> ((r, kind) : rest, cur2)) <$> parts es cur1
      _ -> pure Nothing

-- | The tags an Option's variants have.
noneTag, someTag :: Int
noneTag = 0
someTag = 1

{-| The tag and parts of the variant a kind has under this name; the owner is
    the name a dotted constructor symbol spells first. -}
variantIn :: TaggedKind -> Maybe (Text, Text -> Maybe (Int, [TaggedKind]))
variantIn kind = case kind of
  KindOption payload -> Just ("Option", (`Map.lookup` Map.fromList [("None", (noneTag, [])), ("Some", (someTag, [payload]))]))
  KindSum owner shape -> Just (owner, variantTagged shape)
  _ -> Nothing

-- | How many tags a kind has, none when it has no variants.
tagCount :: TaggedKind -> Int
tagCount kind = case kind of
  KindOption _ -> 2
  KindSum _ shape -> length (variantTags shape)
  _ -> 0

{-| Tests a tag already read into `rTag`: the jump taken when it is another.
    Tag 0, and tag 1 of two, need no comparison. -}
tagTest :: Int -> Int -> Word16 -> TState -> Maybe ((Int, Word8, Word16), TState)
tagTest count tag rTag st
  | tag == 0 = Just (leaving opJnz rTag st)
  | tag == 1 && count == 2 = Just (leaving opJz rTag st)
  | otherwise = do
      (rWanted, st1) <- tConst (CInt (fromIntegral tag)) st
      (rSame, st2) <- tAlloc st1
      pure (leaving opJz rSame (tEmit Nothing opCmpEq rSame rTag rWanted st2))
 where
  leaving op reg cur = ((tPc cur, op, reg), tEmit Nothing op 0 reg 0 cur)
