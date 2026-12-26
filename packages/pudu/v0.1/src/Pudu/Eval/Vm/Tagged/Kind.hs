{-| @Eval.Vm.Tagged.Kind — Layer 0: what a value is to the tagged VM, which
    integer kinds it runs and how, and how two kinds of one place agree. -}
module Pudu.Eval.Vm.Tagged.Kind
  ( CarriedSums
  , IntSpec (..)
  , SumShape
  , TaggedKind (..)
  , classifyValue
  , comparesByBits
  , hasPending
  , sameScalar
  , intSpec
  , isCopiedKind
  , isFlatKind
  , isInline
  , isKeyKind
  , mentions
  , isNested
  , joinKind
  , platformInt
  , recordKind
  , scalarKindNamed
  , shapeOf
  , sharesStorage
  , sumKind
  , sumShape
  , variantNumbered
  , variantTags
  , variantTagged
  , flatKindOf
  , without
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
  | KindChar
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

{-| A sum's variants, each with the kinds of what it holds. A variant's tag is
    its position in the declaration. A part whose kind the declaration does
    not say is pending until a value shows it, so a variant with a pending
    part is one that no value here is. -}
data SumShape = SumShape
  { shapeTags :: !(Map Text Int)
  , shapeVariants :: !(IntMap (Text, [TaggedKind]))
  }
  deriving stock (Eq, Ord, Show)

-- | The declared sums the VM carries, by the owner their values name.
type CarriedSums = Map Text SumShape

-- | How many variants a carried sum may have; a tag is one instruction operand.
variantLimit :: Int
variantLimit = 4096

-- | The shape of variants in declaration order, when there are few enough to number.
sumShape :: [(Text, [TaggedKind])] -> Maybe SumShape
sumShape variants
  | null variants || length variants > variantLimit = Nothing
  | otherwise = Just SumShape
      { shapeTags = Map.fromList [(name, tag) | (tag, (name, _)) <- numbered]
      , shapeVariants = IntMap.fromList numbered
      }
 where
  numbered = zip [0 ..] variants

-- | The shape of the sum an owner names: a declared one, or the built-in `Result`.
shapeOf :: CarriedSums -> Text -> Maybe SumShape
shapeOf sums owner = case Map.lookup owner sums of
  Nothing | owner == "Result" -> sumShape [("Ok", [KindPending]), ("Err", [KindPending])]
  found -> found

-- | A variant's tag and what it holds, by its name.
variantTagged :: SumShape -> Text -> Maybe (Int, [TaggedKind])
variantTagged shape name = do
  tag <- Map.lookup name (shapeTags shape)
  (tag,) . snd <$> variantNumbered shape tag

-- | A variant's name and what it holds, by its tag.
variantNumbered :: SumShape -> Int -> Maybe (Text, [TaggedKind])
variantNumbered shape tag = IntMap.lookup tag (shapeVariants shape)

{-| The kind of a sum one of whose values is the variant `tag` holding parts of
    these kinds; `Nothing` when the declaration says otherwise, or when a part
    holds the same sum, whose kind would grow with its values. -}
sumKind :: Text -> SumShape -> Int -> [TaggedKind] -> Maybe TaggedKind
sumKind owner shape tag kinds = do
  (name, known) <- variantNumbered shape tag
  if length known /= length kinds || any (mentions owner) kinds then Nothing else Just ()
  joined <- sequence (zipWith joinKind known kinds)
  Just (KindSum owner shape{shapeVariants = IntMap.insert tag (name, joined) (shapeVariants shape)})

{-| The same sum when it is known not to be the variant `tag`. -}
without :: Int -> SumShape -> SumShape
without tag shape = shape{shapeVariants = IntMap.adjust (fmap (map (const KindPending))) tag (shapeVariants shape)}

-- | Whether some part of a kind is still to be shown; a sum's variants are left out, being met one at a time.
hasPending :: TaggedKind -> Bool
hasPending kind = case kind of
  KindPending -> True
  KindArray element -> hasPending element
  KindOption held -> hasPending held
  KindTuple items -> any hasPending items
  KindRecord _ fields -> any (hasPending . snd) fields
  KindMap key held -> hasPending key || hasPending held
  _ -> False

-- | Whether a kind is of, or holds, a value the declared type `owner` names.
mentions :: Text -> TaggedKind -> Bool
mentions owner kind = case kind of
  KindArray element -> mentions owner element
  KindOption held -> mentions owner held
  KindTuple items -> any (mentions owner) items
  KindRecord name fields -> name == owner || any (mentions owner . snd) fields
  KindSum name shape -> name == owner || any (any (mentions owner) . snd) (shapeVariants shape)
  _ -> False

variantTags :: SumShape -> [Int]
variantTags = IntMap.keys . shapeVariants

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
otherScalars = Map.fromList [("Bool", KindBool), ("Char", KindChar), ("Float", KindFloat), ("Float64", KindFloat)]

platformInt :: TaggedKind
platformInt = KindInt PlatformSigned

-- | Kinds that fit one slot with nothing behind it: record fields, payloads, map values.
isFlatKind :: TaggedKind -> Bool
isFlatKind kind = case kind of
  KindBool -> True
  KindChar -> True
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
  KindOption held -> isInline [held]
  KindSum _ shape -> all (isInline . snd) (shapeVariants shape)
  _ -> isFlatKind kind

{-| Whether what a variant holds fits its slot beside the tag: nothing, or one
    flat part. Anything else stands in storage the slot points at. -}
isInline :: [TaggedKind] -> Bool
isInline kinds = case kinds of
  [] -> True
  [kind] -> kind == KindPending || isFlatKind kind
  _ -> False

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
  KindOption held -> bitwise [held]
  KindSum _ shape -> all (bitwise . snd) (shapeVariants shape)
  _ -> False
 where
  bitwise kinds = isInline kinds && KindFloat `notElem` kinds

flatKindOf :: Value -> Maybe TaggedKind
flatKindOf value = case value of
  BoolValue _ -> Just KindBool
  IntValue kind n | Just _ <- intSpec kind, integerKindFits kind n -> Just (KindInt kind)
  FloatValue Float64Width _ -> Just KindFloat
  CharValue _ -> Just KindChar
  _ -> Nothing

{-| Whether a value is one `kind` describes, a pending part describing nothing.
    `Option`, arrays and maps that are empty are of every kind of theirs. -}
holdsKind :: TaggedKind -> Value -> Bool
holdsKind kind value = case (kind, value) of
  (KindInt wanted, IntValue found n) -> wanted == found && integerKindFits found n
  (KindFloat, FloatValue Float64Width _) -> True
  (KindBool, BoolValue _) -> True
  (KindChar, CharValue _) -> True
  (KindStr, StrValue _) -> True
  (KindOption _, SumValue "Option" "None" []) -> True
  (KindOption held, SumValue "Option" "Some" [payload]) -> holdsKind held payload
  (KindSum owner shape, SumValue held name payload) | owner == held, Just (_, kinds) <- variantTagged shape name ->
    length kinds == length payload && and (zipWith holdsKind kinds payload)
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
    keyKind <- uniform (keyed . nestedKindOf sums) (map unOrdValue (Map.keys entries))
    valueKind <- uniform (nestedKindOf sums) (Map.elems entries)
    Just (KindMap keyKind valueKind)
  _ -> nestedKindOf sums value
 where
  keyed kind = kind >>= \held -> if isKeyKind held then Just held else Nothing

-- | Whether a map may be keyed by this kind: a whole number, a character or text.
isKeyKind :: TaggedKind -> Bool
isKeyKind kind = case kind of
  KindInt _ -> True
  KindChar -> True
  KindStr -> True
  _ -> False

-- | The kind of a value that may stand inside another; a map may not.
nestedKindOf :: CarriedSums -> Value -> Maybe TaggedKind
nestedKindOf sums value = case value of
  StrValue _ -> Just KindStr
  BytesValue _ -> Just KindBytes
  ArrayValue items -> KindArray <$> uniform (nestedKindOf sums) (toList items)
  RecordValue owner fields -> traverse (\(name, field) -> (name,) <$> nestedKindOf sums field) fields >>= recordKind owner
  TupleValue items | not (null items) -> KindTuple <$> traverse (nestedKindOf sums) items
  SumValue "Option" "Some" [payload] -> KindOption <$> nestedKindOf sums payload
  SumValue "Option" "None" [] -> Just (KindOption KindPending)
  SumValue owner name payload -> do
    shape <- shapeOf sums owner
    (tag, _) <- variantTagged shape name
    kinds <- traverse (nestedKindOf sums) payload
    sumKind owner shape tag kinds
  _ -> flatKindOf value

{-| The kind of a record from its fields' kinds, in the order it holds them. A
    record inside itself has none: its kind would grow with its values. -}
recordKind :: Text -> [(Text, TaggedKind)] -> Maybe TaggedKind
recordKind owner fields
  | null fields || any (mentions owner . snd) fields = Nothing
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
  (KindSum owner a, KindSum owner' b)
    | owner == owner', shapeTags a == shapeTags b ->
        (\joined -> KindSum owner a{shapeVariants = joined}) <$> sequence (IntMap.intersectionWith joinVariant (shapeVariants a) (shapeVariants b))
  _ -> Nothing
 where
  joinField (i, a) (j, b)
    | i == j = (i,) <$> joinKind a b
    | otherwise = Nothing
  joinVariant (name, as) (_, bs) = (name,) <$> sequence (zipWith joinKind as bs)
