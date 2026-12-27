{-| @Type.FieldLiteral — the value an attribute's literal gives a field

    One reading, shared by the checker, which refuses a literal that cannot
    fit, and by derive expansion, which writes the value into the generated
    code. A literal neither can settle is left to the derive's own reader. -}
module Pudu.Type.FieldLiteral
  ( FieldValue (..)
  , Reading (..)
  , readFieldLiteral
  ) where

import Data.Char (isDigit)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Read as Read
import Pudu.Frontend.Syntax.Tree (Literal (..))
import Pudu.IntegerLiteral
  ( ParsedInteger (..), fitsIntegerType, integerSuffixType, parseIntegerLiteral, targetPointerWidth )
import Pudu.Type.Value (NominalId (..), Type (..))

{-| A value written in generated code. -}
data FieldValue
  = Plain !Literal
  | Negative !Literal
  | Present !FieldValue
  | Absent
  deriving stock (Eq, Show)

data Reading
  = Denotes !FieldValue
  {-| Only the field's own reader can tell. -}
  | Undecided
  {-| No reader gives the field this value. -}
  | Unfit
  deriving stock (Eq, Show)

readFieldLiteral :: Type -> Literal -> Reading
readFieldLiteral field literal = case field of
  NominalType (NominalId Nothing "Option") [held] -> optional held literal
  NominalType (NominalId Nothing name) []
    | Just reader <- lookup name scalars -> reader literal
    | Just _ <- fitsInteger name 0 -> integer name literal
  NominalType (NominalId Nothing name) [_] | name `elem` collections -> textOnly literal
  NominalType (NominalId Nothing "Map") [_, _] -> textOnly literal
  _ -> Undecided

scalars :: [(Text, Literal -> Reading)]
scalars =
  [ ("Str", text)
  , ("Bool", bool)
  , ("Char", char)
  , ("Float64", floating)
  , ("Float32", floating)
  , ("Decimal", decimal)
  ]

collections :: [Text]
collections = ["Array", "Set"]

fitsInteger :: Text -> Integer -> Maybe Bool
fitsInteger = fitsIntegerType targetPointerWidth

optional :: Type -> Literal -> Reading
optional held literal = case literal of
  NullValue -> Denotes Absent
  StringValue written | bare written == "null" -> Denotes Absent
  _ -> case readFieldLiteral held literal of
    Denotes value -> Denotes (Present value)
    other -> other

{-| A quoted text is also a text in another notation, so its reader decides. -}
text :: Literal -> Reading
text literal = case literal of
  StringValue written
    | "\"" `Text.isPrefixOf` bare written -> Undecided
    | otherwise -> Denotes (Plain literal)
  _ -> Unfit

bool :: Literal -> Reading
bool literal = case literal of
  BoolValue _ -> Denotes (Plain literal)
  StringValue written -> case bare written of
    "true" -> Denotes (Plain (BoolValue True))
    "false" -> Denotes (Plain (BoolValue False))
    _ -> Unfit
  _ -> Unfit

char :: Literal -> Reading
char literal = case literal of
  CharValue _ -> Denotes (Plain literal)
  StringValue _ -> Undecided
  _ -> Unfit

integer :: Text -> Literal -> Reading
integer name literal = case literal of
  IntegerValue written | Just parsed <- parseIntegerLiteral written ->
    if maybe True ((== name) . integerSuffixType) (parsedIntegerSuffix parsed)
      then fitting (parsedIntegerValue parsed) else Unfit
  ResolvedInteger _ value -> fitting value
  StringValue written -> case number written of
    Whole value -> fitting value
    Exponent -> Undecided
    _ -> Unfit
  _ -> Unfit
 where
  fitting value
    | fitsInteger name value /= Just True = Unfit
    | value < 0 = Denotes (Negative (whole (negate value)))
    | otherwise = Denotes (Plain (whole value))
  whole = IntegerValue . Text.pack . show

floating :: Literal -> Reading
floating literal = case literal of
  FloatValue _ -> Denotes (Plain literal)
  IntegerValue written | Just parsed <- parseIntegerLiteral written, Nothing <- parsedIntegerSuffix parsed ->
    Denotes (Plain (FloatValue (Text.pack (show (parsedIntegerValue parsed)) <> ".0")))
  StringValue written | number written /= NotNumber -> Undecided
  _ -> Unfit

decimal :: Literal -> Reading
decimal literal = case literal of
  DecimalValue _ -> Denotes (Plain literal)
  IntegerValue _ -> Undecided
  FloatValue _ -> Undecided
  StringValue written | number written /= NotNumber -> Undecided
  _ -> Unfit

textOnly :: Literal -> Reading
textOnly literal = case literal of
  StringValue _ -> Undecided
  _ -> Unfit

data Number
  = Whole !Integer
  | Fraction
  {-| Left unread, since an exponent may name a number of any size. -}
  | Exponent
  | NotNumber
  deriving stock (Eq)

{-| A number written `-?digits(.digits)?`, without a leading zero. -}
number :: Text -> Number
number written
  | Text.null digits || leadingZero = NotNumber
  | otherwise = case Text.uncons rest of
      Nothing -> Whole (signed magnitude)
      Just ('.', fraction)
        | (decimals, ending) <- Text.span isDigit fraction, not (Text.null decimals) ->
            if Text.null ending then Fraction else exponent' ending
      _ -> exponent' rest
 where
  (negative, unsigned) = maybe (False, source) ((,) True) (Text.stripPrefix "-" source)
  source = bare written
  (digits, rest) = Text.span isDigit unsigned
  leadingZero = Text.length digits > 1 && "0" `Text.isPrefixOf` digits
  exponent' ending = if Text.take 1 (Text.toLower ending) == "e" then Exponent else NotNumber
  signed value = if negative then negate value else value
  magnitude = either (const 0) fst (Read.decimal digits)

{-| A text without the blanks around it. -}
bare :: Text -> Text
bare = Text.dropAround (`elem` (" \t\r\n" :: String))
