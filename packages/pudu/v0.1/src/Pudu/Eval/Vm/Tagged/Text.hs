{-| @Eval.Vm.Tagged.Text — Layer 3: a scalar shown as text, which is what a
    hole in an interpolated string is. -}
module Pudu.Eval.Vm.Tagged.Text (emitShown, shownNames) where

import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Eval.Env (Evaluator, lookupName)
import Pudu.Eval.Value (Builtin (..), Value (..))
import Pudu.Eval.Vm.Tagged.Isa (opStrOf, textBool, textCharacter, textSigned, textUnsigned)
import Pudu.Eval.Vm.Tagged.Kind (IntSpec (..), TaggedKind (..), intSpec)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Frontend.Syntax.Located (Located)
import Pudu.Frontend.Syntax.Tree (Expression)
import Pudu.Source (Span)

-- | The names the built-in functions that show a value are bound to.
shownNames :: Set Text
shownNames = Set.fromList ["display", "show"]

{-| `name(argument)` when `name` is still the built-in `display` or `show`.
    The two write an integer and a Bool alike; only `display` leaves text and
    a character as they are. Every other kind is left to the evaluator. -}
emitShown :: Emitter -> Layout -> Span -> Text -> Located Expression -> TState -> Evaluator (Maybe Emitted)
emitShown em layout sp name argument st = do
  found <- lookupName name
  case found of
    Just value@(BuiltinValue builtin) | builtin == DisplayBuiltin || builtin == ShowBuiltin -> do
      emitted <- emExpr em layout argument (relying (Held name value) st)
      pure (emitted >>= shown (builtin == DisplayBuiltin))
    _ -> pure Nothing
 where
  shown keepsText emitted@(r, kind, st1) = case kind of
    KindStr | keepsText -> Just emitted
    KindBool -> written r textBool st1
    KindChar | keepsText -> written r textCharacter st1
    KindInt intKind -> do
      spec <- intSpec intKind
      written r (if specSigned spec then textSigned else textUnsigned) st1
    _ -> Nothing
  written r form st1 = do
    (rDst, st2) <- tAlloc st1
    pure (rDst, KindStr, tEmit (Just sp) opStrOf rDst r form st2)
