{-| @Eval.Vm.Tagged.Character — Layer 3: `charFromCode(value)`. A character's
    slot holds its code point, so its code is the slot itself and making one
    from a code only asks whether the code is a character's. -}
module Pudu.Eval.Vm.Tagged.Character (charFromCodeName, emitCharFromCode) where

import Data.Int (Int64)
import Data.Text (Text)
import Data.Word (Word16)
import Pudu.Eval.Env (Evaluator, lookupName)
import Pudu.Eval.Value (Builtin (CharFromCodeBuiltin), Value (BuiltinValue))
import Pudu.Eval.Vm.Tagged.Isa (opBitAnd, opBitOr, opCmpLe)
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), platformInt)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Eval.Vm.Tagged.Variant (someWhen)
import Pudu.Frontend.Syntax.Located (Located)
import Pudu.Frontend.Syntax.Tree (Expression)
import Pudu.Source (Span)

charFromCodeName :: Text
charFromCodeName = "charFromCode"

{-| The character of a code, while the name still holds the built-in. A code
    outside both ranges of characters answers `None`. -}
emitCharFromCode :: Emitter -> Layout -> Span -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitCharFromCode em layout sp argument st = do
  found <- lookupName charFromCodeName
  case found of
    Just value@(BuiltinValue CharFromCodeBuiltin) -> do
      emitted <- emExpr em layout argument (relying (Held charFromCodeName value) st)
      pure (emitted >>= made)
    _ -> pure Nothing
 where
  made (r, kind, st1)
    | kind /= platformInt = Nothing
    | otherwise = do
        (rBefore, st2) <- within r beforeSurrogates st1
        (rAfter, st3) <- within r afterSurrogates st2
        (rHolds, st4) <- tAlloc st3
        someWhen sp rHolds (\cur -> Just (r, KindChar, cur)) (tEmit Nothing opBitOr rHolds rBefore rAfter st4)

-- | The code points that are characters: all but the surrogates.
beforeSurrogates, afterSurrogates :: (Int64, Int64)
beforeSurrogates = (0, 0xD7FF)
afterSurrogates = (0xE000, 0x10FFFF)

-- | A register that is true when `r` lies in the range, both ends included.
within :: Word16 -> (Int64, Int64) -> TState -> Maybe (Word16, TState)
within r (low, high) st = do
  (rLow, st1) <- tConst (CInt low) st
  (rHigh, st2) <- tConst (CInt high) st1
  (rFrom, st3) <- tAlloc st2
  (rTo, st4) <- tAlloc (tEmit Nothing opCmpLe rFrom rLow r st3)
  (rBoth, st5) <- tAlloc (tEmit Nothing opCmpLe rTo r rHigh st4)
  pure (rBoth, tEmit Nothing opBitAnd rBoth rFrom rTo st5)
