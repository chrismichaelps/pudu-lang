{-| @Eval.Place — where an assignment stores, and how a call hands back what it
    was lent.

    A place is a binding and the steps from it: a field by name, or an element
    by the position its index evaluated to. The steps are decided before the
    value to store is evaluated, so an index is evaluated once and a right-hand
    side that changes it does not move the write.

    A `&mut` argument lends a place. The callee is given the place's value, and
    when it finishes — by its last expression, `return`, or `?` — the final value
    of the parameter is stored back into the place. The checker keeps an
    exclusive reference out of every binding, field, closure, and result, and
    refuses overlapping loans, so no code can observe the place while the call
    runs and this is indistinguishable from writing through it. -}
module Pudu.Eval.Place
  ( Blame (..)
  , Lent (..)
  , Place
  , exclusiveParameters
  , noneLent
  , placeOf
  , plainPlace
  , readPlace
  , returnLoan
  , storePlace
  , storeName
  , withFrameKeeping
  ) where

import Control.Monad (when)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map.Strict as Map
import qualified Data.Sequence as Seq
import Data.Text (Text)
import Pudu.Eval.Env (Evaluator (..), abortAt, dropNow, dropping, lookupName, ownedName, scopedFrame, updateExisting)
import Pudu.Eval.Operator (readIndex, readMember)
import Pudu.Eval.Render (valueKind)
import Pudu.Eval.Value (Value (..))
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Expression (..)
  , Function (..)
  , Parameter (..)
  , TypeSyntax (..)
  )
import Pudu.Source (Span)

-- An element step keeps its key's span, so a receiver read through the place
-- can fail where reading the same element as a value does.
data Step = FieldStep !Text | ElementStep !Span !Value

{-| Where a read through a place reports a failing element or slice. A
    receiver that is only read blames the key or range it was chosen by; a
    loan, including a receiver lent mutably, blames the root name, as a store
    into the same place does. -}
data Blame = AtKey | AtRoot

data Place = Place !Span !Text ![Step]

{-| The places a call's arguments were lent from, beside the receiver's. -}
data Lent = Lent
  { lentSelf :: !(Maybe Place)
  , lentArguments :: ![Maybe Place]
  }

noneLent :: Lent
noneLent = Lent{lentSelf = Nothing, lentArguments = []}

{-| The place an expression names, evaluating any index it chooses by. -}
placeOf :: (Located Expression -> Evaluator Value) -> Located Expression -> Evaluator (Maybe Place)
placeOf evaluate (Located spanValue expression) = case expression of
  NameExpression (root :| fields) -> pure (Just (Place spanValue root (map FieldStep fields)))
  MemberExpression target (Located _ field) -> fmap (extend (FieldStep field)) <$> placeOf evaluate target
  IndexExpression target index -> do
    base <- placeOf evaluate target
    case base of
      Nothing -> pure Nothing
      Just found -> do
        key <- evaluate index
        pure (Just (extend (ElementStep (locatedSpan index) key) found))
  UnaryExpression "*" operand -> placeOf evaluate operand
  UnaryExpression "&mut" operand -> placeOf evaluate operand
  _ -> pure Nothing

{-| The place an expression names when finding it evaluates nothing. -}
plainPlace :: Located Expression -> Maybe Place
plainPlace (Located spanValue expression) = case expression of
  NameExpression (root :| fields) -> Just (Place spanValue root (map FieldStep fields))
  MemberExpression target (Located _ field) -> extend (FieldStep field) <$> plainPlace target
  UnaryExpression "*" operand -> plainPlace operand
  UnaryExpression "&mut" operand -> plainPlace operand
  _ -> Nothing

extend :: Step -> Place -> Place
extend step (Place spanValue root steps) = Place spanValue root (steps <> [step])

{-| What a place holds, read the way the expression naming it would be. -}
readPlace :: Blame -> Place -> Evaluator Value
readPlace blame (Place spanValue root steps) = do
  found <- lookupName root
  case found of
    Nothing -> abortAt (Just spanValue) "E7001" ("undefined name " <> root) Nothing
    Just value -> follow value steps
 where
  follow value remaining = case remaining of
    [] -> pure value
    FieldStep field : rest -> readMember spanValue value field >>= \inner -> follow inner rest
    ElementStep keySpan key : rest -> readIndex (blamed keySpan) value key >>= \inner -> follow inner rest
  blamed keySpan = case blame of
    AtKey -> keySpan
    AtRoot -> spanValue

{-| Store a value into a place: the binding at its root is given a copy of what
    it held with the one field or element along the path replaced. -}
storePlace :: Place -> Value -> Evaluator ()
storePlace (Place spanValue root []) value = storeName spanValue root value
storePlace (Place spanValue root steps) value = do
  found <- lookupName root
  case found of
    Nothing -> abortAt (Just spanValue) "E7001" ("undefined name " <> root) Nothing
    Just current -> do
      replaced <- rebuild current steps
      stored <- updateExisting root replaced
      if stored
        then pure ()
        else abortAt (Just spanValue) "E7001" (root <> " is not a binding that can be assigned") Nothing
 where
  rebuild current remaining = case remaining of
    [] -> pure value
    FieldStep field : rest -> case current of
      RecordValue owner fields
        | Just inner <- lookup field fields -> do
            changed <- rebuild inner rest
            changed `seq`
              pure (RecordValue owner [(name, if name == field then changed else held) | (name, held) <- fields])
      NamedSumValue owner label fields
        | Just inner <- lookup field fields -> do
            changed <- rebuild inner rest
            changed `seq` pure (NamedSumValue owner label
              [(name, if name == field then changed else held) | (name, held) <- fields])
      _ ->
        abortAt (Just spanValue) "E7001"
          ("a " <> valueKind current <> " has no field " <> field <> " to assign") Nothing
    ElementStep _ key : rest -> case (current, key) of
      (ArrayValue members, IntValue _ position)
        | position >= 0 && position < toInteger (Seq.length members) -> do
            let index = fromInteger position
            changed <- rebuild (Seq.index members index) rest
            changed `seq` pure (ArrayValue (Seq.update index changed members))
        | otherwise -> abortAt (Just spanValue) "E7004" "index out of range" Nothing
      _ ->
        abortAt (Just spanValue) "E7001"
          ("an element of a " <> valueKind current <> " cannot be assigned") Nothing

{-| Hand a lent place its final value. The owner kept the value for the whole
    call, and the checker refuses replacing a value that needs drop through a
    reference, so nothing is dropped here. -}
returnLoan :: Place -> Value -> Evaluator ()
returnLoan (Place spanValue root []) value = overwriteName spanValue root value
returnLoan place value = storePlace place value

storeName :: Span -> Text -> Value -> Evaluator ()
{-# INLINE storeName #-}
storeName spanValue root value = do
  -- A plain assignment needs nothing of the old value unless the name owns a
  -- value that needs drop, which is dropped immediately before the store.
  releasing <- dropping
  when releasing $ do
    owned <- ownedName root
    when owned (lookupName root >>= mapM_ dropNow)
  overwriteName spanValue root value

overwriteName :: Span -> Text -> Value -> Evaluator ()
{-# INLINE overwriteName #-}
overwriteName spanValue root value = do
  stored <- updateExisting root value
  if stored
    then pure ()
    else do
      found <- lookupName root
      case found of
        Nothing -> abortAt (Just spanValue) "E7001" ("undefined name " <> root) Nothing
        Just _ -> abortAt (Just spanValue) "E7001" (root <> " is not a binding that can be assigned") Nothing

{-| Run a function body in a frame of its parameters, answering the final value
    of the named ones beside the body's result. -}
withFrameKeeping :: [(Text, Value)] -> [Text] -> Evaluator a -> Evaluator (a, [Value])
withFrameKeeping bindings kept action = do
  (value, final) <- scopedFrame bindings action
  pure (value, map (finalIn final) kept)
 where
  finalIn frame name = Map.findWithDefault (maybe UnitValue id (lookup name bindings)) name frame

{-| The positions of a function's parameters declared `&mut`. -}
exclusiveParameters :: Function -> [Int]
exclusiveParameters function =
  [ position
  | (position, Located _ parameter) <- zip [0 ..] (functionParameters function)
  , exclusive (parameterType parameter)
  ]
 where
  exclusive written = case written of
    Just (Located _ (ReferenceType True _)) -> True
    _ -> False
