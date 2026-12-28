{-| @Derive.Names — a member's name under an attribute, unique among its siblings -}
module Pudu.Derive.Names (Named (..), namedField, namedVariant, uniqueName) where

import Data.Text (Text)
import Pudu.Derive.Context (attributes, writtenLiteral)
import Pudu.Derive.State (Residual, refuse)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Attribute (..), FieldDeclaration (..), Literal (..), Variant (..) )
import Pudu.Source (Span)

data Named = Named
  { namedAt :: !Span
  , namedOwn :: !Text
  , namedAttributes :: ![Located Attribute]
  }

namedField :: Located FieldDeclaration -> Named
namedField (Located _ field) =
  Named (locatedSpan (fieldName field)) (locatedValue (fieldName field)) (fieldAttributes field)

namedVariant :: Located Variant -> Named
namedVariant (Located _ variant) =
  Named (locatedSpan (variantName variant)) (locatedValue (variantName variant)) (variantAttributes variant)

{-| The attribute's argument, or the member's own name. A sibling declared
    earlier under the same name refuses the type, at the later member. One
    marked `@skip` is never written, so it holds no name. -}
uniqueName :: Text -> [Named] -> Named -> Residual Text
uniqueName key siblings member = do
  own <- nameOf member
  earlier <- mapM (\sibling -> (,) sibling <$> nameOf sibling)
    [sibling | sibling <- takeWhile ((/= namedAt member) . namedAt) siblings, not (skipped sibling)]
  case [namedOwn sibling | (sibling, name) <- earlier, name == own, not (skipped member)] of
    taken : _ -> refuse (namedAt member)
      (taken <> " and " <> namedOwn member <> " are both named \"" <> own <> "\" by @" <> key
        <> "; give each its own name")
    [] -> pure own
 where
  skipped held = not (null (attributes (namedAttributes held) skipAttribute))
  nameOf held = case attributes (namedAttributes held) key of
    [] -> pure (namedOwn held)
    [Located at attribute] -> case attributeArguments attribute of
      [Located _ literal] | StringValue name <- writtenLiteral literal -> pure name
      _ -> refuse at ("@" <> key <> " gives no name; write @" <> key <> "(\"name\")")
    _ : Located at _ : _ -> refuse at ("@" <> key <> " is written twice on " <> namedOwn held)

{-| Declared by `Std.Meta`; leaves a field out of every derive that reads it. -}
skipAttribute :: Text
skipAttribute = "skip"
