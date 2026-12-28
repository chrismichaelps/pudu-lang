{-| @Type.Unify.Module — makes two types equal or explains why not -}
module Pudu.Type.Unify
  ( expect
  , readableOwner
  , unify
  , zonk
  ) where

import Data.Bits (finiteBitSize)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.IntegerLiteral (fitsIntegerType)
import Pudu.Source (Span)
import Pudu.Type.Env
  ( Checker, addDynamicObligation, joinLiteral, lookupField, report, resolveVariable, setVariable, standsForLiteral )
import Pudu.Type.Naming (tidyVariables)
import Pudu.Type.Readable (readableTypeWith)
import Pudu.Type.Value
  ( NominalId
  , Type (..)
  , TypeVar
  , integerType
  , nominalKey
  , nominalModule
  , nominalName
  , requiredCount
  )

{-| Unify two types, reporting `E3001` when they cannot be made equal.

    `ErrorType` absorbs: a type that already failed unifies with anything, so
    one mistake produces one diagnostic instead of a cascade. `Never` unifies
    with everything, which is exactly the rule [[architecture/SEMANTICS]] gives
    it for unreachable control-flow joins. -}
unify :: Span -> Type -> Type -> Checker Type
unify spanValue expected actual = do
  left <- shallow expected
  right <- shallow actual
  case (left, right) of
    (ErrorType, _) -> pure ErrorType
    (_, ErrorType) -> pure ErrorType
    (NeverType, other) -> pure other
    (other, NeverType) -> pure other
    (VariableType variable, other) -> bindVariable (mismatch spanValue) spanValue variable other
    (other, VariableType variable) -> bindVariable (flip (mismatch spanValue)) spanValue variable other
    (NominalType leftName leftArgs, NominalType rightName rightArgs)
      | leftName == rightName && length leftArgs == length rightArgs ->
          NominalType leftName <$> unifyAll spanValue leftArgs rightArgs
    {-| Two applications agree when their constructors agree and their arguments
        do, pairwise. Only equal arities are compared: a constructor is never
        split across an application boundary, which is what keeps solving these
        terminating and keeps a mismatch about two constructors rather than two
        unsolved shapes. -}
    (AppliedType leftHead leftArgs, AppliedType rightHead rightArgs)
      | length leftArgs == length rightArgs -> do
          solvedHead <- unify spanValue leftHead rightHead
          AppliedType solvedHead <$> unifyAll spanValue leftArgs rightArgs
    {-| Select a complete named constructor of the same arity. Leftover prefix
        arguments would manufacture the partial application ADR-0014 forbids. -}
    (AppliedType leftHead leftArgs, NominalType rightName rightArgs)
      | length rightArgs == length leftArgs -> do
          _ <- unify spanValue leftHead (NominalType rightName [])
          NominalType rightName <$> unifyAll spanValue leftArgs rightArgs
    (NominalType leftName leftArgs, AppliedType rightHead rightArgs)
      | length leftArgs == length rightArgs -> do
          _ <- unify spanValue (NominalType leftName []) rightHead
          NominalType leftName <$> unifyAll spanValue leftArgs rightArgs
    (TupleTypeValue leftMembers, TupleTypeValue rightMembers)
      | length leftMembers == length rightMembers ->
          TupleTypeValue <$> unifyAll spanValue leftMembers rightMembers
    ( FunctionTypeRequiring leftAsync leftInputs leftRequired leftResult
      , FunctionTypeRequiring rightAsync rightInputs rightRequired rightResult
      )
      | leftAsync == rightAsync && leftRequired == rightRequired
      , length leftInputs == length rightInputs -> do
          inputs <- unifyAll spanValue leftInputs rightInputs
          result <- unify spanValue leftResult rightResult
          {-| The smaller count survives, because the value that ends up here
              is whichever function was written, and a call reaches its
              defaults whatever type the value was stored under. Annotating a
              defaulted function with a written signature must not make its
              defaults unreachable. -}
          let required =
                if requiredCount leftRequired <= requiredCount rightRequired
                  then leftRequired
                  else rightRequired
          pure (FunctionTypeRequiring leftAsync inputs required result)
    {-| Two restricted functions agree when they require the same abilities and
        the functions underneath them agree.

        Exactly the same set, not a subset either way. A function requiring less
        cannot stand where one requiring more is expected, because the caller
        was written to grant what the expected type asked for and would grant
        more than it needs; and one requiring more certainly cannot stand where
        less is expected, which is the laundering this exists to stop. Whether a
        set should be allowed to narrow is the question capability variables
        answer, and [[ADR-0009 Effects in the Type]] is where that is settled. -}
    (RestrictedType leftCapabilities leftInner, RestrictedType rightCapabilities rightInner)
      | leftCapabilities == rightCapabilities ->
          RestrictedType leftCapabilities <$> unify spanValue leftInner rightInner
    (ReferenceTypeValue leftMutable leftTarget, ReferenceTypeValue rightMutable rightTarget)
      | leftMutable == rightMutable ->
          ReferenceTypeValue leftMutable <$> unify spanValue leftTarget rightTarget
    (RigidType leftName, RigidType rightName)
      | leftName == rightName -> pure left
    (UnitTypeValue, UnitTypeValue) -> pure UnitTypeValue
    (DynamicTypeValue leftTrait, DynamicTypeValue rightTrait)
      | leftTrait == rightTrait -> pure left
    {-| A concrete type widens into a dynamic one when it implements the trait.

        This is the one direction the rule runs, and `unify` is already
        oriented — its message names the expected type first — so a widening
        can only happen where a `dynamic` was asked for. The reverse would be a
        narrowing, which needs a match, not an assignment. -}
    (DynamicTypeValue traitIdentity, NominalType _ _) -> do
      addDynamicObligation spanValue right traitIdentity
      pure left
    _ -> mismatch spanValue left right

{-| Check an actual type against an expected one. The message names the
    expected type first, because that is the one the reader declared.

    `Never` is the bottom type: a `Never` value fits any expectation, but a
    declared `Never` admits only a value that never arrives. `expect` recurses
    directionally through type constructors (covariant in `NominalType` /
    `AppliedType` / `TupleTypeValue` / `ReferenceTypeValue` / `RestrictedType`
    and function returns; contravariant in function parameters) so nested
    `Array[Never]`, `Option[Never]`, `(Int, Never)`, and `fn(Int) -> Never`
    refuse inhabited values. `unify` keeps the
    symmetric rule because a join has no declared side. -}
expect :: Span -> Type -> Type -> Checker Type
expect spanValue expected actual = do
  left <- shallow expected
  right <- shallow actual
  case (left, right) of
    (NeverType, NeverType) -> pure NeverType
    (NeverType, ErrorType) -> pure ErrorType
    (NeverType, VariableType variable) -> bindVariable (flip (mismatch spanValue)) spanValue variable NeverType
    (NeverType, _) -> mismatch spanValue left right
    (NominalType leftId leftArgs, NominalType rightId rightArgs)
      | leftId == rightId, length leftArgs == length rightArgs ->
          NominalType leftId <$> expectAll spanValue leftArgs rightArgs
    (AppliedType leftHead leftArgs, AppliedType rightHead rightArgs)
      | length leftArgs == length rightArgs -> do
          head' <- expect spanValue leftHead rightHead
          AppliedType head' <$> expectAll spanValue leftArgs rightArgs
    (TupleTypeValue leftMembers, TupleTypeValue rightMembers)
      | length leftMembers == length rightMembers ->
          TupleTypeValue <$> expectAll spanValue leftMembers rightMembers
    (ReferenceTypeValue leftMut leftTarget, ReferenceTypeValue rightMut rightTarget)
      | leftMut == rightMut ->
          ReferenceTypeValue leftMut <$> expect spanValue leftTarget rightTarget
    (RestrictedType leftCaps leftInner, RestrictedType rightCaps rightInner)
      | leftCaps == rightCaps ->
          RestrictedType leftCaps <$> expect spanValue leftInner rightInner
    ( FunctionTypeRequiring leftAsync leftInputs leftRequired leftResult
      , FunctionTypeRequiring rightAsync rightInputs rightRequired rightResult
      )
      | leftAsync == rightAsync && leftRequired == rightRequired
      , length leftInputs == length rightInputs -> do
          inputs <- expectAll spanValue rightInputs leftInputs
          result <- expect spanValue leftResult rightResult
          let required =
                if requiredCount leftRequired <= requiredCount rightRequired
                  then leftRequired
                  else rightRequired
          pure (FunctionTypeRequiring leftAsync inputs required result)
    _ -> unify spanValue expected actual

expectAll :: Span -> [Type] -> [Type] -> Checker [Type]
expectAll spanValue expected actual = case (expected, actual) of
  ([], []) -> pure []
  (left : leftRest, right : rightRest) -> do
    checked <- expect spanValue left right
    rest <- expectAll spanValue leftRest rightRest
    pure (checked : rest)
  _ -> pure []

unifyAll :: Span -> [Type] -> [Type] -> Checker [Type]
unifyAll spanValue expected actual = case (expected, actual) of
  ([], []) -> pure []
  (left : leftRest, right : rightRest) -> do
    unified <- unify spanValue left right
    rest <- unifyAll spanValue leftRest rightRest
    pure (unified : rest)
  _ -> pure []

{-| Bind an inference variable, refusing a binding that would make the type
    contain itself, or a literal something no integer is.

    `differs` reports the variable's side against the candidate in the order
    the reader declared them. The refused literal keeps its own type, so it is
    the use that is reported and not the literal. -}
bindVariable :: (Type -> Type -> Checker Type) -> Span -> TypeVar -> Type -> Checker Type
bindVariable differs spanValue variable candidate = case candidate of
  VariableType other
    | other == variable -> pure (VariableType variable)
    | otherwise -> do
        joinLiteral variable other
        setVariable variable candidate
        pure candidate
  _ -> do
    literal <- standsForLiteral variable
    if literal && refusesInteger candidate then differs integerType candidate else bindSolved spanValue variable candidate

{-| Whether a type is settled as something no integer literal can be. -}
refusesInteger :: Type -> Bool
refusesInteger candidate = case candidate of
  NominalType identity arguments ->
    not (null arguments) || nominalModule identity /= Nothing
      || fitsIntegerType (finiteBitSize (0 :: Int)) (nominalName identity) 0 == Nothing
  AppliedType _ _ -> False
  VariableType _ -> False
  NeverType -> False
  ErrorType -> False
  _ -> True

bindSolved :: Span -> TypeVar -> Type -> Checker Type
bindSolved spanValue variable candidate = do
    occurs <- occursIn variable candidate
    if occurs
      then do
        rendered <- renderResolved candidate
        report "E3002" spanValue ("type would contain itself: " <> rendered)
          (Just "annotate the binding or the signature to break the cycle")
        pure ErrorType
      else do
        setVariable variable candidate
        pure candidate

occursIn :: TypeVar -> Type -> Checker Bool
occursIn variable candidate = do
  resolved <- shallow candidate
  case resolved of
    VariableType other -> pure (other == variable)
    NominalType _ arguments -> anyOccurs arguments
    AppliedType head' arguments -> do
      inHead <- occursIn variable head'
      if inHead then pure True else anyOccurs arguments
    TupleTypeValue members -> anyOccurs members
    FunctionTypeValue _ inputs result -> do
      inInputs <- anyOccurs inputs
      if inInputs then pure True else occursIn variable result
    RestrictedType _ inner -> occursIn variable inner
    ReferenceTypeValue _ target -> occursIn variable target
    _ -> pure False
 where
  anyOccurs types = case types of
    [] -> pure False
    first : rest -> do
      found <- occursIn variable first
      if found then pure True else anyOccurs rest

mismatch :: Span -> Type -> Type -> Checker Type
mismatch spanValue expected actual = do
  resolvedExpected <- zonk expected
  resolvedActual <- zonk actual
  (expectedText, actualText) <- case collisionAware resolvedExpected resolvedActual of
    Just keys -> pure keys
    Nothing -> readablePair resolvedExpected resolvedActual
  report "E3001" spanValue ("expected " <> expectedText <> ", found " <> actualText)
    (borrowGuidance resolvedExpected resolvedActual)
  pure ErrorType

{-| When only a borrow separates the two types, the help names the operator that
    closes the gap. Pudu converts in neither direction on its own, so the reader
    needs to know which way to write it. -}
borrowGuidance :: Type -> Type -> Maybe Text
borrowGuidance expected actual = case (expected, actual) of
  (_, ReferenceTypeValue _ target)
    | sameShape expected target -> Just "dereference the borrow with * to read the value"
  (ReferenceTypeValue _ target, _)
    | sameShape target actual -> Just "borrow the value with & to pass a reference"
  _ -> Just "change the value, or change the declared type it must match"

{-| Compare without inference variables resolved further: the two types have
    already been zonked, so structural equality is the honest test. -}
sameShape :: Type -> Type -> Bool
sameShape = (==)

collisionAware :: Type -> Type -> Maybe (Text, Text)
collisionAware expected actual = case (expected, actual) of
  (NominalType left _, NominalType right _)
    | left /= right && nominalName left == nominalName right ->
        Just (nominalKey left, nominalKey right)
  _ -> Nothing

renderResolved :: Type -> Checker Text
renderResolved typeValue = zonk typeValue >>= fmap Text.concat . mapM readableType . tidyVariables . pure

{-| Two types read side by side, where one variable has one name. -}
readablePair :: Type -> Type -> Checker (Text, Text)
readablePair first second = case tidyVariables [first, second] of
  [one, other] -> (,) <$> readableType one <*> readableType other
  _ -> (,) <$> readableType first <*> readableType second

{-| A declared type's name, or the fields of a shape no program names. -}
readableOwner :: NominalId -> Checker Text
readableOwner identity = readableType (NominalType identity [])

readableType :: Type -> Checker Text
readableType = readableTypeWith lookupField

{-| Replace every solved inference variable throughout a type. -}
zonk :: Type -> Checker Type
zonk typeValue = do
  resolved <- shallow typeValue
  case resolved of
    NominalType name arguments -> NominalType name <$> mapM zonk arguments
    {-| An application whose constructor has been solved becomes that
        constructor carrying the arguments, so what a reader is shown is the
        type itself rather than the shape it was solved through. -}
    AppliedType head' arguments -> do
      solvedHead <- zonk head'
      solvedArgs <- mapM zonk arguments
      pure $ case solvedHead of
        NominalType name existing -> NominalType name (existing <> solvedArgs)
        _ -> AppliedType solvedHead solvedArgs
    TupleTypeValue members -> TupleTypeValue <$> mapM zonk members
    FunctionTypeRequiring asynchronous inputs required result ->
      (\zonkedInputs zonkedResult -> FunctionTypeRequiring asynchronous zonkedInputs required zonkedResult)
        <$> mapM zonk inputs <*> zonk result
    RestrictedType capabilities inner -> RestrictedType capabilities <$> zonk inner
    ReferenceTypeValue mutable target -> ReferenceTypeValue mutable <$> zonk target
    other -> pure other

{-| Follow a variable to whatever it currently stands for, one level deep. -}
shallow :: Type -> Checker Type
shallow typeValue = case typeValue of
  VariableType variable -> do
    solved <- resolveVariable variable
    case solved of
      Nothing -> pure typeValue
      Just found@(VariableType _) -> do
        {-| Point this variable at what the chain ends in.

            Solving `a` to `b` and then `b` to `c` leaves a chain, and every
            reader walked all of it. A variable per literal made the chains grow
            as a body did, so following one cost the literals before it: fifteen
            thousand asks over fifteen hundred statements became a hundred and
            twenty-eight million steps.

            Writing the end back where it was found means each link is followed
            once however many asks end in it. It is the same answer — the end of
            a chain does not change by being reached sooner — and the occurs
            check below is what says there is an end to reach. -}
        endpoint <- shallow found
        setVariable variable endpoint
        pure endpoint
      Just found -> pure found
  _ -> pure typeValue
