{-| @Type.Check.Operand — which types an operator is defined on.

    Each operator belongs to one class of operands, and each class admits,
    refuses, or cannot yet judge a type. A use that cannot be judged is kept
    and judged once more when inference has finished. -}
module Pudu.Type.Check.Operand
  ( OperandClass (..)
  , Verdict (..)
  , classVerdict
  , finishOperands
  , operandClasses
  , requireOperand
  ) where

import Data.Foldable (for_)
import qualified Data.Map.Strict as Map
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Source (Span)
import Pudu.Type.Env (Checker, OperandUse (..), keepOperand, report, takeOperands)
import Pudu.Type.Unify (zonk)
import Pudu.Type.Value (NominalId, Type (..), renderType)

{-| The operand types an operator accepts. Equality is defined on every type
    and belongs to no class. -}
data OperandClass
  = Integers
  | Numbers
  | Joinable
  | Ordered
  deriving stock (Eq, Ord, Show, Enum, Bounded)

{-| What a class answers for a type. An `Undecided` type may still be admitted
    or refused by what it stands for; the other two answers are final. -}
data Verdict
  = Admitted
  | Undecided
  | Refused
  deriving stock (Eq, Ord, Show, Enum, Bounded)

-- | The class of each operator that has one, by spelling.
operandClasses :: Map.Map Text OperandClass
operandClasses = Map.fromList
  [ ("+", Joinable)
  , ("-", Numbers), ("*", Numbers), ("/", Numbers)
  , ("%", Integers)
  , ("&+", Integers), ("&-", Integers), ("&*", Integers)
  , ("+|", Integers), ("-|", Integers), ("*|", Integers)
  , ("<<", Integers), (">>", Integers)
  , ("&", Integers), ("|", Integers), ("^", Integers), ("~", Integers)
  , ("<", Ordered), ("<=", Ordered), (">", Ordered), (">=", Ordered)
  ]

integerFamily :: Set.Set NominalId
integerFamily = Set.fromList
  [ "Int8", "Int16", "Int32", "Int64", "Int128", "Int"
  , "UInt8", "UInt16", "UInt32", "UInt64", "UInt128", "UInt"
  , "BigInt"
  ]

numberFamily :: Set.Set NominalId
numberFamily = integerFamily <> Set.fromList ["Float", "Float32", "Float64", "Decimal"]

-- | The named types each class is defined on.
classTypes :: Map.Map OperandClass (Set.Set NominalId)
classTypes = Map.fromList
  [ (Integers, integerFamily)
  , (Numbers, numberFamily)
  , (Joinable, Set.insert "Str" numberFamily)
  , (Ordered, numberFamily <> Set.fromList ["Str", "Char", "Bool"])
  ]

-- | How a refusal names what a class takes, and what to write instead.
classWording :: Map.Map OperandClass (Text, Text)
classWording = Map.fromList
  [ (Integers, ("integers", "convert both operands to one integer type"))
  , (Numbers, ("numbers", "convert both operands to one number type"))
  , (Joinable, ("numbers or text", "convert both operands to one number type, or to Str"))
  , (Ordered, ("numbers, text, characters, Bool values or tuples of them", "compare a part of each value that has an order"))
  ]

-- | The logical operator a `Bool` operand means, by bitwise spelling.
logicalSpelling :: Map.Map Text Text
logicalSpelling = Map.fromList [("|", "||"), ("&", "&&"), ("^", "!="), ("~", "!")]

{-| Judge a type with everything inference knows about it already in place. A
    borrow is judged as what it borrows. -}
classVerdict :: OperandClass -> Type -> Verdict
classVerdict operands typeValue = case typeValue of
  NominalType identity []
    | Set.member identity (Map.findWithDefault Set.empty operands classTypes) -> Admitted
  TupleTypeValue members
    | operands == Ordered -> maximum (Admitted : map keyVerdict members)
  ReferenceTypeValue _ target -> classVerdict operands target
  VariableType _ -> Undecided
  RigidType _ -> Undecided
  AppliedType _ _ -> Undecided
  DynamicTypeValue _ -> Undecided
  ErrorType -> Admitted
  NeverType -> Admitted
  _ -> Refused

{-| Whether a value inside an ordered tuple can be ordered beside the others.
    Every value can, except one that is or holds a function. A container of
    functions may be empty, so its type alone does not decide. -}
keyVerdict :: Type -> Verdict
keyVerdict typeValue = case typeValue of
  FunctionTypeRequiring {} -> Refused
  RestrictedType _ _ -> Refused
  NominalType _ arguments -> min Undecided (maximum (Admitted : map keyVerdict arguments))
  TupleTypeValue members -> maximum (Admitted : map keyVerdict members)
  ReferenceTypeValue _ target -> keyVerdict target
  VariableType _ -> Undecided
  RigidType _ -> Undecided
  AppliedType _ _ -> Undecided
  DynamicTypeValue _ -> Undecided
  _ -> Admitted

{-| Hold an operand to its operator's class, answering the operand's type. A
    refused operand answers the error type, so one mistake is reported once. -}
requireOperand :: Span -> Text -> Type -> Checker Type
requireOperand spanValue operator operand = case Map.lookup operator operandClasses of
  Nothing -> pure operand
  Just operands -> do
    resolved <- zonk operand
    case classVerdict operands resolved of
      Admitted -> pure operand
      Undecided -> operand <$ keepOperand (OperandUse spanValue operator operand)
      Refused -> ErrorType <$ refuse spanValue operator operands resolved

{-| Judge the kept uses. One that is still open belongs to a type parameter or
    to a value nothing uses. -}
finishOperands :: Checker ()
finishOperands = do
  uses <- takeOperands
  for_ uses $ \use -> for_ (Map.lookup (usedOperator use) operandClasses) $ \operands -> do
    resolved <- zonk (usedOperand use)
    case classVerdict operands resolved of
      Refused -> refuse (usedSpan use) (usedOperator use) operands resolved
      _ -> pure ()

refuse :: Span -> Text -> OperandClass -> Type -> Checker ()
refuse spanValue operator operands found =
  report "E3119" spanValue (operator <> " takes " <> taken <> ", and this gives it " <> renderType found) (Just help)
 where
  (taken, general) = Map.findWithDefault ("another type", "convert the operands") operands classWording
  help = case found of
    NominalType "Bool" [] | Just logical <- Map.lookup operator logicalSpelling -> "for Bool, write " <> logical
    _ -> general
