{-| @Program.TuplePart — Layer 0: the names a tuple's parts are read by.

    A tuple has every one of its parts, so reading one by name is a field and
    answers the part itself. The checker, the evaluator, the loop engine, the
    native lowering and completion read this table, so they cannot disagree
    about which part a name stands for. Later parts are read by position. -}
module Pudu.TuplePart (tuplePart, tuplePartNames) where

import Data.List (elemIndex)
import Data.Text (Text)

-- | The named parts, in the order a tuple holds them.
tuplePartNames :: [Text]
tuplePartNames = ["first", "second"]

-- | The position a name stands for in a tuple of `size` parts that has it.
tuplePart :: Int -> Text -> Maybe Int
tuplePart size name = case elemIndex name tuplePartNames of
  Just position | position < size -> Just position
  _ -> Nothing
