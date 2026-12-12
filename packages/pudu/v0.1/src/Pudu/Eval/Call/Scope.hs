{-| @Pudu.Eval.Call.Scope.Module — attaching a module's environment to the functions it declared -}
module Pudu.Eval.Call.Scope
  ( scopeTo
  ) where

import Data.Map.Strict (Map)
import Data.Maybe (fromMaybe, isJust)
import Data.Text (Text)
import Pudu.Eval.MultiMap (multiMapPrimitive)
import Pudu.Eval.Value
  ( Captured (..)
  , Closure (..)
  , Frame (..)
  , Value (..)
  )

{-| @Eval.Call.Scope — give every function a module declared the environment it was declared in.

    A declared function is linked without an environment and resolves its names
    in whatever frames are current when it runs. Linking attaches the declaring
    module's frames, so the function's own imports and private helpers are the
    ones it finds wherever it is called from.

    A function also reaches other modules inside a constant: a table of
    handlers, a tuple, a record field, an option. The constant's initializer
    read the function before linking gave it an environment, so the same
    attachment applies to every unattached function inside the value. A value
    holding no such function is returned as it is, sharing its storage, so a
    large constant table of text or numbers is walked once and never copied.

    A closure that captured something where it was written keeps what it
    captured: a lambda's scope is where it was written, not the module it ended
    up in. -}
scopeTo :: [Map Text Value] -> Value -> Value
scopeTo environment = \value -> fromMaybe value (rescope value)
 where
  -- Built once for every declaration scoped to the same environment.
  captured = Captured (map MapFrame environment) (length environment) (length environment)

  -- `Nothing` when the value holds no unattached function and stays shared.
  rescope value = case value of
    FunctionValue closure@Closure{closureCaptured = Nothing} ->
      let scoped = closure{closureCaptured = Just captured}
       in Just (FunctionValue scoped{closureMultiMap = multiMapPrimitive scoped})
    TupleValue items -> TupleValue <$> rescopeEach items
    ArrayValue items -> ArrayValue <$> rescopeEach items
    OrderedMapValue entries -> OrderedMapValue <$> rescopeEach entries
    BucketsValue buckets -> BucketsValue <$> rescopeEach buckets
    RecordValue owner fields -> RecordValue owner <$> rescopeFields fields
    SumValue owner tag items -> SumValue owner tag <$> rescopeEach items
    NamedSumValue owner tag fields -> NamedSumValue owner tag <$> rescopeFields fields
    _ -> Nothing

  rescopeEach :: Traversable t => t Value -> Maybe (t Value)
  rescopeEach items =
    let paired = fmap (\item -> (item, rescope item)) items
     in if any (isJust . snd) paired then Just (fmap (\(item, found) -> fromMaybe item found) paired) else Nothing

  rescopeFields fields = zip (map fst fields) <$> rescopeEach (map snd fields)
