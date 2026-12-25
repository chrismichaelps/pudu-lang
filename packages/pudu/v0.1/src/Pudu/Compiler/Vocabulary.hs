{-| @Compiler.Vocabulary.Module — the bare names a module mentions and introduces -}
module Pudu.Compiler.Vocabulary
  ( Words
  , foldWords
  , impliedWords
  , introducedBy
  , wordsOf
  ) where

import Data.Bits (shiftL, shiftR, xor, (.|.))
import qualified Data.ByteString as ByteString
import Data.ByteString (ByteString)
import qualified Data.ByteString.Builder as Builder
import qualified Data.ByteString.Lazy as Lazy
import qualified Data.ByteString.Unsafe as Unsafe
import Data.Char (isAlphaNum, ord)
import qualified Data.IntSet as IntSet
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Cache.Persist (Persist (..))
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( AttributeDeclarationValue (..)
  , Declaration (..)
  , Foreign (..)
  , ForeignFunction (..)
  , Function (..)
  , Module (..)
  , Trait (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , Variant (..)
  , foreignValueNames
  )
import Pudu.Frontend.Token (TemplatePart (..), Token (..), TokenKind (..))

{-| The words of a module's text, as the ascending hashes of each.

    A word is only ever compared with the names another module introduces, and
    two words sharing a hash make a module appear to mention a name it does
    not. That costs a check that was not needed and never skips one that was. -}
newtype Words = Words ByteString
  deriving stock (Eq, Show)

instance Persist Words where
  persist source (Words held) = persist source held
  restore = Words <$> restore

{-| Every identifier the tokens hold, those inside string literals and
    interpolations included: an attribute names a declaration in a string. -}
wordsOf :: [Token] -> Words
wordsOf tokens = Words (Lazy.toStrict (Builder.toLazyByteString (foldMap written (IntSet.toAscList found))))
 where
  found = IntSet.fromList (concatMap ofToken tokens)
  written = Builder.word64LE . fromIntegral
  ofToken token = case tokenKind token of
    Identifier name -> [wordHash name]
    StringLiteral text -> ofText text
    TemplateLiteral parts -> concatMap ofPart parts
    Invalid text -> ofText text
    _ -> []
  ofPart part = case part of
    TemplateText text -> ofText text
    TemplateHole _ held -> concatMap ofToken held
  ofText = map wordHash . filter (not . Text.null) . Text.split (not . wordCharacter)
  wordCharacter character = isAlphaNum character || character == '_'

{-| Visit every hash without building a list of them. -}
foldWords :: (Int -> a -> a) -> a -> Words -> a
foldWords visit start (Words held) = go 0 start
 where
  size = ByteString.length held
  go position accumulated
    | position + wordBytes > size = accumulated
    | otherwise = go (position + wordBytes) $! visit (at position) accumulated
  at position = foldr (step position) 0 [0 .. wordBytes - 1]
  step position offset higher =
    (higher `shiftL` 8) .|. fromIntegral (Unsafe.unsafeIndex held (position + offset))

wordBytes :: Int
wordBytes = 8

{-| Names the checker looks up for a construct that does not spell them:
    `grid[i]` reads `index`, and assigning to it reads `setIndex`. -}
impliedWords :: [Int]
impliedWords = map wordHash ["index", "setIndex"]

{-| The bare names a module gives the whole program, whoever imports it: its
    types and their variants, its traits and their members, its attributes and
    what its foreign blocks bind. Its own name is not one of them: a qualifier
    means a module only where that module is imported. -}
introducedBy :: Module -> [Int]
introducedBy value = map wordHash (concatMap one (moduleDeclarations value))
 where
  one :: Located Declaration -> [Text]
  one (Located _ declaration) = case declaration of
    TypeDeclaration held -> locatedValue (typeName held) : case locatedValue (typeDefinition held) of
      SumDefinition variants -> map (locatedValue . variantName . locatedValue) variants
      _ -> []
    TraitDeclaration held ->
      locatedValue (traitName held) : map (locatedValue . functionName . locatedValue) (traitMembers held)
    AttributeDeclaration held -> [locatedValue (attributeDeclarationName held)]
    ForeignDeclaration held ->
      map locatedValue (foreignTypes held <> foreignValueNames held)
        <> map (locatedValue . foreignName . locatedValue) (foreignFunctions held)
    _ -> []

{-| A word's identity: each character mixed in turn, then spread so that the
    high bits depend on every character. -}
wordHash :: Text -> Int
wordHash word = spread (Text.foldl' mix 0x51_7c_c1_b7_27_22_0a_95 word)
 where
  mix held character = (held `xor` ord character) * 0x10_00_00_00_1b_3
  spread held = (held `xor` (held `shiftR` 32)) * 0x2545_f491_4f6c_dd1d
