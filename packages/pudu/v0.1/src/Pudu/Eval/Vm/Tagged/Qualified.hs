{-| @Eval.Vm.Tagged.Qualified — Layer 1: a function or constant written after
    the module or type that owns it, as `Owner.name`. -}
module Pudu.Eval.Vm.Tagged.Qualified
  ( qualifiedName
  ) where

import Data.Text (Text)
import Pudu.Eval.DeclaredOwner (declaredOwner)
import Pudu.Eval.Env (Evaluator, lookupName)
import Pudu.Eval.Value (Value)

{-| The path and what it holds. An owner that is itself a value is that
    value's member instead, and an owner a built-in type shares is chosen by
    the first argument, so both are left to the evaluator. -}
qualifiedName :: Text -> Text -> Evaluator (Maybe (Text, Value))
qualifiedName owner member = do
  shadowed <- lookupName owner
  case shadowed of
    Nothing | declaredOwner owner == owner -> fmap (path,) <$> lookupName path
    _ -> pure Nothing
 where
  path = owner <> "." <> member
