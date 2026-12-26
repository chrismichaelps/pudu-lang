{-| @Pudu.Eval.Compile.Site — what the syntax of a call site settles -}
module Pudu.Eval.Compile.Site (callParts, directCallee, lendsExclusively, siteEntry) where

import Data.IORef (IORef, readIORef, writeIORef)
import Pudu.Eval.Call (CallNeeds, directEntry)
import Pudu.Eval.Call.Enter (Entry, entersDirectly)
import Pudu.Eval.Call.Path (qualifiedParts)
import Pudu.Eval.DeclaredOwner (declaredOwner)
import Pudu.Eval.Env (Eval (..), Evaluator (..))
import Pudu.Eval.MultiMap (multiMapWrapper)
import Pudu.Eval.Value (Closure)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Expression (..))

{-| The entry a call site uses, found by its first call and kept. A run that
    may not enter directly answers nothing without settling the site. -}
siteEntry :: CallNeeds -> Closure -> IORef (Maybe (Maybe Entry)) -> Int -> Evaluator (Maybe Entry)
siteEntry needs closure known given = Evaluator $ \env ->
  if not (entersDirectly env)
    then pure (Done Nothing env)
    else do
      held <- readIORef known
      case held of
        Just entry -> pure (Done entry env)
        Nothing -> do
          let Evaluator find = directEntry needs closure given
          outcome <- find env
          case outcome of
            Done entry _ -> writeIORef known (Just entry)
            _ -> pure ()
          pure outcome

{-| Whether a callee found in module scope is what the call machinery would
    reach. Member syntax keeps method dispatch unless it names a member of a
    module or a type by a name no built-in type shares, or its captured closure
    proves a transparent call to one of the MultiMap primitives. -}
directCallee :: Located Expression -> Closure -> Bool
directCallee (Located _ NameExpression{}) _ = True
directCallee (Located _ expression) closure = case (qualifiedParts expression, multiMapWrapper closure) of
  (_, Just _) -> True
  (Just (owner, _), _) -> declaredOwner owner == owner
  _ -> False

{-| Whether an argument lends a place exclusively. -}
lendsExclusively :: Located Expression -> Bool
lendsExclusively (Located _ expression) = case expression of
  UnaryExpression "&mut" _ -> True
  _ -> False

{-| The syntax the call machinery reads through `callEvaluate`: a member
    callee's receiver, or the callee itself, but never both. Compiling a member
    callee as well as its receiver compiled the receiver chain twice at every
    link, so a chain's cost doubled with every call in it. -}
callParts :: Located Expression -> [Located Expression] -> [Located Expression]
callParts callee arguments = calleeParts callee <> concatMap argumentParts arguments

{-| The part of a callee the call machinery evaluates. A member callee is
    dispatched from its receiver and is never read as an expression; a type
    application is read through its inner callee. -}
calleeParts :: Located Expression -> [Located Expression]
calleeParts callee@(Located _ expression) = case expression of
  MemberExpression target _ -> [target]
  TypeApplication inner _ -> calleeParts inner
  _ -> [callee]

{-| An argument, and what it lends when it is written `&` or `&mut`. -}
argumentParts :: Located Expression -> [Located Expression]
argumentParts argument@(Located _ expression) = case expression of
  UnaryExpression operator operand | operator == "&" || operator == "&mut" -> [argument, operand]
  _ -> [argument]
