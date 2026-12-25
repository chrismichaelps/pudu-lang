{-| @Eval.Vm.Tagged.Kind — Layer 0: what a value is to the tagged VM, which
    integer kinds it runs and how, and how two kinds of one place agree. -}
module Pudu.Eval.Vm.Tagged.Kind
  ( CarriedSums
  , IntSpec (..)
  , SumShape
  , TaggedKind (..)
  , classifyValue
  , comparesByBits
  , sameScalar
  , intSpec
  , isCopiedKind
  , isFlatKind
  , isNested
  , joinKind
  , platformInt
  , recordKind
  , scalarKindNamed
  , sharesStorage
  , sumShape
  , variantNumbered
  , variantTags
  , variantTagged
  ) where

import Data.Foldable (toList)
import qualified Data.IntMap.Strict as IntMap
import Data.IntMap.Strict (IntMap)
import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import Data.Text (Text)
import Data.Word (Word16)
import GHC.Float (castDoubleToWord64)
import Pudu.Eval.Value (OrdValue (..), Value (..))
import Pudu.FloatLiteral (FloatWidth (..))
import Pudu.IntegerLiteral (IntegerKind (..), integerKindFits, integerKindOf)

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
  | KindSum !Text !SumShape
  | KindMap !TaggedKind !TaggedKind
  | KindPending
  deriving stock (Eq, Ord, Show)

{-| A declared sum's variants, each holding nothing or one scalar. A variant's
    tag is its position in the declaration. -}
data SumShape = SumShape
  { shapeByName :: !(Map Text (Int, Maybe TaggedKind))
  , shapeByTag :: !(IntMap (Text, Maybe TaggedKind))
  }
  deriving stock (Eq, Ord, Show)

-- | The declared sums the VM carries, by the owner their values name.
type CarriedSums = Map Text SumShape

-- | How many variants a carried sum may have; a tag is one instruction operand.
variantLimit :: Int
variantLimit = 4096

-- | The shape of variants in declaration order, when there are few enough to number.
sumShape :: [(Text, Maybe TaggedKind)] -> Maybe SumShape
sumShape variants
  | null variants || length variants > variantLimit = Nothing
  | otherwise = Just SumShape
      { shapeByName = Map.fromList [(name, (tag, payload)) | (tag, (name, payload)) <- numbered]
      , shapeByTag = IntMap.fromList numbered
      }
 where
  numbered = zip [0 ..] variants

-- | A variant's tag and payload, by its name.
variantTagged :: SumShape -> Text -> Maybe (Int, Maybe TaggedKind)
variantTagged shape name = Map.lookup name (shapeByName shape)

-- | A variant's name and payload, by its tag.
variantNumbered :: SumShape -> Int -> Maybe (Text, Maybe TaggedKind)
variantNumbered shape tag = IntMap.lookup tag (shapeByTag shape)

variantTags :: SumShape -> [Int]
variantTags = IntMap.keys . shapeByTag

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

-- | The scalar kind a written type name stands for.
scalarKindNamed :: Text -> Maybe TaggedKind
scalarKindNamed name = case Map.lookup name otherScalars of
  Just kind -> Just kind
  Nothing -> do
    kind <- integerKindOf name
    KindInt kind <$ intSpec kind

otherScalars :: Map Text TaggedKind
otherScalars = Map.fromList [("Bool", KindBool), ("Float", KindFloat), ("Float64", KindFloat)]

platformInt :: TaggedKind
platformInt = KindInt PlatformSigned

-- | Kinds that fit one slot with nothing behind it: record fields, payloads, map values.
isFlatKind :: TaggedKind -> Bool
isFlatKind kind = case kind of
  KindBool -> True
  KindInt _ -> True
  KindFloat -> True
  _ -> False

{-| Kinds that may stand inside a record, a tuple or an array. A map may not:
    a lookup may index it in place, which a second holder would see. -}
isNested :: TaggedKind -> Bool
isNested kind = case kind of
  KindMap _ _ -> False
  KindPending -> False
  _ -> True

{-| Kinds whose storage is written in place, so that a second holder of it has
    to be known. Text and bytes never are. -}
sharesStorage :: TaggedKind -> Bool
sharesStorage kind = case kind of
  KindArray _ -> True
  KindRecord _ _ -> True
  KindTuple _ -> True
  KindMap _ _ -> True
  _ -> False

-- | Kinds a register copy duplicates entirely, so two names never share storage.
isCopiedKind :: TaggedKind -> Bool
isCopiedKind kind = case kind of
  KindOption payload -> payload == KindPending || isFlatKind payload
  KindSum _ _ -> True
  _ -> isFlatKind kind

{-| Whether two scalars are one constant. Floats compare by their bits, since
    two zeros are equal and still answer differently. -}
sameScalar :: Value -> Value -> Bool
sameScalar left right = case (left, right) of
  (FloatValue wide a, FloatValue wide' b) -> wide == wide' && castDoubleToWord64 a == castDoubleToWord64 b
  _ -> left == right

{-| Kinds whose variants are equal exactly when their tags and payload words are.
    A float is not: two zeros differ in bits and one not-a-number does not equal itself. -}
comparesByBits :: TaggedKind -> Bool
comparesByBits kind = case kind of
  KindOption payload -> payload /= KindFloat
  KindSum _ shape -> all ((/= Just KindFloat) . snd) (shapeByTag shape)
  _ -> False

flatKindOf :: Value -> Maybe TaggedKind
flatKindOf value = case value of
  BoolValue _ -> Just KindBool
  IntValue kind n | Just _ <- intSpec kind, integerKindFits kind n -> Just (KindInt kind)
  FloatValue Float64Width _ -> Just KindFloat
  _ -> Nothing

copiedKindOf :: CarriedSums -> Value -> Maybe TaggedKind
copiedKindOf sums value = case value of
  SumValue "Option" "Some" [payload] -> KindOption <$> flatKindOf payload
  SumValue "Option" "None" [] -> Just (KindOption KindPending)
  SumValue owner _ _ -> do
    shape <- Map.lookup owner sums
    if holdsVariant owner shape value then Just (KindSum owner shape) else Nothing
  _ -> flatKindOf value

{-| Whether a value is a variant of `shape` holding what the shape says. A
    constructor not yet given its payload is not. -}
holdsVariant :: Text -> SumShape -> Value -> Bool
holdsVariant owner shape value = case value of
  SumValue held name payload | held == owner -> case (variantTagged shape name, payload) of
    (Just (_, Nothing), []) -> True
    (Just (_, Just kind), [item]) -> flatKindOf item == Just kind
    _ -> False
  _ -> False

{-| Whether a value is one `kind` describes, a pending part describing nothing.
    `Option`, arrays and maps that are empty are of every kind of theirs. -}
holdsKind :: TaggedKind -> Value -> Bool
holdsKind kind value = case (kind, value) of
  (KindInt wanted, IntValue found n) -> wanted == found && integerKindFits found n
  (KindFloat, FloatValue Float64Width _) -> True
  (KindBool, BoolValue _) -> True
  (KindStr, StrValue _) -> True
  (KindOption _, SumValue "Option" "None" []) -> True
  (KindOption held, SumValue "Option" "Some" [payload]) -> flatKindOf payload == Just held
  (KindSum owner shape, _) -> holdsVariant owner shape value
  (KindBytes, BytesValue _) -> True
  (KindArray element, ArrayValue items) -> all (holdsKind element) items
  (KindTuple kinds, TupleValue items) -> length kinds == length items && and (zipWith holdsKind kinds items)
  (KindRecord owner kinds, RecordValue held fields) ->
    owner == held && Map.size kinds == length fields && and (zipWith (holdsField kinds) [0 ..] fields)
  _ -> False
 where
  holdsField kinds index (name, field) = case Map.lookup name kinds of
    Just (place, held) -> place == (index :: Int) && holdsKind held field
    Nothing -> False

-- | The kind a value is carried as at the top of a region, a map included.
classifyValue :: CarriedSums -> Value -> Maybe TaggedKind
classifyValue sums value = case value of
  OrderedMapValue entries -> do
    keyKind <- uniform keyKindOf (map unOrdValue (Map.keys entries))
    valueKind <- uniform flatKindOf (Map.elems entries)
    Just (KindMap keyKind valueKind)
  _ -> nestedKindOf sums value
 where
  keyKindOf key = case flatKindOf key of
    Just kind@(KindInt _) -> Just kind
    _ -> Nothing

-- | The kind of a value that may stand inside another; a map may not.
nestedKindOf :: CarriedSums -> Value -> Maybe TaggedKind
nestedKindOf sums value = case value of
  StrValue _ -> Just KindStr
  BytesValue _ -> Just KindBytes
  ArrayValue items -> KindArray <$> uniform (nestedKindOf sums) (toList items)
  RecordValue owner fields -> traverse (\(name, field) -> (name,) <$> nestedKindOf sums field) fields >>= recordKind owner
  TupleValue items | not (null items) -> KindTuple <$> traverse (nestedKindOf sums) items
  _ -> copiedKindOf sums value

-- | The kind of a record from its fields' kinds, in the order it holds them.
recordKind :: Text -> [(Text, TaggedKind)] -> Maybe TaggedKind
recordKind owner fields
  | null fields = Nothing
  | otherwise = Just (KindRecord owner (Map.fromList [(name, (index, kind)) | (index, (name, kind)) <- zip [0 ..] fields]))

{-| The one kind every item has, `KindPending` for none, `Nothing` when they
    differ. Every item is read: the items of one collection share a declared
    type, but a `dynamic` one holds values of many kinds. -}
uniform :: (Value -> Maybe TaggedKind) -> [Value] -> Maybe TaggedKind
uniform kindOf = go KindPending
 where
  go !kind items = case items of
    [] -> Just kind
    item : rest
      | holdsKind kind item -> go kind rest
      | otherwise -> kindOf item >>= joinKind kind >>= (`go` rest)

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
