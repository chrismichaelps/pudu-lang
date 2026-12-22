{-| @Type.Check.Deferred — types the members whose receiver was open when they were read. -}
module Pudu.Type.Check.Deferred
  ( settleMembers
  , requireMembers
  ) where

import Control.Monad (when)
import Data.Foldable (for_)
import Pudu.Type.Check.Call (throughBorrow)
import Pudu.Type.Check.Method (methodScheme)
import Pudu.Type.Check.Place (exclusiveInput)
import Pudu.Type.Check.Receiver (bindReceiver)
import Pudu.Type.Check.Rule (calledMemberType, callType, instantiate)
import Pudu.Type.Env
  ( Checker
  , MemberWait (..)
  , addMemberWait
  , recordExpression
  , recordMethodReceiver
  , report
  , takeMemberWaits
  )
import Pudu.Type.Unify (unify, zonk)
import Pudu.Type.Value (Type (..))

{-| Type every queued member whose receiver has settled. Typing one may settle
    the receiver of another, so this repeats while any does. -}
settleMembers :: Checker ()
settleMembers = do
  settled <- mapM settleMember =<< takeMemberWaits
  when (or settled) settleMembers

{-| Report every member still waiting: nothing later in the module can settle
    a type inside a declaration that has ended. -}
requireMembers :: Checker ()
requireMembers = do
  settleMembers
  waiting <- takeMemberWaits
  for_ waiting $ \wait ->
    report "E3120" (waitSpan wait)
      ("the type of the value " <> waitMember wait <> " is read from is not known")
      (Just "write the type of the parameter or binding that holds it")

settleMember :: MemberWait -> Checker Bool
settleMember wait = do
  receiver <- throughBorrow (waitType wait)
  case receiver of
    VariableType _ -> False <$ addMemberWait wait
    _ -> True <$ (compareUse wait =<< settledMember wait receiver)

settledMember :: MemberWait -> Type -> Checker Type
settledMember wait receiver = do
  method <- methodScheme at receiver (waitMember wait)
  case method of
    Nothing -> calledMemberType (waitReceiver wait) at receiver (waitMember wait)
    Just scheme -> do
      instantiated <- instantiate at scheme
      case instantiated of
        FunctionTypeValue _ (self : _) _ -> do
          exclusive <- exclusiveInput self
          when exclusive $
            report "E3083" at (waitMember wait <> " changes the value it is called on, whose type is not written")
              (Just "write the type of the parameter or binding that holds it")
          taken <- zonk self
          for_ (waitReceiver wait) (\value -> recordMethodReceiver value (byValue taken))
        _ -> pure ()
      bindReceiver at receiver instantiated
 where
  at = waitSpan wait
  byValue self = case self of
    ReferenceTypeValue _ _ -> False
    _ -> True

{-| Compare the member with how it was used. A use that called it is compared
    as a call, so defaults and required capabilities are answered there. -}
compareUse :: MemberWait -> Type -> Checker ()
compareUse wait member = do
  recordExpression at member
  use <- zonk (waitResult wait)
  case use of
    FunctionTypeValue _ arguments result -> do
      answer <- callType at member arguments
      () <$ unify at result answer
    _ -> () <$ unify at use member
 where
  at = waitSpan wait
