{-| @Repl.Authored.Module — reads templates from the text that declares them, since checking replaces them with what they make -}
module Pudu.Repl.Authored
  ( authoredTemplate
  , authoredTemplateNames
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (recoveredSyntax)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Declaration (..), Module (..), Template (..))
import Pudu.Source (Source, Span, sourceText, spanEnd, spanStart, unOffset)

{-| The template of this name as its source writes it. -}
authoredTemplate :: Source -> Text -> [Text]
authoredTemplate source name =
  concat [Text.lines (sliceOf at) | (written, at) <- templatesOf source, written == name]
 where
  sliceOf at =
    let from = unOffset (spanStart at)
     in Text.stripEnd (Text.take (unOffset (spanEnd at) - from) (Text.drop from (sourceText source)))

authoredTemplateNames :: Source -> [Text]
authoredTemplateNames = map fst . templatesOf

templatesOf :: Source -> [(Text, Span)]
templatesOf source =
  [ (locatedValue (templateName value), at)
  | Just parsed <- [snd (recoveredSyntax source)]
  , Located at (TemplateDeclaration value) <- moduleDeclarations parsed
  ]
