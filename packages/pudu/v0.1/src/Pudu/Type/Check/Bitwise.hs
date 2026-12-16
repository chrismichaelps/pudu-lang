{-| @Pudu.Type.Check.Bitwise — `|`, `&` and `^` take two integers of one type.

    Both backends define the three operators on the integer family only, so a
    program the checker admits here runs; any other operand is refused before
    it reaches them. -}
module Pudu.Type.Check.Bitwise (bitwiseOperators, bitwiseType) where

import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Source (Span)
import Pudu.Type.Env (Checker, report)
import Pudu.Type.Unify (unify, zonk)
import Pudu.Type.Value (NominalId (..), Type (..), renderType)

-- | The operators this rule types.
bitwiseOperators :: Set.Set Text
bitwiseOperators = Set.fromList ["|", "&", "^"]

-- | The types every bitwise operator is defined on.
integerFamily :: Set.Set Text
integerFamily = Set.fromList
  [ "Int8", "Int16", "Int32", "Int64", "Int128", "Int"
  , "UInt8", "UInt16", "UInt32", "UInt64", "UInt128", "UInt"
  , "BigInt"
  ]

-- | The logical operator a `Bool` operand means, by bitwise spelling.
logicalSpelling :: Map.Map Text Text
logicalSpelling = Map.fromList [("|", "||"), ("&", "&&"), ("^", "!=")]

{-| The operands unify; the type they share must be an integer. A type still
    being solved, a type parameter, an application not yet reduced, and an
    operand already in error or diverging are left to their use; every other
    type is refused here. -}
bitwiseType :: Span -> Text -> Type -> Type -> Checker Type
bitwiseType spanValue operator left right = do
  shared <- unify spanValue left right
  resolved <- zonk shared
  case resolved of
    NominalType identity []
      | Set.member (nominalName identity) integerFamily -> pure resolved
      | nominalName identity == "Bool" -> refuse resolved (boolHint (Map.lookup operator logicalSpelling))
    VariableType{} -> pure resolved
    RigidType{} -> pure resolved
    AppliedType{} -> pure resolved
    ErrorType -> pure resolved
    NeverType -> pure resolved
    _ -> refuse resolved integerHint
 where
  refuse found hint = do
    report "E3119" spanValue (operator <> " takes two integers, and this gives it " <> renderType found) (Just hint)
    pure ErrorType
  boolHint logical = case logical of
    Just spelled -> "for Bool, write " <> spelled
    Nothing -> integerHint
  integerHint = "bitwise operators combine the bits of two integers of the same type"
