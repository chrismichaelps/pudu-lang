{-| @Program.Syntax.Compound — writes `place op= value` as the assignment it is.

    `place op= value` means `place = place op value` with each index of the
    place worked out once, before the value. An index that only reads names and
    literals gives the same answer twice and is written twice; any other is
    bound first. -}
module Pudu.Frontend.Syntax.Compound (compoundAssignment) where

import Data.List (mapAccumL)
import Data.List.NonEmpty (NonEmpty (..))
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( BindingKind (..)
  , Block (..)
  , Declaration (..)
  , Expression (..)
  , Statement (..)
  , Visibility (..)
  )
import Pudu.Source (Span)

{-| The assignment `place op= value` at the span of the whole, given the span
    from the operator to the value, which is where a failure of the operation
    is reported. -}
compoundAssignment :: Span -> Span -> Located Expression -> Text -> Located Expression -> Expression
compoundAssignment whole operation place operator value = case bindings of
  [] -> assignment
  _ -> BlockExpression (Located whole (Block (map bound bindings <> [held assignment]) Nothing))
 where
  (bindings, settled) = settle [] place
  assignment =
    BinaryExpression settled "=" (Located operation (BinaryExpression settled operator value))
  held expression = Located operation (ExpressionStatement (Located operation expression))
  bound (name, index) = Located (locatedSpan index) $ DeclarationStatement $ Located (locatedSpan index) $
    BindingDeclaration Private Immutable (Located (locatedSpan index) name) Nothing index []

{-| A place whose indexes can be read twice, and what was bound to make it so,
    first index first. -}
settle :: [(Text, Located Expression)] -> Located Expression -> ([(Text, Located Expression)], Located Expression)
settle known (Located at place) = case place of
  MemberExpression base field -> let (after, base') = settle known base in (after, Located at (MemberExpression base' field))
  IndexExpression base index ->
    let (after, base') = settle known base
        (final, index') = once after index
     in (final, Located at (IndexExpression base' index'))
  MultiIndexExpression base indexes ->
    let (after, base') = settle known base
        (final, indexes') = mapAccumL once after indexes
     in (final, Located at (MultiIndexExpression base' indexes'))
  _ -> (known, Located at place)

once :: [(Text, Located Expression)] -> Located Expression -> ([(Text, Located Expression)], Located Expression)
once known index
  | readsAlike (locatedValue index) = (known, index)
  | otherwise = (known <> [(name, index)], Located (locatedSpan index) (NameExpression (name :| [])))
 where
  name = "__puduIndex" <> Text.pack (show (length known))

{-| Whether an index gives one answer however often it is read. -}
readsAlike :: Expression -> Bool
readsAlike value = case value of
  LiteralExpression _ -> True
  NameExpression _ -> True
  MemberExpression base _ -> alike base
  IndexExpression base index -> alike base && alike index
  UnaryExpression operator operand -> operator `elem` ["-", "~", "!", "*"] && alike operand
  BinaryExpression left operator right -> operator /= "=" && alike left && alike right
  RangeExpression lower _ upper -> all alike lower && all alike upper
  _ -> False
 where
  alike = readsAlike . locatedValue
