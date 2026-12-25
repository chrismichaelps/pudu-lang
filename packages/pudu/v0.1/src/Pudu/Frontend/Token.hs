{-| @Source.Token.Module — classifies lossless lexical units -}
module Pudu.Frontend.Token
  ( Keyword (..)
  , SymbolKind (..)
  , Token (..)
  , TokenKind (..)
  , TemplatePart (..)
  , Trivia (..)
  , TriviaKind (..)
  , compoundOperators
  , keywordFromText
  , keywordText
  , symbolFromText
  , symbolText
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Pudu.Source (Span)

{-| @Source.Token.Keyword — enumerates reserved language words -}
data Keyword
  = KwModule
  | KwImport
  | KwExport
  | KwAs
  | KwLet
  | KwVar
  | KwConst
  | KwMut
  | KwFn
  | KwAsync
  | KwReturn
  | KwIf
  | KwElse
  | KwMatch
  | KwCase
  | KwFor
  | KwIn
  | KwWhile
  | KwLoop
  | KwBreak
  | KwContinue
  | KwType
  | KwEnum
  | KwStruct
  | KwTrait
  | KwImpl
  | KwWhere
  | KwAwait
  | KwTask
  | KwSpawn
  | KwComptime
  | KwMacro
  | KwTrue
  | KwFalse
  | KwNull
  | KwUnsafe
  | KwWith
  | KwScope
  | KwDynamic
  deriving stock (Eq, Ord, Show, Enum, Bounded)

{-| @Source.Token.Symbol — enumerates admitted punctuation and operators -}
data SymbolKind
  = SymLeftParen
  | SymRightParen
  | SymLeftBracket
  | SymRightBracket
  | SymLeftBrace
  | SymRightBrace
  | SymHash
  | SymComma
  | SymDot
  | SymColon
  | SymPipe
  | SymAssign
  | SymFatArrow
  | SymThinArrow
  | SymQuestion
  | SymBang
  | SymMinus
  | SymAmpersand
  | SymStar
  | SymSlash
  | SymPercent
  | SymPlus
  | SymWrapMultiply
  | SymSaturatingMultiply
  | SymWrapAdd
  | SymWrapSubtract
  | SymSaturatingAdd
  | SymSaturatingSubtract
  | SymRangeExclusive
  | SymRangeInclusive
  | SymLeftShift
  | SymRightShift
  | SymCaret
  | SymTilde
  | SymAt
  | SymLess
  | SymLessEqual
  | SymGreater
  | SymGreaterEqual
  | SymEqual
  | SymNotEqual
  | SymLogicalAnd
  | SymLogicalOr
  | SymAssignAdd
  | SymAssignSubtract
  | SymAssignMultiply
  | SymAssignDivide
  | SymAssignRemainder
  | SymAssignBitAnd
  | SymAssignBitOr
  | SymAssignBitXor
  | SymAssignShiftLeft
  | SymAssignShiftRight
  | SymAssignWrapAdd
  | SymAssignWrapSubtract
  | SymAssignWrapMultiply
  | SymAssignSaturatingAdd
  | SymAssignSaturatingSubtract
  | SymAssignSaturatingMultiply
  deriving stock (Eq, Ord, Show, Enum, Bounded)

{-| @Source.Token.Kind — classifies one lexical unit -}
data TokenKind
  = Identifier !Text
  | IntegerLiteral !Text
  | FloatLiteral !Text
  | DecimalLiteral !Text
  | StringLiteral !Text
  | TemplateLiteral ![TemplatePart]
  | CharLiteral !Char
  | Keyword !Keyword
  | Symbol !SymbolKind
  | EndOfFile
  | Invalid !Text
  deriving stock (Eq, Show)

{-| @Source.Token.TemplatePart — one piece of an interpolated string.

    Text is already decoded, as an ordinary string literal's is. A hole carries
    the tokens between its braces, lexed by the same scanner as everything else
    and from the same source, so the expression the parser reads has real spans
    and a diagnostic inside an interpolation points at the interpolation. -}
data TemplatePart
  = TemplateText !Text
  | TemplateHole !Span ![Token]
  deriving stock (Eq, Show)

{-| @Source.Token.TriviaKind — classifies preserved non-semantic text.

    A doc comment is lexed as its own kind rather than recognized later by
    inspecting comment text: documentation is attached to the declaration that
    follows it, and deciding that from a prefix at every consumer would put the
    same rule in several places. -}
data TriviaKind = Whitespace | LineComment | BlockComment | DocComment
  deriving stock (Eq, Ord, Show, Enum, Bounded)

{-| @Source.Token.Trivia — preserves comments and whitespace -}
data Trivia = Trivia
  { triviaKind :: !TriviaKind
  , triviaText :: !Text
  , triviaSpan :: !Span
  }
  deriving stock (Eq, Show)

{-| @Source.Token.Value — locates one lossless lexical unit -}
data Token = Token
  { tokenKind :: !TokenKind
  , tokenLexeme :: !Text
  , tokenSpan :: !Span
  , tokenLeadingTrivia :: ![Trivia]
  }
  deriving stock (Eq, Show)

keywordFromText :: Text -> Maybe Keyword
keywordFromText value = Map.lookup value keywordMappings

keywordText :: Keyword -> Text
keywordText keyword =
  case keyword of
    KwModule -> "module"
    KwImport -> "import"
    KwExport -> "export"
    KwAs -> "as"
    KwLet -> "let"
    KwVar -> "var"
    KwConst -> "const"
    KwMut -> "mut"
    KwFn -> "fn"
    KwAsync -> "async"
    KwReturn -> "return"
    KwIf -> "if"
    KwElse -> "else"
    KwMatch -> "match"
    KwCase -> "case"
    KwFor -> "for"
    KwIn -> "in"
    KwWhile -> "while"
    KwLoop -> "loop"
    KwBreak -> "break"
    KwContinue -> "continue"
    KwType -> "type"
    KwEnum -> "enum"
    KwStruct -> "struct"
    KwTrait -> "trait"
    KwImpl -> "impl"
    KwWhere -> "where"
    KwAwait -> "await"
    KwTask -> "task"
    KwSpawn -> "spawn"
    KwComptime -> "comptime"
    KwMacro -> "macro"
    KwTrue -> "true"
    KwFalse -> "false"
    KwNull -> "null"
    KwUnsafe -> "unsafe"
    KwWith -> "with"
    KwScope -> "scope"
    KwDynamic -> "dynamic"

symbolFromText :: Text -> Maybe SymbolKind
symbolFromText value = Map.lookup value symbolMappings

symbolText :: SymbolKind -> Text
symbolText symbol =
  case symbol of
    SymLeftParen -> "("
    SymRightParen -> ")"
    SymLeftBracket -> "["
    SymRightBracket -> "]"
    SymLeftBrace -> "{"
    SymRightBrace -> "}"
    SymHash -> "#"
    SymComma -> ","
    SymDot -> "."
    SymColon -> ":"
    SymPipe -> "|"
    SymAssign -> "="
    SymFatArrow -> "=>"
    SymThinArrow -> "->"
    SymQuestion -> "?"
    SymBang -> "!"
    SymMinus -> "-"
    SymAmpersand -> "&"
    SymStar -> "*"
    SymSlash -> "/"
    SymPercent -> "%"
    SymPlus -> "+"
    SymWrapMultiply -> "&*"
    SymSaturatingMultiply -> "*|"
    SymWrapAdd -> "&+"
    SymWrapSubtract -> "&-"
    SymSaturatingAdd -> "+|"
    SymSaturatingSubtract -> "-|"
    SymRangeExclusive -> ".."
    SymRangeInclusive -> "..="
    SymLeftShift -> "<<"
    SymRightShift -> ">>"
    SymCaret -> "^"
    SymTilde -> "~"
    SymAt -> "@"
    SymLess -> "<"
    SymLessEqual -> "<="
    SymGreater -> ">"
    SymGreaterEqual -> ">="
    SymEqual -> "=="
    SymNotEqual -> "!="
    SymLogicalAnd -> "&&"
    SymLogicalOr -> "||"
    SymAssignAdd -> "+="
    SymAssignSubtract -> "-="
    SymAssignMultiply -> "*="
    SymAssignDivide -> "/="
    SymAssignRemainder -> "%="
    SymAssignBitAnd -> "&="
    SymAssignBitOr -> "|="
    SymAssignBitXor -> "^="
    SymAssignShiftLeft -> "<<="
    SymAssignShiftRight -> ">>="
    SymAssignWrapAdd -> "&+="
    SymAssignWrapSubtract -> "&-="
    SymAssignWrapMultiply -> "&*="
    SymAssignSaturatingAdd -> "+|="
    SymAssignSaturatingSubtract -> "-|="
    SymAssignSaturatingMultiply -> "*|="

{-| Every identifier the lexer reads and every symbol the parser expects is
    looked up here, so each spelling table is built once and searched by key. -}
keywordMappings :: Map Text Keyword
keywordMappings = Map.fromList [(keywordText keyword, keyword) | keyword <- [minBound .. maxBound]]

symbolMappings :: Map Text SymbolKind
symbolMappings = Map.fromList [(symbolText symbol, symbol) | symbol <- [minBound .. maxBound]]

{-| The operator each compound assignment applies before it assigns. -}
compoundOperators :: Map SymbolKind SymbolKind
compoundOperators = Map.fromList
  [ (SymAssignAdd, SymPlus)
  , (SymAssignSubtract, SymMinus)
  , (SymAssignMultiply, SymStar)
  , (SymAssignDivide, SymSlash)
  , (SymAssignRemainder, SymPercent)
  , (SymAssignBitAnd, SymAmpersand)
  , (SymAssignBitOr, SymPipe)
  , (SymAssignBitXor, SymCaret)
  , (SymAssignShiftLeft, SymLeftShift)
  , (SymAssignShiftRight, SymRightShift)
  , (SymAssignWrapAdd, SymWrapAdd)
  , (SymAssignWrapSubtract, SymWrapSubtract)
  , (SymAssignWrapMultiply, SymWrapMultiply)
  , (SymAssignSaturatingAdd, SymSaturatingAdd)
  , (SymAssignSaturatingSubtract, SymSaturatingSubtract)
  , (SymAssignSaturatingMultiply, SymSaturatingMultiply)
  ]
