{-| @Eval.Vm.Tagged.Text — Layer 3: a scalar shown as text, which is what a
    hole in an interpolated string is, and text joined to text. -}
module Pudu.Eval.Vm.Tagged.Text (emitShown, emitTextAfter, isShownText) where

import Data.List.NonEmpty (NonEmpty (..))
import Data.Set (Set)
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Text (Text)
import Data.Word (Word16)
import Pudu.Eval.Env (Evaluator, lookupName)
import Pudu.Eval.Value (Builtin (..), Value (..))
import Pudu.Eval.Vm.Tagged.Arith (emitBinOp)
import Pudu.Eval.Vm.Tagged.Isa (opStrOf, opStrPut, textBool, textCharacter, textSigned, textUnsigned)
import Pudu.Eval.Vm.Tagged.Kind (IntSpec (..), TaggedKind (..), intSpec)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Expression (..))
import Pudu.Source (Span)

-- | The names the built-in functions that show a value are bound to.
shownNames :: Set Text
shownNames = Set.fromList ["display", "show"]

-- | Whether `name` is one of them and no variable hides it.
isShownText :: Layout -> Text -> Bool
isShownText layout name = Set.member name shownNames && not (Map.member name layout)

-- | What showing a value takes: nothing, or its word written in a form.
data Shown
  = AlreadyText Emitted
  | Written Word16 Word16 TState

{-| `name(argument)` when `name` is still the built-in `display` or `show`.
    The two write an integer and a Bool alike; only `display` leaves text and
    a character as they are. Every other kind is left to the evaluator. -}
shownWord :: Emitter -> Layout -> Text -> Located Expression -> TState -> Evaluator (Maybe Shown)
shownWord em layout name argument st = do
  found <- lookupName name
  case found of
    Just value@(BuiltinValue builtin) | builtin == DisplayBuiltin || builtin == ShowBuiltin -> do
      emitted <- emExpr em layout argument (relying (Held name value) st)
      pure (emitted >>= shown (builtin == DisplayBuiltin))
    _ -> pure Nothing
 where
  shown keepsText emitted@(r, kind, st1) = case kind of
    KindStr | keepsText -> Just (AlreadyText emitted)
    KindBool -> Just (Written r textBool st1)
    KindChar | keepsText -> Just (Written r textCharacter st1)
    KindInt intKind -> do
      spec <- intSpec intKind
      Just (Written r (if specSigned spec then textSigned else textUnsigned) st1)
    _ -> Nothing

emitShown :: Emitter -> Layout -> Span -> Text -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitShown em layout sp name argument st = (>>= made) <$> shownWord em layout name argument st
 where
  made (AlreadyText emitted) = Just emitted
  made (Written r form st1) = do
    (rDst, st2) <- tAlloc st1
    pure (rDst, KindStr, tEmit (Just sp) opStrOf rDst r form st2)

{-| The text in `rLeft` with the text `right` stands for after it. Joining is
    associative, so a right side that is itself a join is written part by part,
    and a shown value straight after what is there: the text on the left can
    then grow where it stands, however long it is. -}
emitTextAfter :: Emitter -> Layout -> Span -> Word16 -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitTextAfter em layout sp rLeft right st = case locatedValue right of
  BinaryExpression first "+" second -> do
    begun <- emitTextAfter em layout sp rLeft first st
    case begun of
      Just (rJoined, KindStr, st1) -> emitTextAfter em layout sp rJoined second st1
      _ -> pure Nothing
  CallExpression (Located _ (NameExpression (name :| []))) [argument] | isShownText layout name ->
    (>>= joined) <$> shownWord em layout name argument st
  _ -> (>>= text) <$> emExpr em layout right st
 where
  joined (AlreadyText emitted) = text emitted
  joined (Written r form st1) = do
    (rDst, st2) <- tAlloc st1
    pure (rDst, KindStr, tEmit (Just sp) (opStrPut + fromIntegral form) rDst rLeft r st2)
  text (r, KindStr, st1) = emitBinOp sp "+" KindStr rLeft r st1
  text _ = Nothing
