{-| @Lint.Security — syntax-tree security rules W7102, W7103 -}
module Pudu.Lint.Security
  ( Concern (..)
  , declarationConcern
  , expressionConcern
  , functionConcern
  , nameWords
  ) where

import Data.Char (isLower, isUpper)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Declaration (..), Expression (..), Function (..), Literal (..))
import Pudu.Lint.Constants
  ( blanketUnsafe
  , secretKeyQualifiers
  , secretLiteral
  , secretMinimumLength
  , secretWords
  )
import Pudu.Source (Span)

{-| Rule finding before conversion to a lint diagnostic. -}
data Concern = Concern
  { concernCode :: !Text
  , concernRule :: !Text
  , concernSpan :: !Span
  , concernMessage :: !Text
  , concernHelp :: !Text
  }
  deriving stock (Eq, Show)

{-| W7102 for a secret-named binding initialized with a string literal. -}
declarationConcern :: Located Declaration -> Maybe Concern
declarationConcern (Located _ declaration) = case declaration of
  BindingDeclaration _ _ (Located at name) _ (Located _ (LiteralExpression (StringValue value))) _
    | secretName name && Text.length value >= secretMinimumLength ->
        Just (Concern secretLiteral "secret-literal" at (name <> " holds a secret written in the source")
          "read it at run time with Std.Env or a secret store, and keep the value out of version control")
  _ -> Nothing

{-| W7103 for an `unsafe` block without a capability list. -}
expressionConcern :: Located Expression -> Maybe Concern
expressionConcern (Located at expression) = case expression of
  UnsafeExpression [] _ ->
    Just (Concern blanketUnsafe "blanket-unsafe" at "unsafe without a capability list grants raw, foreign, unchecked and null"
      "name only the capabilities the block needs, like unsafe(foreign) { ... }")
  _ -> Nothing

{-| W7103 for an `unsafe fn` without a capability list. -}
functionConcern :: Function -> Maybe Concern
functionConcern function = case functionUnsafe function of
  Just [] ->
    let Located at name = functionName function
     in Just (Concern blanketUnsafe "blanket-unsafe" at ("unsafe fn " <> name <> " requires every capability: raw, foreign, unchecked and null")
          "name only the capabilities it requires, like unsafe(foreign) fn")
  _ -> Nothing

secretName :: Text -> Bool
secretName name = case reverse (nameWords name) of
  final : rest
    | Set.member final secretWords -> True
    | final == "key", qualifier : _ <- rest -> Set.member qualifier secretKeyQualifiers
    | final == "apikey" -> True
  _ -> False

{-| Lower-case words of a snake, screaming snake or camel case name. -}
nameWords :: Text -> [Text]
nameWords = concatMap camel . filter (not . Text.null) . Text.splitOn "_"
 where
  camel part
    | Text.all (\c -> not (isLower c)) part = [Text.toLower part]
    | otherwise = map Text.toLower (Text.groupBy (\_ next -> not (isUpper next)) part)
