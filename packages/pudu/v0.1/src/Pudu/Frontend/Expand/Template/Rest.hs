{-| @Expand.Template.Rest — aligns `..` in a tuple pattern and keeps what it takes as a list. -}
module Pudu.Frontend.Expand.Template.Rest
  ( Alignment (..)
  , alignRest
  , elementsOf
  , holdsSpread
  , isPacked
  , packed
  , written
  ) where

import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (TemplateTypeExpr (..), TypeSyntax (..))
import Pudu.Source (Span)

{-| Each pattern with the element it takes, and the pattern after `..` with the
    elements the others leave. -}
data Alignment = Alignment
  { alignedElements :: ![(Located TypeSyntax, Located TypeSyntax)]
  , alignedRest :: !(Maybe (Located TypeSyntax, [Located TypeSyntax]))
  }

{-| Nothing when the counts cannot agree or the pattern holds two `..`, whose
    shared boundary would be undecided. -}
alignRest :: [Located TypeSyntax] -> [Located TypeSyntax] -> Maybe Alignment
alignRest patterns elements = case break isSpread patterns of
  (_, []) | length patterns == length elements -> Just (Alignment (zip patterns elements) Nothing)
  (before, Located _ (TemplateType (SpreadTypeExpr rest)) : after)
    | not (any isSpread after), between >= 0 ->
        let (first, others) = splitAt (length before) elements
            (middle, final) = splitAt between others
         in Just (Alignment (zip before first <> zip after final) (Just (rest, middle)))
   where
    between = length elements - length before - length after
  _ -> Nothing

{-| A type read as a tuple's elements; nothing for a type that is no tuple. -}
elementsOf :: TypeSyntax -> Maybe [Located TypeSyntax]
elementsOf syntax = case syntax of
  TupleType elements -> Just elements
  UnitType -> Just []
  _ -> Nothing

holdsSpread :: [Located TypeSyntax] -> Bool
holdsSpread = any isSpread

isSpread :: Located TypeSyntax -> Bool
isSpread (Located _ syntax) = case syntax of
  TemplateType (SpreadTypeExpr _) -> True
  _ -> False

{-| Elements kept as a tuple whatever their number, so that a list of one tuple
    stays apart from that tuple's own elements. -}
packed :: Span -> [Located TypeSyntax] -> Located TypeSyntax
packed at elements = Located at (if null elements then UnitType else TupleType elements)

{-| Whether a type is a list of one element still in flight. -}
isPacked :: TypeSyntax -> Bool
isPacked syntax = case syntax of
  TupleType [_] -> True
  _ -> False

{-| The type a program reads: a tuple of one element is that element. -}
written :: Located TypeSyntax -> Located TypeSyntax
written located = case locatedValue located of
  TupleType [single] -> written single
  _ -> located
