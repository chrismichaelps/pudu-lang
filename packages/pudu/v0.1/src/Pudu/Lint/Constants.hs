{-| @Lint.Constants — lint codes and secret-name tables -}
module Pudu.Lint.Constants
  ( redundantBooleanComparison
  , secretLiteral
  , blanketUnsafe
  , secretWords
  , secretKeyQualifiers
  , secretMinimumLength
  ) where

import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)

{-| Comparison with a Boolean literal. -}
redundantBooleanComparison :: Text
redundantBooleanComparison = "W7101"

{-| Secret-named binding initialized with a string literal. -}
secretLiteral :: Text
secretLiteral = "W7102"

{-| `unsafe` block or function without a capability list. -}
blanketUnsafe :: Text
blanketUnsafe = "W7103"

{-| Final name words of a secret binding. -}
secretWords :: Set Text
secretWords = Set.fromList ["secret", "password", "passwd", "passphrase", "token", "credential", "credentials"]

{-| Words before a final `key` that mark a secret key. -}
secretKeyQualifiers :: Set Text
secretKeyQualifiers = Set.fromList ["api", "private", "access", "secret", "signing", "encryption", "client"]

{-| Minimum literal length for W7102. -}
secretMinimumLength :: Int
secretMinimumLength = 8
