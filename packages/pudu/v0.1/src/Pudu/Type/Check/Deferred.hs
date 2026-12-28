{-| @Type.Check.Deferred — types the reads whose receiver was open when they were written. -}
module Pudu.Type.Check.Deferred
  ( finishWaits
  , settleWaits
  ) where

import Control.Monad (unless, when)
import Data.Foldable (for_)
import Data.Text (Text)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Expression)
import Pudu.Type.Check.Call (throughBorrow)
import Pudu.Type.Check.Iteration (iterationElement)
import Pudu.Type.Check.Method (methodScheme)
import Pudu.Type.Check.Operand (finishOperands)
import Pudu.Type.Check.Place (checkExclusiveReceiver, exclusiveInput)
import Pudu.Type.Check.Receiver (bindReceiver)
import Pudu.Type.Check.Rule (calledMemberType, callType, instantiate, joinedElement)
import Pudu.Type.Check.Subscript (indexedType, multiIndexedType)
import Pudu.Type.Env
  ( Checker
  , TypeWait (..)
  , WaitKind (..)
  , finalizeIntegerLiterals
  , hasErrorReport
  , forWaits
  , inScopeOf
  , recordExpression
  , recordMethodReceiver
  , report
  , requeueWait
  , takeWaits
  , warn
  )
import Pudu.Type.Unify (unify, zonk)
import Pudu.Type.Value (Type (..), integerType, stringType)

{-| How one kind of read is typed: with its receiver settled, and when nothing
    in the module settles it. -}
data WaitRule = WaitRule
  { whenSettled :: !(TypeWait -> Type -> Checker ())
  , whenOpen :: !Unsettled
  }

{-| An open receiver either leaves one type the read can have, or is refused. -}
data Unsettled
  = Assumed !(TypeWait -> Checker ())
  | Refused !(TypeWait -> Checker ())

waitRule :: WaitKind -> WaitRule
waitRule kind = case kind of
  MemberWait name receiver -> WaitRule
    (\wait held -> settledMember name receiver wait held >>= compareUse wait)
    (Refused (unknownReceiver name))
  IndexWait [index] position -> WaitRule
    (\wait held -> indexedType (waitSpan wait) held index position >>= givenTo wait)
    (Assumed (const (assumeInteger index)))
  IndexWait indices _ -> WaitRule
    (\wait held -> multiIndexedType (waitSpan wait) held indices >>= givenTo wait)
    (Assumed (const (pure ())))
  IterationWait -> WaitRule
    (\wait held -> iterationElement (waitSpan wait) held >>= givenTo wait)
    (Assumed (const (pure ())))
  JoinWait -> WaitRule
    (\wait held -> joinedElement (waitSpan wait) held)
    (Assumed (\wait -> () <$ unify (waitSpan wait) stringType (waitType wait)))
 where
  assumeInteger (at, index) = do
    held <- zonk index
    case held of
      VariableType _ -> () <$ unify at integerType held
      _ -> pure ()

{-| Type every queued read whose receiver has settled. Typing one may settle the
    receiver of another, so this repeats while any does. -}
settleWaits :: Checker ()
settleWaits = do
  settled <- settleOnce
  when settled settleWaits

settleOnce :: Checker Bool
settleOnce = or <$> (forWaits settleWait =<< takeWaits)

settleWait :: TypeWait -> Checker Bool
settleWait wait = do
  receiver <- throughBorrow (waitSpan wait) (waitType wait)
  case receiver of
    VariableType _ -> False <$ requeueWait wait
    _ -> True <$ inScopeOf wait (whenSettled (waitRule (waitKind wait)) wait receiver)

{-| Settle everything the module can, then answer what is left: a read with one
    possible type takes it, and a member of a type nothing states is reported.
    After another error the open type is usually its consequence. -}
finishWaits :: Checker ()
finishWaits = do
  settleAll
  _ <- takeWaits >>= forWaits assume
  settleAll
  left <- takeWaits
  failed <- hasErrorReport
  unless failed (for_ left refuse)
  finalizeIntegerLiterals
  finishOperands
 where
  settleAll = do
    settleWaits
    finalizeIntegerLiterals
    more <- settleOnce
    when more settleAll
  assume wait = case whenOpen (waitRule (waitKind wait)) of
    Assumed action -> action wait
    Refused _ -> requeueWait wait
  refuse wait = case whenOpen (waitRule (waitKind wait)) of
    Refused action -> action wait
    Assumed _ -> pure ()

givenTo :: TypeWait -> Type -> Checker ()
givenTo wait found = do
  recordExpression (waitSpan wait) found
  () <$ unify (waitSpan wait) (waitResult wait) found

unknownReceiver :: Text -> TypeWait -> Checker ()
unknownReceiver name wait =
  warn "W3008" (waitSpan wait)
    ("the type of the value " <> name <> " is read from is not known")
    (Just "write the type of the parameter or binding that holds it")

settledMember :: Text -> Maybe (Located Expression) -> TypeWait -> Type -> Checker Type
settledMember name called wait receiver = do
  method <- methodScheme at receiver name
  case method of
    Nothing -> calledMemberType called at receiver name
    Just scheme -> do
      instantiated <- instantiate at scheme
      case instantiated of
        FunctionTypeValue _ (self : _) _ -> do
          exclusive <- exclusiveInput self
          taken <- zonk self
          for_ called (\value -> recordMethodReceiver (locatedSpan value) (byValue taken))
          when exclusive (maybe unwrittenChange checkExclusiveReceiver called)
        _ -> pure ()
      bindReceiver at receiver instantiated
 where
  at = waitSpan wait
  unwrittenChange =
    report "E3122" at (name <> " changes the value it is read from, whose type is not written")
      (Just "write the type of the parameter or binding that holds it")
  byValue self = case self of
    ReferenceTypeValue _ _ -> False
    _ -> True

{-| Compare the member with how it was used. A use that called it is compared
    as a call, so defaults and required capabilities are answered there. -}
compareUse :: TypeWait -> Type -> Checker ()
compareUse wait member = do
  recordExpression at member
  use <- zonk (waitResult wait)
  case use of
    FunctionTypeValue _ arguments result -> do
      answer <- callType at member (map (at,) arguments)
      () <$ unify at result answer
    _ -> () <$ unify at use member
 where
  at = waitSpan wait
