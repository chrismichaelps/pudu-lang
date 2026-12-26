{-# LANGUAGE ForeignFunctionInterface #-}
{-| @Program.Eval.Builtin.Array — array method dispatch and higher-order callbacks -}
module Pudu.Eval.Builtin.Array
  ( Apply
  , callArrayMethod
  ) where

import Control.Monad (foldM)
import Data.Foldable (toList)
import Data.Int (Int32, Int64)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Sequence as Seq
import qualified Data.Text as Text
import Foreign.Marshal.Array (allocaArray, peekArray)
import Foreign.Ptr (Ptr)
import Foreign.Storable (pokeElemOff)
import System.IO.Unsafe (unsafeDupablePerformIO)

import Pudu.Eval.Array
  ( arrayConcat
  , arrayContains
  , arrayIndex
  , arrayIndexOf
  , arrayInsert
  , arrayLength
  , arrayPop
  , arrayPush
  , arrayRemove
  , arrayReverse
  , arraySlice
  )
import Pudu.Eval.Env (Evaluator (..), abortAt)
import Pudu.Eval.Loop.Callback (filterWhole, mapWhole, reduceWhole)
import Pudu.Eval.Sort (sortWith)
import Pudu.Eval.Value (ArrayMethod (..), Closure (..), Value (..), intOf)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , Expression (..)
  , Function (..)
  , FunctionBody (..)
  , Parameter (..)
  )
import Pudu.IntegerLiteral (IntegerKind (..))
import Pudu.Source (Span)

foreign import ccall unsafe "pudu_vm_sort_i64"
  c_pudu_vm_sort_i64 :: Ptr Int64 -> Int64 -> Int32 -> IO ()

foreign import ccall safe "pudu_vm_sort_i64"
  c_pudu_vm_sort_i64_patient :: Ptr Int64 -> Int64 -> Int32 -> IO ()

-- | Elements past which a sort runs in a call other threads do not wait for.
longSort :: Int
longSort = 65536

type Apply = Span -> Value -> [Value] -> Evaluator Value

acceptByFunction :: Apply -> Span -> Value -> Value -> Evaluator Bool
acceptByFunction apply spanValue function element = do
  result <- apply spanValue function [element]
  case result of
    BoolValue flag -> pure flag
    _ -> abortAt (Just spanValue) "E7001" "filter predicate must return Bool" Nothing

{-| Apply a built-in array method. Each method has fixed arity and semantics
    defined in [[Eval Array]]. -}
callArrayMethod :: Apply -> Span -> ArrayMethod -> Value -> [Value] -> Evaluator Value
callArrayMethod apply spanValue method receiver arguments = case method of
  ArrayLength -> case arguments of
    [] -> case arrayLength receiver of
      Just len -> pure (intOf (fromIntegral len))
      Nothing -> abortAt (Just spanValue) "E7001" "not an array" Nothing
    _ -> wrongArity "length" 0
  ArrayIsEmpty -> case arguments of
    [] -> case arrayLength receiver of
      Just len -> pure (BoolValue (len == 0))
      Nothing -> abortAt (Just spanValue) "E7001" "not an array" Nothing
    _ -> wrongArity "isEmpty" 0
  ArrayGet -> case arguments of
    [IntValue _ index] -> case arrayIndex receiver (fromInteger index) of
      Just value -> pure value
      Nothing -> abortAt (Just spanValue) "E7004" "index out of range" Nothing
    _ -> wrongArity "get" 1
  ArrayAt -> case arguments of
    [IntValue _ index] -> pure (itemAt index)
    _ -> wrongArity "at" 1
  ArrayFirst -> case arguments of
    [] -> pure (itemAt 0)
    _ -> wrongArity "first" 0
  ArrayLast -> case arguments of
    [] -> pure (itemAt (toInteger (maybe 0 id (arrayLength receiver)) - 1))
    _ -> wrongArity "last" 0
  ArrayIndexOf -> case arguments of
    [target] -> pure (intOf (fromIntegral (arrayIndexOf receiver target)))
    _ -> wrongArity "indexOf" 1
  ArrayContains -> case arguments of
    [target] -> pure (BoolValue (arrayContains receiver target))
    _ -> wrongArity "contains" 1
  ArrayPush -> case arguments of
    [value] -> pure (arrayPush receiver value)
    _ -> wrongArity "push" 1
  ArrayPop -> case arguments of
    [] -> pure (arrayPop receiver)
    _ -> wrongArity "pop" 0
  ArrayInsert -> case arguments of
    [IntValue _ index, value] -> pure (arrayInsert receiver (fromInteger index) value)
    _ -> wrongArity "insert" 2
  ArrayRemove -> case arguments of
    [IntValue _ index] -> pure (arrayRemove receiver (fromInteger index))
    _ -> wrongArity "remove" 1
  ArraySlice -> case arguments of
    [IntValue _ start, IntValue _ end'] -> pure (arraySlice receiver (fromInteger start) (fromInteger end'))
    _ -> wrongArity "slice" 2
  ArrayConcat -> case arguments of
    [other@(ArrayValue _)] -> pure (arrayConcat receiver other)
    [_] -> abortAt (Just spanValue) "E7001" "concat expects an array" Nothing
    _ -> wrongArity "concat" 1
  ArrayJoin -> case arguments of
    [StrValue separator] -> case receiver of
      ArrayValue values -> case foldr collectText (Just []) values of
        Just pieces -> pure (StrValue (Text.intercalate separator pieces))
        Nothing -> abortAt (Just spanValue) "E7001" "join expects an array of text" Nothing
      _ -> abortAt (Just spanValue) "E7001" "not an array" Nothing
    [_] -> abortAt (Just spanValue) "E7001" "join expects text" Nothing
    _ -> wrongArity "join" 1
   where
    collectText value rest = case value of
      StrValue held -> (held :) <$> rest
      _ -> Nothing
  ArrayReverse -> case arguments of
    [] -> pure (arrayReverse receiver)
    _ -> wrongArity "reverse" 0
  ArrayMap -> case arguments of
    [closureValue] -> case receiver of
      ArrayValue elements ->
        whole (mapWhole spanValue closureValue receiver)
          (ArrayValue <$> traverse (apply spanValue closureValue . (: [])) elements)
      _ -> abortAt (Just spanValue) "E7001" "not an array" Nothing
    _ -> wrongArity "map" 1
  ArrayFilter -> case arguments of
    [closureValue] -> case receiver of
      ArrayValue elements -> whole (filterWhole spanValue closureValue receiver) $ do
        kept <- foldM (keepAccepted closureValue) Seq.empty elements
        pure (ArrayValue kept)
      _ -> abortAt (Just spanValue) "E7001" "not an array" Nothing
    _ -> wrongArity "filter" 1
  ArrayReduce -> case arguments of
    [closureValue, initial] -> case receiver of
      ArrayValue elements -> whole (reduceWhole spanValue closureValue initial receiver) $
        foldM (\acc element -> apply spanValue closureValue [acc, element]) initial elements
      _ -> abortAt (Just spanValue) "E7001" "not an array" Nothing
    _ -> wrongArity "reduce" 2
  ArraySortBy -> case arguments of
    [closureValue] -> case receiver of
      ArrayValue elements -> case fastSortPlatformInts closureValue elements of
        Just sorted -> pure (ArrayValue sorted)
        Nothing -> do
          ordered <- sortWith (goesBefore closureValue) (toList elements)
          pure (ArrayValue (Seq.fromList ordered))
      _ -> abortAt (Just spanValue) "E7001" "not an array" Nothing
    _ -> wrongArity "sortBy" 1
 where
  itemAt index = case arrayLength receiver of
    Just size | index >= 0, index < toInteger size, Just value <- arrayIndex receiver (fromInteger index) ->
      VariantValue "Some" [value]
    _ -> VariantValue "None" []

  whole attempt callEach = attempt >>= maybe callEach pure

  fastSortPlatformInts :: Value -> Seq.Seq Value -> Maybe (Seq.Seq Value)
  fastSortPlatformInts (FunctionValue closure) elements = do
    desc <- directIntComparator closure
    let n = Seq.length elements
    if n <= 1
      then Just elements
      else unsafeDupablePerformIO $
        allocaArray n $ \ptr -> do
          ok <- fillPtr ptr elements
          if not ok
            then pure Nothing
            else do
              (if n > longSort then c_pudu_vm_sort_i64_patient else c_pudu_vm_sort_i64) ptr (fromIntegral n) (if desc then 1 else 0)
              vals <- peekArray n ptr
              pure (Just (Seq.fromList (map (IntValue PlatformSigned . toInteger) vals)))
  fastSortPlatformInts _ _ = Nothing

  fillPtr :: Ptr Int64 -> Seq.Seq Value -> IO Bool
  fillPtr ptr = go 0 . toList
   where
    go _ [] = pure True
    go !i (v : rest) = case toInt64 v of
      Just x -> pokeElemOff ptr i x >> go (i + 1) rest
      Nothing -> pure False

  toInt64 (IntValue PlatformSigned n)
    | n >= toInteger (minBound :: Int64), n <= toInteger (maxBound :: Int64) = Just (fromInteger n)
  toInt64 _ = Nothing

  directIntComparator closure
    | let fn = closureFunction closure
    , not (functionAsync fn)
    , null (closureWitnesses closure)
    , closureSelf closure == Nothing
    , [Located _ p1, Located _ p2] <- functionParameters fn
    , Just (Located _ body) <- functionBody fn =
        let n1 = locatedValue (parameterName p1)
            n2 = locatedValue (parameterName p2)
            expr = case body of
              ExpressionBody e -> Just (locatedValue e)
              BlockBody (Located _ (Block [] (Just e))) -> Just (locatedValue e)
              _ -> Nothing
         in case expr of
              Just (BinaryExpression (Located _ (NameExpression (a :| []))) "<" (Located _ (NameExpression (b :| []))))
                | a == n1 && b == n2 -> Just False
                | a == n2 && b == n1 -> Just True
              Just (BinaryExpression (Located _ (NameExpression (a :| []))) ">" (Located _ (NameExpression (b :| []))))
                | a == n1 && b == n2 -> Just True
                | a == n2 && b == n1 -> Just False
              _ -> Nothing
  directIntComparator _ = Nothing
  goesBefore closureValue left right = do
    result <- apply spanValue closureValue [left, right]
    case result of
      BoolValue flag -> pure flag
      _ -> abortAt (Just spanValue) "E7001" "sortBy comparison must return Bool" Nothing

  keepAccepted closureValue kept element = do
    accepted <- acceptByFunction apply spanValue closureValue element
    let next = if accepted then kept Seq.|> element else kept
    next `seq` pure next

  wrongArity name expected =
    abortAt (Just spanValue) "E7003"
      (Text.pack (name <> " expects " <> show (expected :: Int) <> " argument(s)"))
      (Just "check the method's argument count")
