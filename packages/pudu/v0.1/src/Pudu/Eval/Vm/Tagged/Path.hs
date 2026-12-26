{-| @Eval.Vm.Tagged.Path — Layer 4: writes into an array or record that stands
    inside another, as `grid[i][j] = v`, `state.items = state.items.push(v)` and
    `rows[i].name = v`. Each step from the name down is given storage only its
    own slot points at, once, and the write lands in the last of them. -}
module Pudu.Eval.Vm.Tagged.Path
  ( emitPathAssign
  , emitPathGrow
  , isDeep
  ) where

import qualified Data.Map.Strict as Map
import Data.List.NonEmpty (NonEmpty (..))
import Data.Text (Text)
import Data.Word (Word16)
import Pudu.Eval.Env (Evaluator)
import Pudu.Eval.Vm.Tagged.Aggregate (owning, settled, storedAs)
import Pudu.Eval.Vm.Tagged.Isa
import Pudu.Eval.Vm.Tagged.Kind (TaggedKind (..), mentions)
import Pudu.Eval.Vm.Tagged.State
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Expression (..))
import Pudu.Source (Span)

-- | One step of a place: a field by name, or an element by its index.
data Step = FieldStep !Text | ItemStep !(Located Expression)

-- | A step whose index stands in a register, or whose field has its position,
-- and where a failure to take it is reported.
data Landing = Landing !Span !Reach
data Reach = AtField !Text !Word16 | AtItem !Word16

-- | The name a place starts from, where it is written, and the steps from it.
placeOf :: Located Expression -> Maybe (Text, Span, [Step])
placeOf (Located sp expr) = case expr of
  NameExpression (name :| []) -> Just (name, sp, [])
  MemberExpression target (Located _ field) -> extended (FieldStep field) <$> placeOf target
  IndexExpression target index -> extended (ItemStep index) <$> placeOf target
  _ -> Nothing
 where
  extended step (name, at, steps) = (name, at, steps <> [step])

-- | Whether the place is more than one step from its name.
isDeep :: Located Expression -> Bool
isDeep target = case placeOf target of
  Just (_, _, _ : _ : _) -> True
  _ -> False

-- | `place = value` for a place inside another value.
emitPathAssign :: Emitter -> Layout -> Located Expression -> Located Expression -> TState -> Evaluator (Maybe TState)
emitPathAssign em layout target value st = case placeOf target of
  Just (name, at, steps@(_ : _)) -> writing em layout name [(at, step) | step <- steps] [value] st $ \pos kind reached st1 -> do
    emitted <- emExpr em layout value st1
    pure $ do
      (outer, Landing _ final) <- unsnoc reached
      slotKind <- kindAt kind reached
      (rVal, stored, st2) <- emitted >>= storedAs slotKind
      whole <- replaced kind reached stored
      (rOwner, st3) <- descend pos outer st2
      let st4 = case final of
            AtField _ place -> tEmit (Just at) opSetField rOwner place rVal st3
            AtItem rIdx -> tEmit (Just at) opArraySet rOwner rIdx rVal st3
      pure (markWrite pos (refine pos whole st4))
  _ -> pure Nothing

{-| `place = place.push(value)` and `place = place.pop()` for an array inside
    another value: the array grows where it stands. -}
emitPathGrow :: Emitter -> Layout -> Located Expression -> Located Expression -> TState -> Evaluator (Maybe TState)
emitPathGrow em layout target (Located _ rhs) st = case (placeOf target, rhs) of
  (Just (name, at, steps@(_ : _)), CallExpression (Located callSpan (MemberExpression receiver (Located _ method))) args)
    | Just (name', _, steps') <- placeOf receiver, name == name', sameSteps steps steps' -> case (method, args) of
        ("push", [value]) -> writing em layout name (blamed at steps steps') [value] st $ \pos kind reached st1 -> do
          emitted <- emExpr em layout value st1
          pure $ case kindAt kind reached of
            Just (KindArray element) -> do
              (rVal, stored, st2) <- emitted >>= storedAs element
              grown at pos kind reached (KindArray stored) (\r -> tEmit (Just callSpan) opArrayPush r rVal 0) st2
            _ -> Nothing
        ("pop", []) -> writing em layout name (blamed at steps steps') [] st $ \pos kind reached st1 ->
          pure $ case kindAt kind reached of
            Just held@(KindArray _) -> grown at pos kind reached held (\r -> tEmit Nothing opArrayPop r 0 0) st1
            _ -> Nothing
        _ -> pure Nothing
  _ -> pure Nothing
 where
  -- The receiver is read first, so a missing element is reported where it is read.
  blamed at = zipWith (\step read' -> case read' of
    ItemStep index -> (locatedSpan index, step)
    FieldStep _ -> (at, step))
  grown at pos kind reached held change cur = do
    (outer, final@(Landing _ slot)) <- unsnoc reached
    whole <- replaced kind reached held
    (rOwner, cur1) <- descend pos outer cur
    (rArray, cur2) <- owned rOwner final cur1
    let cur3 = change rArray cur2
        cur4 = case slot of
          AtField _ place -> tEmit (Just at) opPutField rOwner place rArray cur3
          AtItem rIdx -> tEmit (Just at) opPutItem rOwner rIdx rArray cur3
    pure (markWrite pos (refine pos whole cur4))

{-| Evaluates the indexes of a place, left to right, and hands on the register
    and kind of its name, whose own storage nothing else then holds. -}
writing
  :: Emitter -> Layout -> Text -> [(Span, Step)] -> [Located Expression] -> TState
  -> (Word16 -> TaggedKind -> [Landing] -> TState -> Evaluator (Maybe TState))
  -> Evaluator (Maybe TState)
writing em layout name steps values st0 next = case Map.lookup name layout of
  Just entry@(position, _)
    | pos <- fromIntegral position, not (isPinned pos st0), settled (values <> [index | (_, ItemStep index) <- steps]) -> do
        let kind = kindOf st0 entry
        found <- reach kind steps (owning pos st0)
        maybe (pure Nothing) (\(reached, st1) -> next pos kind reached st1) found
  _ -> pure Nothing
 where
  reach _ [] cur = pure (Just ([], cur))
  reach kind ((at, step) : rest) cur = case (step, kind) of
    (FieldStep field, KindRecord _ fields) | Just (place, held) <- Map.lookup field fields ->
      fmap (\(more, cur1) -> (Landing at (AtField field (fromIntegral place)) : more, cur1)) <$> reach held rest cur
    (ItemStep index, KindArray element) -> do
      emitted <- emExpr em layout index cur
      case emitted of
        Just (rIdx, KindInt _, cur1) -> fmap (\(more, cur2) -> (Landing at (AtItem rIdx) : more, cur2)) <$> reach element rest cur1
        _ -> pure Nothing
    _ -> pure Nothing

-- | The register holding what these steps lead to, each given storage of its own.
descend :: Word16 -> [Landing] -> TState -> Maybe (Word16, TState)
descend base [] st = Just (base, st)
descend base (step : rest) st = owned base step st >>= \(inner, st1) -> descend inner rest st1

owned :: Word16 -> Landing -> TState -> Maybe (Word16, TState)
owned base (Landing at step) st = do
  (inner, st1) <- tAlloc st
  pure (inner, case step of
    AtField _ place -> tEmit (Just at) opOwnField inner base place st1
    AtItem rIdx -> tEmit (Just at) opOwnItem inner base rIdx st1)

kindAt :: TaggedKind -> [Landing] -> Maybe TaggedKind
kindAt kind steps = case (steps, kind) of
  ([], _) -> Just kind
  (Landing _ (AtField field _) : rest, KindRecord _ fields) -> Map.lookup field fields >>= \(_, held) -> kindAt held rest
  (Landing _ (AtItem _) : rest, KindArray element) -> kindAt element rest
  _ -> Nothing

-- | The kind of the whole once what the steps lead to is of kind `held`.
replaced :: TaggedKind -> [Landing] -> TaggedKind -> Maybe TaggedKind
replaced kind steps held = case (steps, kind) of
  ([], _) -> Just held
  (Landing _ (AtField field _) : rest, KindRecord owner fields) -> do
    (place, inner) <- Map.lookup field fields
    changed <- replaced inner rest held
    if mentions owner changed then Nothing else Just (KindRecord owner (Map.insert field (place, changed) fields))
  (Landing _ (AtItem _) : rest, KindArray element) -> KindArray <$> replaced element rest held
  _ -> Nothing

-- | Whether two places take the same steps, their indexes written alike.
sameSteps :: [Step] -> [Step] -> Bool
sameSteps left right = length left == length right && and (zipWith same left right)
 where
  same (FieldStep a) (FieldStep b) = a == b
  same (ItemStep a) (ItemStep b) = sameIndex a b
  same _ _ = False

-- | Whether two indexes are the same names, literals and operators, wherever they stand.
sameIndex :: Located Expression -> Located Expression -> Bool
sameIndex (Located _ left) (Located _ right) = case (left, right) of
  (NameExpression a, NameExpression b) -> a == b
  (LiteralExpression a, LiteralExpression b) -> a == b
  (UnaryExpression op a, UnaryExpression op' b) -> op == op' && sameIndex a b
  (BinaryExpression a op b, BinaryExpression a' op' b') -> op == op' && sameIndex a a' && sameIndex b b'
  (MemberExpression a (Located _ field), MemberExpression b (Located _ field')) -> field == field' && sameIndex a b
  _ -> False

unsnoc :: [a] -> Maybe ([a], a)
unsnoc items = case reverse items of
  final : before -> Just (reverse before, final)
  [] -> Nothing
