{-| @Eval.Vm.Tagged.Kind — Layer 0: what a value is to the tagged VM, which
    integer kinds it runs and how, and how two kinds of one place agree. -}
module Pudu.Eval.Vm.Tagged.Kind
  ( IntSpec (..)
  , TaggedKind (..)
  , classifyValue
  , intSpec
  , isCopiedKind
  , isFlatKind
  , joinKind
  , platformInt
  ) where

import Data.Foldable (toList)
import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import Data.Text (Text)
import Data.Word (Word16)
import Pudu.Eval.Value (OrdValue (..), Value (..))
import Pudu.FloatLiteral (FloatWidth (..))
import Pudu.IntegerLiteral (IntegerKind (..), integerKindFits)

{-| `KindPending` stands for a part no value has shown yet: the element of an
    empty array, the payload of `None`, the key and value of an empty map. -}
data TaggedKind
  = KindBool
  | KindInt !IntegerKind
  | KindFloat
  | KindStr
  | KindBytes
  | KindArray !TaggedKind
  | KindRecord !Text !(Map Text (Int, TaggedKind))
  | KindTuple ![TaggedKind]
  | KindOption !TaggedKind
  | KindMap !TaggedKind !TaggedKind
  | KindPending
  deriving stock (Eq, Ord, Show)

{-| How the VM runs one integer kind: widths below 64 run on the 64-bit
    operations and a range check (`specRange`), 64-bit unsigned on its own. -}
data IntSpec = IntSpec
  { specWidth :: !Word16
  , specSigned :: !Bool
  , specRange :: !(Maybe Word16)
  }

-- | Every integer kind the VM runs; one outside it keeps its region out.
intSpecs :: Map IntegerKind IntSpec
intSpecs =
  Map.fromList
    [ (SignedKind 8, IntSpec 8 True (Just 0))
    , (SignedKind 16, IntSpec 16 True (Just 1))
    , (SignedKind 32, IntSpec 32 True (Just 2))
    , (SignedKind 64, IntSpec 64 True Nothing)
    , (PlatformSigned, IntSpec 64 True Nothing)
    , (UnsignedKind 8, IntSpec 8 False (Just 3))
    , (UnsignedKind 16, IntSpec 16 False (Just 4))
    , (UnsignedKind 32, IntSpec 32 False (Just 5))
    , (UnsignedKind 64, IntSpec 64 False Nothing)
    , (PlatformUnsigned, IntSpec 64 False Nothing)
    ]

intSpec :: IntegerKind -> Maybe IntSpec
intSpec kind = Map.lookup kind intSpecs

platformInt :: TaggedKind
platformInt = KindInt PlatformSigned

-- | Kinds that fit one slot with nothing behind it: record fields, payloads, map values.
isFlatKind :: TaggedKind -> Bool
isFlatKind kind = case kind of
  KindBool -> True
  KindInt _ -> True
  KindFloat -> True
  _ -> False

-- | Kinds a register copy duplicates entirely, so two names never share storage.
isCopiedKind :: TaggedKind -> Bool
isCopiedKind kind = case kind of
  KindOption payload -> payload == KindPending || isFlatKind payload
  _ -> isFlatKind kind

flatKindOf :: Value -> Maybe TaggedKind
flatKindOf value = case value of
  BoolValue _ -> Just KindBool
  IntValue kind n | Just _ <- intSpec kind, integerKindFits kind n -> Just (KindInt kind)
  FloatValue Float64Width _ -> Just KindFloat
  _ -> Nothing

copiedKindOf :: Value -> Maybe TaggedKind
copiedKindOf value = case value of
  SumValue "Option" "Some" [payload] -> KindOption <$> flatKindOf payload
  SumValue "Option" "None" [] -> Just (KindOption KindPending)
  _ -> flatKindOf value

elementKindOf :: Value -> Maybe TaggedKind
elementKindOf value = case value of
  StrValue _ -> Just KindStr
  TupleValue items | not (null items) -> KindTuple <$> traverse copiedKindOf items
  _ -> copiedKindOf value

classifyValue :: Value -> Maybe TaggedKind
classifyValue value = case copiedKindOf value of
  Just kind -> Just kind
  Nothing -> case value of
    StrValue _ -> Just KindStr
    BytesValue _ -> Just KindBytes
    ArrayValue items -> KindArray <$> uniform elementKindOf (toList items)
    RecordValue owner fields | not (null fields) -> do
      kinds <- traverse (\(name, field) -> (name,) <$> copiedKindOf field) fields
      Just (KindRecord owner (Map.fromList [(name, (index, kind)) | (index, (name, kind)) <- zip [0 ..] kinds]))
    TupleValue items | not (null items) -> KindTuple <$> traverse copiedKindOf items
    OrderedMapValue entries -> do
      keyKind <- uniform (keyKindOf . unOrdValue) (Map.keys entries)
      valueKind <- uniform flatKindOf (Map.elems entries)
      Just (KindMap keyKind valueKind)
    _ -> Nothing
 where
  keyKindOf key = case flatKindOf key of
    Just kind@(KindInt _) -> Just kind
    _ -> Nothing

{-| The one kind every item has, `KindPending` for none, `Nothing` when they
    differ. The items of one collection share a declared type, so a first item
    whose kind is complete speaks for the rest; one with a pending part, such
    as `None`, does not, and every item is read. -}
uniform :: (a -> Maybe TaggedKind) -> [a] -> Maybe TaggedKind
uniform kindOf items = case items of
  [] -> Just KindPending
  first : rest -> do
    kind <- kindOf first
    if settled kind || all ((== Just kind) . kindOf) rest
      then Just kind
      else foldr (\item acc -> acc >>= \k -> kindOf item >>= joinKind k) (Just kind) rest

-- | Whether a kind has no pending part.
settled :: TaggedKind -> Bool
settled kind = case kind of
  KindPending -> False
  KindArray element -> settled element
  KindOption payload -> settled payload
  KindMap key value -> settled key && settled value
  KindTuple items -> all settled items
  KindRecord _ fields -> all (settled . snd) fields
  _ -> True

{-| The kind both sides describe, a pending part taking the other side's part;
    `Nothing` when they disagree. -}
joinKind :: TaggedKind -> TaggedKind -> Maybe TaggedKind
joinKind left right = case (left, right) of
  _ | left == right -> Just left
  (KindPending, _) -> Just right
  (_, KindPending) -> Just left
  (KindArray a, KindArray b) -> KindArray <$> joinKind a b
  (KindOption a, KindOption b) -> KindOption <$> joinKind a b
  (KindMap ka va, KindMap kb vb) -> KindMap <$> joinKind ka kb <*> joinKind va vb
  (KindTuple as, KindTuple bs) | length as == length bs -> KindTuple <$> sequence (zipWith joinKind as bs)
  (KindRecord owner fs, KindRecord owner' gs)
    | owner == owner', Map.keys fs == Map.keys gs ->
        KindRecord owner <$> sequence (Map.intersectionWith joinField fs gs)
  _ -> Nothing
 where
  joinField (i, a) (j, b)
    | i == j = (i,) <$> joinKind a b
    | otherwise = Nothing
