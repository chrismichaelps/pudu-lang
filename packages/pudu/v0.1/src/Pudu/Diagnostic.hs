{-| @Diagnostic.Compiler.Module — stabilizes actionable compiler failures -}
module Pudu.Diagnostic
  ( Call (..)
  , Diagnostic
  , DiagnosticCode
  , Related (..)
  , Severity (..)
  , diagnostic
  , diagnosticCalls
  , diagnosticCode
  , diagnosticCodeText
  , diagnosticHelp
  , diagnosticMessage
  , diagnosticRelated
  , diagnosticSeverity
  , diagnosticSpan
  , hasErrors
  , mkDiagnosticCode
  , sortDiagnostics
  , withCall
  , withHelp
  , withRelated
  , withSpan
  ) where

import Data.Foldable (toList)
import Data.List (sortOn)
import qualified Data.List.NonEmpty as NonEmpty
import Data.Sequence (Seq, (|>))
import qualified Data.Sequence as Seq
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Source (Offset, SourceName, Span, spanEnd, spanOrigin, spanSource, spanStart)

{-| @Diagnostic.Compiler.Code — preserves stable failure identity -}
newtype DiagnosticCode = DiagnosticCode {unDiagnosticCode :: Text}
  deriving stock (Eq, Ord, Show)

{-| @Diagnostic.Compiler.Severity — classifies compiler outcome impact -}
data Severity = Error | Warning | Note
  deriving stock (Eq, Ord, Show, Enum, Bounded)

{-| @Diagnostic.Compiler.Related — links explanatory source context -}
data Related = Related
  { relatedSpan :: !Span
  , relatedMessage :: !Text
  }
  deriving stock (Eq, Show)

{-| A call a run-time failure passed through: the function called, and where
    from. -}
data Call = Call
  { callName :: !Text
  , callSite :: !(Maybe Span)
  }
  deriving stock (Eq, Show)

{-| The calls a failure passed through, innermost first. A recursion that never
    ends is a failure like any other, so only its two ends are kept. -}
data Calls = Calls
  { innermostCalls :: !(Seq Call)
  , omittedCalls :: !Int
  , outermostCalls :: !(Seq Call)
  }
  deriving stock (Eq, Show)

{-| @Diagnostic.Compiler.Value — carries structured actionable feedback -}
data Diagnostic = Diagnostic
  { codeValue :: !DiagnosticCode
  , severityValue :: !Severity
  , spanValue :: !Span
  , messageValue :: !Text
  , helpValue :: !(Maybe Text)
  , relatedValues :: !(Seq Related)
  , callValues :: !Calls
  }
  deriving stock (Eq, Show)

mkDiagnosticCode :: Text -> Maybe DiagnosticCode
mkDiagnosticCode code =
  case Text.unpack code of
    [family, group, first, second, third]
      | family `elem` ['E', 'W']
      , group >= '0'
      , group <= '7'
      , all isAsciiDigit [first, second, third] -> Just (DiagnosticCode code)
    _ -> Nothing

diagnosticCodeText :: DiagnosticCode -> Text
diagnosticCodeText = unDiagnosticCode

diagnostic :: DiagnosticCode -> Severity -> Span -> Text -> Maybe Diagnostic
diagnostic code severity spanValue message =
  if supportsSeverity code severity
    then
      Just
        Diagnostic
          { codeValue = code
          , severityValue = severity
          , spanValue
          , messageValue = nonEmptyMessage code message
          , helpValue = Nothing
          , relatedValues = case spanOrigin spanValue of
              Nothing -> Seq.empty
              Just (definition, request, _) -> Seq.fromList
                [Related definition "derive definition", Related request "derive requested here"]
          , callValues = Calls Seq.empty 0 Seq.empty
          }
    else Nothing

diagnosticCode :: Diagnostic -> DiagnosticCode
diagnosticCode = codeValue

diagnosticSeverity :: Diagnostic -> Severity
diagnosticSeverity = severityValue

diagnosticSpan :: Diagnostic -> Span
diagnosticSpan = spanValue

diagnosticMessage :: Diagnostic -> Text
diagnosticMessage = messageValue

diagnosticHelp :: Diagnostic -> Maybe Text
diagnosticHelp = helpValue

diagnosticRelated :: Diagnostic -> [Related]
diagnosticRelated = toList . relatedValues

withHelp :: Text -> Diagnostic -> Diagnostic
withHelp helpText value = value{helpValue = Just helpText}

{-| The same report at another place. -}
withSpan :: Span -> Diagnostic -> Diagnostic
withSpan place value = value{spanValue = place}

withRelated :: Related -> Diagnostic -> Diagnostic
withRelated related value =
  value{relatedValues = relatedValues value |> related}

{-| Add the call the failure has just passed out of. -}
withCall :: Call -> Diagnostic -> Diagnostic
withCall call value = value{callValues = added (callValues value)}
 where
  added held
    | Seq.length (innermostCalls held) < innermostKept = held{innermostCalls = innermostCalls held |> call}
    | Seq.length (outermostCalls held) < outermostKept = held{outermostCalls = outermostCalls held |> call}
    | otherwise = held{omittedCalls = omittedCalls held + 1, outermostCalls = Seq.drop 1 (outermostCalls held) |> call}

{-| The innermost calls, how many are left out after them, and the outermost
    ones, all innermost first. -}
diagnosticCalls :: Diagnostic -> ([Call], Int, [Call])
diagnosticCalls value = (toList (innermostCalls held), omittedCalls held, toList (outermostCalls held))
 where
  held = callValues value

innermostKept, outermostKept :: Int
innermostKept = 24
outermostKept = 8

{-| Diagnostics in source order. One reported twice, as for a name that is both
    read and written where it stands once, is given once. -}
sortDiagnostics :: [Diagnostic] -> [Diagnostic]
sortDiagnostics =
  map NonEmpty.head . NonEmpty.group . sortOn
    ( \value ->
        ( spanSource (diagnosticSpan value)
        , spanStart (diagnosticSpan value)
        , spanEnd (diagnosticSpan value)
        , diagnosticSeverity value
        , diagnosticCode value
        , diagnosticMessage value
        , diagnosticHelp value
        , relatedKeys (diagnosticRelated value)
        )
    )

hasErrors :: [Diagnostic] -> Bool
hasErrors = any ((== Error) . diagnosticSeverity)

nonEmptyMessage :: DiagnosticCode -> Text -> Text
nonEmptyMessage (DiagnosticCode code) message
  | Text.null message = "compiler diagnostic " <> code
  | otherwise = message

supportsSeverity :: DiagnosticCode -> Severity -> Bool
supportsSeverity (DiagnosticCode code) severity =
  case (Text.uncons code, severity) of
    (Just ('E', _), Error) -> True
    (Just ('W', _), Warning) -> True
    (Just (family, _), Note) -> family == 'E' || family == 'W'
    _ -> False

isAsciiDigit :: Char -> Bool
isAsciiDigit value = value >= '0' && value <= '9'

relatedKeys :: [Related] -> [(SourceName, Offset, Offset, Text)]
relatedKeys = map relatedKey

relatedKey :: Related -> (SourceName, Offset, Offset, Text)
relatedKey Related{relatedSpan, relatedMessage} =
  (spanSource relatedSpan, spanStart relatedSpan, spanEnd relatedSpan, relatedMessage)
