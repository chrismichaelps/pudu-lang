{-| @Type.Check.Hint — what a function literal's call says about a parameter written without a type. -}
module Pudu.Type.Check.Hint
  ( knownType
  ) where

import Pudu.Source (Span)
import Pudu.Type.Env (Checker, inputHints)
import Pudu.Type.Unify (unify, zonk)
import Pudu.Type.Value (Type (..))

{-| The type as far as it is known. An open one that is an unwritten parameter
    of an enclosing literal takes the input type the literal's call gives it.

    Only a read that needs the type asks. A parameter nothing reads through is
    settled by the call, which may widen it. -}
knownType :: Span -> Type -> Checker Type
knownType at typeValue = do
  resolved <- zonk typeValue
  case resolved of
    VariableType _ -> inputHints >>= hinted resolved
    _ -> pure resolved
 where
  hinted open hints = case hints of
    [] -> pure open
    (parameter, input) : rest -> do
      held <- zonk parameter
      if held == open then unify at open input >>= zonk else hinted open rest
