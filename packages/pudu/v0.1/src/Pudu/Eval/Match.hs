{-| @Eval.Match.Module — matches values against patterns -}
module Pudu.Eval.Match
  ( integerLiteralValue
  , literalValue
  , matchPattern
  ) where

import Data.Foldable (toList)
import qualified Data.Sequence as Seq
import Data.List.NonEmpty (NonEmpty (..))
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Eval.Value (Value (..), intOf)
import Pudu.DecimalLiteral (decimalFromInteger, parseDecimalLiteral)
import Pudu.FloatLiteral
  ( FloatWidth (Float64Width), ParsedFloat (..), parseFloatLiteral )
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import qualified Pudu.Frontend.Syntax.Tree as Tree
import Pudu.Frontend.Syntax.Tree (ArrayRest (..), FieldPattern (..), Pattern (..))
import Pudu.IntegerLiteral
  ( IntegerKind (..)
  , IntegerSuffix (..)
  , ParsedInteger (..)
  , defaultIntegerKind
  , integerKindOf
  , parseIntegerLiteral
  )

{-| Pattern matching is total: it either produces the bindings the pattern
    introduces or reports that the pattern did not apply. -}
matchPattern :: Located Pattern -> Value -> Maybe [(Text, Value)]
matchPattern (Located _ pattern') value = case pattern' of
  WildcardPattern -> Just []
  BindingPattern name -> Just [(locatedValue name, value)]
  LiteralPattern literal -> if sameValue (literalValue literal) value then Just [] else Nothing
  RangePattern lower inclusive upper -> matchRange (literalValue lower) inclusive (literalValue upper) value
  TuplePattern [] -> case value of
    UnitValue -> Just []
    TupleValue [] -> Just []
    _ -> Nothing
  TuplePattern members -> case value of
    TupleValue values | length values == length members ->
      concat <$> sequence (zipWith matchPattern members values)
    _ -> Nothing
  {-| A sequence pattern reads its named elements from the front and from the
      back, and the rest is what lies between them.

      The length is checked before anything is read: without a rest the value
      must have exactly as many elements as the pattern names, and with one it
      must have at least that many. Both are one comparison, so a pattern that
      does not apply fails before a single element is matched. -}
  ArrayPattern prefix rest suffix -> case sequenceElements value of
    Nothing -> Nothing
    Just elements
      | rest == Nothing, length elements /= named -> Nothing
      | rest /= Nothing, length elements < named -> Nothing
      | otherwise ->
          let (front, remaining) = splitAt (length prefix) elements
              (middle, back) = splitAt (length remaining - length suffix) remaining
           in concat
                <$> sequence
                  ( zipWith matchPattern prefix front
                      <> restBinding rest middle
                      <> zipWith matchPattern suffix back
                  )
     where
      named = length prefix + length suffix
  ConstructorPattern (ModuleName segments) arguments -> case value of
    SumValue owner name payload
      | constructorMatches segments owner name && length payload == length arguments ->
          concat <$> sequence (zipWith matchPattern arguments payload)
    _ -> Nothing
  {-| A record pattern that names something must match that name.

      A record type has one shape, so its own pattern could ignore the tag and
      nothing depended on it. A variant that names its payload does not: `Add`
      and `Mul` may declare the same fields, and matching on fields alone let
      the first arm accept the other's value — a program that read
      `case Add{left, right}` and computed a product. -}
  RecordPattern path fields _ -> case value of
    RecordValue name present
      | recordMatches path name -> concat <$> mapM (matchField present) fields
    NamedSumValue owner name present
      | namedRecordMatches path owner name -> concat <$> mapM (matchField present) fields
    _ -> Nothing
  AlternativePattern alternatives -> firstMatch alternatives
  InvalidPattern -> Nothing
 where
  {-| A sequence pattern applies to an array. Not to a tuple: a tuple's members
      may differ, and binding them all at the one element type the pattern
      implies would claim something the tuple does not say — which is what the
      checker tells a reader who tries, so nothing here should quietly allow it
      anyway. -}
  sequenceElements held = case held of
    ArrayValue members -> Just (toList members)
    _ -> Nothing

  {-| Only executable projection creates a dotted single-segment constructor. -}
  constructorMatches segments owner name = case segments of
    symbol :| [] | Text.isInfixOf "." symbol -> symbol == owner <> "." <> name
    _ -> name == lastSegment segments

  namedRecordMatches path owner name = case path of
    Just (ModuleName ("::sum::" :| [wantedOwner, wantedName])) ->
      owner == wantedOwner && name == wantedName
    Just (ModuleName (symbol :| [])) | Text.isInfixOf "." symbol -> False
    _ -> maybe True (== name) (patternName path)

  recordMatches path name = case path of
    Just (ModuleName ("::sum::" :| _)) -> False
    Just (ModuleName (symbol :| [])) | Text.isInfixOf "." symbol -> symbol == name
    _ -> maybe True (== snd (Text.breakOnEnd "." name)) (patternName path)

  restBinding rest middle = case rest of
    Nothing -> []
    Just (IgnoredRest _) -> [Just []]
    Just (BoundRest name) ->
      [Just [(locatedValue name, ArrayValue (Seq.fromList middle))]]

  firstMatch alternatives = case alternatives of
    [] -> Nothing
    alternative : rest -> case matchPattern alternative value of
      Just bindings -> Just bindings
      Nothing -> firstMatch rest
  matchField present (Located _ field) =
    let name = locatedValue (fieldPatternName field)
     in case lookup name present of
          Nothing -> Nothing
          Just fieldValue -> case fieldPatternValue field of
            Nothing -> Just [(name, fieldValue)]
            Just nested -> matchPattern nested fieldValue

{-| The name a record pattern writes before its braces, when it writes one. -}
patternName :: Maybe ModuleName -> Maybe Text
patternName path = case path of
  Nothing -> Nothing
  Just (ModuleName segments) -> Just (lastSegment segments)

{-| Whether a pattern's literal and the value it is matched against are the
    same value.

    An integer carries the width it was given, and two integers of different
    widths holding the same number are the same number. `==` says so — it meets
    the two kinds and compares what they hold — and matching has to say the same
    thing, or a program is told that `a == 7` and that `case 7` does not match
    `a`, about the same two values on adjacent lines.

    Structural equality was what made them disagree: it compares the width tag
    as though it were part of the value, so `7i8` did not match `case 7` and
    fell to the wildcard instead. Everything that is not a number compares
    exactly as it did, and aggregates compare by their parts so a number nested
    inside one is judged the same way as one that is not. -}
sameValue :: Value -> Value -> Bool
sameValue left right = case (left, right) of
  (IntValue _ a, IntValue _ b) -> a == b
  (TupleValue a, TupleValue b) -> sameList a b
  (ArrayValue a, ArrayValue b) -> sameList (toList a) (toList b)
  (SumValue leftOwner leftName a, SumValue rightOwner rightName b) ->
    leftOwner == rightOwner && leftName == rightName && sameList a b
  (NamedSumValue leftOwner leftName a, NamedSumValue rightOwner rightName b) ->
    leftOwner == rightOwner && leftName == rightName
      && map fst a == map fst b
      && sameList (map snd a) (map snd b)
  (RecordValue leftName a, RecordValue rightName b) ->
    leftName == rightName
      && map fst a == map fst b
      && sameList (map snd a) (map snd b)
  _ -> left == right
 where
  sameList a b = length a == length b && and (zipWith sameValue a b)

lastSegment :: NonEmpty Text -> Text
lastSegment (first :| rest) = last (first : rest)

matchRange :: Value -> Bool -> Value -> Value -> Maybe [(Text, Value)]
matchRange lower inclusive upper value =
  case (lower, upper, value) of
    (IntValue _ low, IntValue _ high, IntValue _ actual) -> check inclusive low high actual
    (CharValue low, CharValue high, CharValue actual) -> check inclusive low high actual
    (FloatValue lowWidth low, FloatValue highWidth high, FloatValue actualWidth actual)
      | lowWidth == highWidth && highWidth == actualWidth ->
          check inclusive low high actual
    _ -> Nothing

check :: Ord a => Bool -> a -> a -> a -> Maybe [(Text, Value)]
check inclusive low high actual
  | actual >= low && (if inclusive then actual <= high else actual < high) = Just []
  | otherwise = Nothing

{-| The kind a literal's suffix names. -}
kindOfSuffix :: Maybe IntegerSuffix -> IntegerKind
kindOfSuffix suffix = case suffix of
  Just (SignedSuffix width) -> SignedKind width
  Just (UnsignedSuffix width) -> UnsignedKind width
  Nothing -> defaultIntegerKind

{-| A literal built as the kind the checker settled on, when it settled on one.

    The suffix still wins where there is one, because it said the kind outright.
    Where there is neither a suffix nor an answer, the platform integer is the
    default the checker itself would have chosen. -}
integerLiteralValue :: Maybe Text -> Tree.Literal -> Value
integerLiteralValue selected literal = case (selected, literalValue literal) of
  (Just name, IntValue kind number)
    | kind == defaultIntegerKind
    , Just chosen <- integerKindOf name ->
        IntValue chosen number
  (_, value) -> value

literalValue :: Tree.Literal -> Value
literalValue literal = case literal of
  {-| A literal's suffix selects its kind. Without one it is a platform `Int`,
      which is what the checker defaults an unconstrained literal to. -}
  Tree.IntegerValue text -> case parseIntegerLiteral text of
    Just ParsedInteger{parsedIntegerValue, parsedIntegerSuffix} ->
      IntValue (kindOfSuffix parsedIntegerSuffix) parsedIntegerValue
    Nothing -> intOf 0
  Tree.ResolvedInteger kind number -> IntValue kind number
  Tree.FloatValue text -> case parseFloatLiteral text of
    Just ParsedFloat{parsedFloatValue, parsedFloatWidth} ->
      FloatValue parsedFloatWidth parsedFloatValue
    Nothing -> FloatValue Float64Width 0
  Tree.DecimalValue text -> case parseDecimalLiteral text of
    Just number -> DecimalValue number
    Nothing -> DecimalValue (decimalFromInteger 0)
  Tree.StringValue text -> StrValue text
  Tree.CharValue character -> CharValue character
  Tree.BoolValue flag -> BoolValue flag
  Tree.NullValue -> NullValue
