{-| @Source.Text.Module — preserves stable source locations -}
module Pudu.Source
  ( typeArgumentsKey
  , Offset
  , Position (..)
  , Source
  , SourceName (..)
  , Span
  , mergeSpans
  , spanCovers
  , advanceOffset
  , authoredSpan
  , emptySpan
  , enclosingSpan
  , generatedSpan
  , newSource
  , mkSpan
  , offsetFromInt
  , offsetPosition
  , sourceLength
  , sameSource
  , sameSpanSource
  , sourceDigest
  , sourceName
  , sourceText
  , spanEnd
  , spanOrigin
  , withOrigin
  , spanSource
  , spanStart
  , unOffset
  , zeroWidthSpan
  , zeroOffset
  ) where

import Data.Data (Constr, Data (..), DataType, Fixity (Prefix), mkConstr, mkDataType)
import Crypto.Hash (Blake2b_256, Digest, hash)
import qualified Data.ByteArray as ByteArray
import Data.ByteString (ByteString)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding
import Data.Unique (Unique, newUnique)

{-| @Source.Text.Identity — names one immutable source -}
newtype SourceName = SourceName {unSourceName :: Text}
  deriving stock (Eq, Ord, Show)

{-| @Source.Text.Offset — indexes Unicode scalar positions -}
newtype Offset = Offset {unOffset :: Int}
  deriving stock (Eq, Ord, Show)

{-| @Source.Text.Identity — distinguishes every ingestion snapshot -}
data SourceIdentity = SourceIdentity
  { identityUnique :: !Unique
  , identityName :: !SourceName
  }

instance Eq SourceIdentity where
  left == right = identityUnique left == identityUnique right

{-| Sources order by the identity they were given, which is stable within a run
    and means nothing beyond that. It exists so values carrying a span can be
    ordered at all, not because one source precedes another. -}
instance Ord SourceIdentity where
  compare left right = compare (identityUnique left) (identityUnique right)

{-| @Source.Text.Value — pairs an immutable snapshot with cached bounds -}
data Source = Source
  { sourceIdentity :: !SourceIdentity
  , sourceTextValue :: !Text
  , sourceScalarLength :: !Int
  {-| Where each line begins, so a position can be found without counting.

      Finding a line by counting from the start of the text costs what it
      skips, and everything that reports a position asks per token rather than
      once: formatting a file asked for every token it had, which made laying
      out a file cost the square of its size. This is built once, in the pass
      that already reads the text. -}
  , sourceLineStarts :: !(Map Int Int)
  {-| The text's content digest, formed at most once and only when something
      keys work by this text, as a cache of compiled products does. -}
  , sourceDigestValue :: ~ByteString
  }

{-| @Source.Text.Span — identifies a half-open range in one snapshot -}
data Span = Span
  { spanIdentity :: !SourceIdentity
  , spanStart :: !Offset
  , spanEnd :: !Offset
  , spanOriginValue :: !(Maybe SpanOrigin)
  }

{-| The authored text a span covers, without any generated identity. A
    generated span's offsets are already its authored anchor's. -}
authoredSpan :: Span -> Span
authoredSpan value = value{spanOriginValue = Nothing}

{-| Generated identity holds authored anchors, never a recursive span chain. -}
data SpanOrigin = SpanOrigin
  !SourceIdentity !Offset !Offset !SourceIdentity !Offset !Offset !Int
  deriving stock (Eq, Ord)

{-| Opaque to generic traversal: a span locates code but is not part of it,
    so a query over a program stops here and nothing is built from one. -}
instance Data Span where
  gfoldl _ done span' = done span'
  gunfold _ _ _ = errorWithoutStackTrace "Pudu.Source.Span: a span is never built generically"
  toConstr _ = spanConstructor
  dataTypeOf _ = spanType

spanType :: DataType
spanType = mkDataType "Pudu.Source.Span" [spanConstructor]

spanConstructor :: Constr
spanConstructor = mkConstr spanType "Span" [] Prefix

instance Eq Span where
  left == right =
    spanIdentity left == spanIdentity right
      && spanStart left == spanStart right
      && spanEnd left == spanEnd right
      && spanOriginValue left == spanOriginValue right

{-| Spans order by where they start and then by where they end, within one
    source. Across two sources the order is by identity and means nothing beyond
    being stable — which is all an ordering on spans is ever asked for, since
    comparing positions in different files is not a question with an answer. -}
instance Ord Span where
  compare left right =
    compare (spanIdentity left) (spanIdentity right)
      <> compare (spanStart left) (spanStart right)
      <> compare (spanEnd left) (spanEnd right)
      <> compare (spanOriginValue left) (spanOriginValue right)

instance Show Source where
  show source =
    "Source {sourceName = "
      <> show (sourceName source)
      <> ", sourceLength = "
      <> show (sourceLength source)
      <> "}"

instance Show Span where
  show value =
    "Span {spanSource = "
      <> show (spanSource value)
      <> ", spanStart = "
      <> show (spanStart value)
      <> ", spanEnd = "
      <> show (spanEnd value)
      <> "}"

{-| @Source.Text.Position — renders one-based user coordinates -}
data Position = Position
  { positionLine :: !Int
  , positionColumn :: !Int
  }
  deriving stock (Eq, Ord, Show)

newSource :: SourceName -> Text -> IO Source
newSource name textValue = do
  unique <- newUnique
  pure
    Source
      { sourceIdentity = SourceIdentity{identityUnique = unique, identityName = name}
      , sourceTextValue = textValue
      , sourceScalarLength = Text.length textValue
      , sourceLineStarts = lineStartsOf textValue
      , sourceDigestValue =
          ByteArray.convert (hash (Encoding.encodeUtf8 textValue) :: Digest Blake2b_256)
      }

{-| Whether two values are the same ingestion of a text, which two readings of
    one file with the same name and contents are not. -}
sameSource :: Source -> Source -> Bool
sameSource left right = sourceIdentity left == sourceIdentity right

sameSpanSource :: Span -> Span -> Bool
sameSpanSource left right = spanIdentity left == spanIdentity right

generatedSpan :: Int -> Span -> Span -> Span
generatedSpan ordinal definition request = definition
  { spanOriginValue = Just (SpanOrigin
      (spanIdentity definition) (spanStart definition) (spanEnd definition)
      (spanIdentity request) (spanStart request) (spanEnd request) ordinal)
  }

{-| A span given the origin another span had: what a stored tree needs to read
    one back exactly, whatever the span itself covers. -}
withOrigin :: (Span, Span, Int) -> Span -> Span
withOrigin (definition, request, ordinal) value =
  value{spanOriginValue = spanOriginValue (generatedSpan ordinal definition request)}

spanOrigin :: Span -> Maybe (Span, Span, Int)
spanOrigin value = case spanOriginValue value of
  Nothing -> Nothing
  Just (SpanOrigin owner first past requester from to ordinal) ->
    Just (Span owner first past Nothing, Span requester from to Nothing, ordinal)

sourceDigest :: Source -> ByteString
sourceDigest = sourceDigestValue

sourceName :: Source -> SourceName
sourceName = identityName . sourceIdentity

sourceText :: Source -> Text
sourceText = sourceTextValue

emptySpan :: Source -> Span
emptySpan Source{sourceIdentity} =
  Span{spanIdentity = sourceIdentity, spanStart = zeroOffset, spanEnd = zeroOffset, spanOriginValue = Nothing}

zeroOffset :: Offset
zeroOffset = Offset 0

offsetFromInt :: Int -> Maybe Offset
offsetFromInt value
  | value < 0 = Nothing
  | otherwise = Just (Offset value)

advanceOffset :: Int -> Offset -> Maybe Offset
advanceOffset amount (Offset value)
  | amount < 0 = Nothing
  | value > maxBound - amount = Nothing
  | otherwise = Just (Offset (value + amount))

mkSpan :: Source -> Offset -> Offset -> Maybe Span
mkSpan Source{sourceIdentity, sourceScalarLength} start@(Offset startValue) end@(Offset endValue)
  | startValue < 0 = Nothing
  | endValue < startValue = Nothing
  | endValue > sourceScalarLength = Nothing
  | otherwise = Just Span{spanIdentity = sourceIdentity, spanStart = start, spanEnd = end, spanOriginValue = Nothing}

zeroWidthSpan :: Source -> Offset -> Maybe Span
zeroWidthSpan source offset = mkSpan source offset offset

{-| The span grown by one scalar on each side: the delimiter pair around an
    authored span. Nothing at a source's start or for a generated span, whose
    origin offsets would no longer agree. -}
enclosingSpan :: Span -> Maybe Span
enclosingSpan spanValue@Span{spanStart = Offset start, spanEnd = Offset end, spanOriginValue = origin}
  | start < 1 = Nothing
  | Just _ <- origin = Nothing
  | otherwise = Just spanValue{spanStart = Offset (start - 1), spanEnd = Offset (end + 1)}

{-| Whether one span lies within another of the same text. -}
spanCovers :: Span -> Span -> Bool
spanCovers outer inner =
  spanIdentity outer == spanIdentity inner && spanStart outer <= spanStart inner && spanEnd inner <= spanEnd outer

mergeSpans :: Span -> Span -> Maybe Span
mergeSpans left right
  | spanIdentity left /= spanIdentity right = Nothing
  | otherwise =
      Just
        Span
          { spanIdentity = spanIdentity left
          , spanStart = min (spanStart left) (spanStart right)
          , spanEnd = max (spanEnd left) (spanEnd right)
          , spanOriginValue = if spanOriginValue left == spanOriginValue right
              then spanOriginValue left else Nothing
          }

offsetPosition :: Source -> Offset -> Maybe Position
spanSource :: Span -> SourceName
spanSource = identityName . spanIdentity

offsetPosition Source{sourceLineStarts, sourceScalarLength} (Offset requested)
  | requested < 0 = Nothing
  | requested > sourceScalarLength = Nothing
  | otherwise = case Map.lookupLE requested sourceLineStarts of
      Nothing -> Just (Position 1 (requested + 1))
      Just (start, line) -> Just (Position line (requested - start + 1))

{-| Every offset at which a column returns to one, and the line it begins.

    Read straight off the same rule a count would follow, so the answers agree
    with what counting gave: a carriage return begins a line, a newline after
    one continues it rather than beginning another, and a newline on its own
    begins one. A carriage-return-newline pair therefore records twice — once
    after each half — because a position between them is column one as surely
    as the position after them is. -}
lineStartsOf :: Text -> Map Int Int
lineStartsOf textValue = Map.fromDistinctAscList ((0, 1) : walk 0 1 False textValue)
 where
  {-| Jumps from one line break to the next, so the work is one step per line
      rather than a step, and an allocation, per character. -}
  walk index line afterCarriageReturn rest =
    let (plain, remaining) = Text.break isLineBreak rest
        reached = index + Text.length plain
        pairedNewline = afterCarriageReturn && Text.null plain
     in case Text.uncons remaining of
          Nothing -> []
          Just ('\r', more) ->
            let after = reached + 1
             in (after, line + 1) : walk after (line + 1) True more
          Just (_, more)
            | pairedNewline ->
                let after = reached + 1
                 in (after, line) : walk after line False more
            | otherwise ->
                let after = reached + 1
                 in (after, line + 1) : walk after (line + 1) False more
  isLineBreak character = character == '\n' || character == '\r'

sourceLength :: Source -> Offset
sourceLength = Offset . sourceScalarLength

{-| Where a type application's written arguments are recorded: its own span
    with the ends exchanged, which covers no offset, so no reader pointing at
    the source ever finds it. -}
typeArgumentsKey :: Span -> Span
typeArgumentsKey at = at{spanStart = spanEnd at, spanEnd = spanStart at}
