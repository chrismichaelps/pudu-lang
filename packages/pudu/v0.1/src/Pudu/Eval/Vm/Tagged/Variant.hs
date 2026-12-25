{-| @Eval.Vm.Tagged.Variant — Layer 3: building and testing the variants of an
    Option or a carried sum. A variant is one slot: its tag and at most one
    scalar payload. -}
module Pudu.Eval.Vm.Tagged.Variant
  ( emitNone
  , emitSome
  , emitVariant
  , tagCount
  , tagTest
  , variantIn
  ) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Data.Word (Word16, Word8)
import Pudu.Eval.Env (Evaluator, carriedSums)
import Pudu.Eval.Vm.Tagged.Isa (opCmpEq, opGetTag, opJnz, opJz, opMakeVariant)
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), isFlatKind, variantTagged, variantTags)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Frontend.Syntax.Located (Located)
import Pudu.Frontend.Syntax.Tree (Expression)

make :: TaggedKind -> Int -> Word16 -> TState -> Maybe Emitted
make kind tag payload st = do
  (rDst, st1) <- tAlloc st
  pure (rDst, kind, tEmit Nothing opMakeVariant rDst (fromIntegral tag) payload st1)

bare :: TaggedKind -> Int -> TState -> Maybe Emitted
bare kind tag st = do
  (rZero, st1) <- tConst (CInt 0) st
  make kind tag rZero st1

emitSome :: Emitter -> Layout -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitSome em layout payload st = do
  emitted <- emExpr em layout payload st
  pure $ do
    (rPayload, kind, st1) <- emitted
    if isFlatKind kind then make (KindOption kind) someTag rPayload st1 else Nothing

emitNone :: TState -> Maybe Emitted
emitNone = bare (KindOption KindPending) noneTag

{-| A variant of a declared sum, given its payload or none. One the VM does not
    carry, or a payload of another kind than declared, keeps the region out. -}
emitVariant :: Emitter -> Layout -> Text -> Text -> Maybe (Located Expression) -> TState -> Evaluator (Maybe Emitted)
emitVariant em layout owner label payload st = do
  sums <- carriedSums
  case Map.lookup owner sums >>= \shape -> (shape,) <$> variantTagged shape label of
    Just (shape, (tag, held)) -> case (held, payload) of
      (Nothing, Nothing) -> pure (bare (KindSum owner shape) tag st)
      (Just kind, Just value) -> do
        emitted <- emExpr em layout value st
        pure $ do
          (rPayload, found, st1) <- emitted
          if found == kind then make (KindSum owner shape) tag rPayload st1 else Nothing
      _ -> pure Nothing
    Nothing -> pure Nothing

-- | The tags an Option's variants have.
noneTag, someTag :: Int
noneTag = 0
someTag = 1

{-| The tag and payload of the variant a kind has under this name; the owner is
    the name a dotted constructor symbol spells first. -}
variantIn :: TaggedKind -> Maybe (Text, Text -> Maybe (Int, Maybe TaggedKind))
variantIn kind = case kind of
  KindOption payload -> Just ("Option", (`Map.lookup` Map.fromList [("None", (noneTag, Nothing)), ("Some", (someTag, Just payload))]))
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
