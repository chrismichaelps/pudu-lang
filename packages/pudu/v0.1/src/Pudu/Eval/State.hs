{-| @Eval.State.Module — the state an evaluation carries, split by how often it changes -}
module Pudu.Eval.State
  ( Env (..)
  , Eval (..)
  , Evaluator (..)
  , Fixed (..)
  , Held (..)
  , Passage (..)
  , Prepared (..)
  , Unwind (..)
  , Watch (..)
  , changeFixed
  , settingMethods
  , envAudioStreamStore
  , envCallbackAncestry
  , envCallbackStore
  , envCarriedSums
  , envChildStore
  , envCompiledBodies
  , envConcurrentStore
  , envDesktopStore
  , envDropValue
  , envEffects
  , envForeignStore
  , envHandleStore
  , envIntegerKinds
  , envMethods
  , envNativeCallbacks
  , envPlace
  , envRecordFields
  , envSocketStore
  , envTally
  , envTlsStore
  , envVariantOwners
  , envVm
  , envVmRun
  ) where

import Data.IORef (IORef)
import Data.IntMap.Strict (IntMap)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import Data.Text (Text)
import qualified Data.Text as Text
import Data.Unique (Unique)
import GHC.IOArray (IOArray)
import Pudu.Diagnostic (Diagnostic)
import Pudu.Eval.AudioStream (AudioStreamStore)
import Pudu.Eval.Child (ChildStore)
import Pudu.Eval.Concurrent (ConcurrentStore)
import Pudu.Eval.Desktop (DesktopStore)
import Pudu.Eval.Handle (HandleStore)
import Pudu.Eval.Socket (SocketStore)
import Pudu.Eval.Tls (TlsStore)
import Pudu.Eval.Value (Frame, Value)
import Pudu.Eval.Vm.Tagged.Kind (CarriedSums)
import Pudu.Foreign.Callback.Native (NativeCallbackCache)
import Pudu.Foreign.CallbackStore (CallbackKey, CallbackStore)
import Pudu.Foreign.Ownership (ForeignStore)
import Pudu.Source (Span)

{-| @Eval.Env — what a call or a block changes: name-keyed frames, innermost
    first, and what they own. Every change copies the whole record, and a call
    makes several, so a field no call changes belongs in `Fixed`. -}
data Env = Env
  { envFrames :: ![Frame]
  , envFrameCount :: !Int
  {-| How many frames at the bottom of the stack belong to the program rather
      than to a call.

      Everything below this line is module scope: the root's declarations, each
      dependency's, and the built-ins. A name in one of them may be looked up by
      a key the source never spells — an implementation's `Owner.advance`, found
      from the type of a value the loop is holding — so those frames are kept
      whole by anything that narrows the stack. Everything above the line was
      pushed by a call or a block and holds only names somebody wrote. -}
  , envModuleDepth :: !Int
  , envDepth :: !Int
  , envScopes :: ![[Value]]
  {-| The slots of the compiled body now running, which its code reads and
      writes by position. Each call sets its own and restores its caller's. -}
  , envSlots :: !(Maybe (IOArray Int Value))
  {-| What each open scope owns, innermost first, newest entry first. -}
  , envDropScopes :: ![IORef [Held]]
  {-| Temporary operand scopes, innermost first. A call clears only its own
      operands when it hands them to a validated callee. -}
  , envTemporaryDrops :: ![IORef [Held]]
  , envFixed :: !Fixed
  }

{-| What a run settles before its entry starts, or changes rarely after. -}
data Fixed = Fixed
  { fixedMethods :: !(Map Text Value)
  {-| The same implementations by member name and then by the owner that
      provides it, so a call on a receiver forms no joined key. Set together
      with `fixedMethods`, by `settingMethods`. -}
  , fixedMembers :: Map Text (Map Text Value)
  , fixedVariantOwners :: !(Map Text Text)
  -- | The declared sums whose values the register VM carries in one slot.
  , fixedCarriedSums :: !CarriedSums
  {-| Each record type's fields, and each record-payload variant's, in the
      order the declaration lists them. A record value holds its fields in
      this order whatever order the literal wrote them in, so equality,
      ordering and rendering see one shape per value. -}
  , fixedRecordFields :: !(Map Text [Text])
  , fixedIntegerKinds :: !(Map Span Text)
  {-| Where to tally the work, when someone asked to see it.

      `Nothing` is the ordinary case and costs one comparison. A tally is not
      free, and a program that nobody asked to explain should not pay for the
      explanation. -}
  , fixedTally :: !(Maybe (IORef (Map Text Int)))
  , fixedEffects :: !Bool
  {-| Whether pure loop regions may run on the register VMs. Off, every loop
      runs in the evaluator, the reference the VMs are held to. -}
  , fixedVm :: !Bool
  {-| This run's identity for caches that live across loop entries, such as
      the tagged VM's plans. `Nothing` keeps nothing between entries. -}
  , fixedVmRun :: !(Maybe Unique)
  {-| Function bodies compiled to closures, by where the body starts, when this
      run compiles them. `Nothing` runs every body through the tree walker,
      which is what compile-time evaluation and every other run does. -}
  , fixedCompiledBodies :: !(Maybe (IORef (IntMap [(Span, Prepared)])))
  {-| Who is told of every statement a function runs, while someone is
      stopping the run. `Nothing` in every other run. -}
  , fixedWatch :: !(Maybe Watch)
  {-| Where a failure happened, as text for the program to report. Empty in a
      run that was given no sources to resolve positions with. -}
  , fixedPlace :: !(Diagnostic -> Text)
  , fixedHandleStore :: !HandleStore
  , fixedChildStore :: !ChildStore
  , fixedSocketStore :: !SocketStore
  , fixedTlsStore :: !TlsStore
  , fixedConcurrentStore :: !ConcurrentStore
  , fixedDesktopStore :: !DesktopStore
  , fixedAudioStreamStore :: !AudioStreamStore
  , fixedForeignStore :: !ForeignStore
  , fixedCallbackAncestry :: !(Set CallbackKey)
  , fixedNativeCallbacks :: !NativeCallbackCache
  , fixedCallbackStore :: !(CallbackStore Value Diagnostic)
  {-| How a value that needs drop is dropped, once the program implements
      `Drop`. `Nothing` keeps every scope free of drop bookkeeping. -}
  , fixedDropValue :: !(Maybe (Value -> Evaluator ()))
  }

{-| @Eval.Watch.Value — who is told where a run is, and the calls it is inside,
    innermost first. Reaching a statement answers the environment it goes on
    in, so whoever is told may hold the run and change what it holds. -}
data Watch = Watch
  { watchReached :: !([Passage] -> Env -> IO Env)
  , watchFailed :: !([Passage] -> Diagnostic -> Env -> IO ())
  , watchPassages :: ![Passage]
  }

{-| One call a watched run is inside. -}
data Passage = Passage
  { passageFunction :: !Text
  {-| The statement it is at, and the one it was at before. -}
  , passageAt :: !(Maybe Span)
  , passageBefore :: !(Maybe Span)
  {-| Whether the body is one expression rather than a block. -}
  , passageExpression :: !Bool
  }

{-| A function body ready to run. -}
data Prepared = Prepared
  {-| Where the body keeps its locals, parameters first, when it runs on slots. -}
  { preparedLayout :: !(Maybe (Map Text Int))
  {-| How many arguments the body takes when they can be written straight to
      its slots: it is not async and hands no parameter back to its caller. -}
  , preparedArity :: !(Maybe Int)
  , preparedCode :: !(Evaluator Value)
  }

{-| Replace the implementations, by key and by member. -}
settingMethods :: Map Text Value -> Fixed -> Fixed
settingMethods methods fixed = fixed{fixedMethods = methods, fixedMembers = membersOf methods}

{-| Implementations by member. A key is an owner, a dot and a member, and a
    member holds no dot, so the last dot tells them apart. -}
membersOf :: Map Text Value -> Map Text (Map Text Value)
membersOf methods = Map.fromListWith Map.union
  [ (member, Map.singleton (Text.dropEnd 1 owner) value)
  | (key, value) <- Map.toList methods
  , let (owner, member) = Text.breakOnEnd "." key
  , not (Text.null owner)
  ]

{-| Change what is fixed for the run, or for the part of it an action covers. -}
changeFixed :: (Fixed -> Fixed) -> Env -> Env
changeFixed change env = env{envFixed = change (envFixed env)}

envMethods :: Env -> Map Text Value
envMethods = fixedMethods . envFixed

envVariantOwners :: Env -> Map Text Text
envVariantOwners = fixedVariantOwners . envFixed

envCarriedSums :: Env -> CarriedSums
envCarriedSums = fixedCarriedSums . envFixed

envRecordFields :: Env -> Map Text [Text]
envRecordFields = fixedRecordFields . envFixed

envIntegerKinds :: Env -> Map Span Text
envIntegerKinds = fixedIntegerKinds . envFixed

envTally :: Env -> Maybe (IORef (Map Text Int))
envTally = fixedTally . envFixed

envEffects :: Env -> Bool
envEffects = fixedEffects . envFixed

envVm :: Env -> Bool
envVm = fixedVm . envFixed

envVmRun :: Env -> Maybe Unique
envVmRun = fixedVmRun . envFixed

envCompiledBodies :: Env -> Maybe (IORef (IntMap [(Span, Prepared)]))
envCompiledBodies = fixedCompiledBodies . envFixed

envPlace :: Env -> Diagnostic -> Text
envPlace = fixedPlace . envFixed

envHandleStore :: Env -> HandleStore
envHandleStore = fixedHandleStore . envFixed

envChildStore :: Env -> ChildStore
envChildStore = fixedChildStore . envFixed

envSocketStore :: Env -> SocketStore
envSocketStore = fixedSocketStore . envFixed

envTlsStore :: Env -> TlsStore
envTlsStore = fixedTlsStore . envFixed

envConcurrentStore :: Env -> ConcurrentStore
envConcurrentStore = fixedConcurrentStore . envFixed

envDesktopStore :: Env -> DesktopStore
envDesktopStore = fixedDesktopStore . envFixed

envAudioStreamStore :: Env -> AudioStreamStore
envAudioStreamStore = fixedAudioStreamStore . envFixed

envForeignStore :: Env -> ForeignStore
envForeignStore = fixedForeignStore . envFixed

envCallbackAncestry :: Env -> Set CallbackKey
envCallbackAncestry = fixedCallbackAncestry . envFixed

envNativeCallbacks :: Env -> NativeCallbackCache
envNativeCallbacks = fixedNativeCallbacks . envFixed

envCallbackStore :: Env -> CallbackStore Value Diagnostic
envCallbackStore = fixedCallbackStore . envFixed

envDropValue :: Env -> Maybe (Value -> Evaluator ())
envDropValue = fixedDropValue . envFixed

{-| An owned binding of a scope: a name read from the scope's frame when it
    ends, or the value of an earlier binding the same name shadowed. -}
data Held = HeldName !Text | HeldValue !Value

{-| @Eval.Unwind — a control transfer in flight.

    `return`, `break`, and `continue` are not values, so they travel as an
    unwind that the construct owning them catches: a call catches a return, a
    loop catches a break or a continue. This is what makes a `return` inside a
    nested block leave its function instead of becoming that block's value.

    A break and a continue carry the label they were written with, if any. A
    loop catches one addressed to it — by name, or by being the innermost when
    no name was given — and lets every other one keep travelling outward, which
    is exactly how leaving a loop from inside a nested one works. A break also
    carries the value the loop it leaves will produce; a break that named none
    carries unit. -}
data Unwind
  = ReturnUnwind !Value
  | BreakUnwind !(Maybe Text) !Value
  | ContinueUnwind !(Maybe Text)
  deriving stock (Eq, Show)

{-| Evaluation produces a value, transfers control, or aborts with one runtime
    diagnostic; there is no partial state to inspect afterwards. -}
data Eval a
  = Done !a !Env
  | Unwound !Unwind !Env
  | Aborted !Diagnostic

{-| @Eval.Evaluator — evaluation threaded through the environment, over `IO`.

    Evaluation performs effects: a program reads a file, writes to its output,
    and asks its environment questions. Running over `IO` is what lets it,
    rather than a second interpreter existing beside this one for the effectful
    half of the language.

    Compile-time evaluation runs the same interpreter with `envEffects` off, so
    a constant that tried to read a file is refused at the boundary rather than
    quietly performing the read while the compiler runs. -}
newtype Evaluator a = Evaluator (Env -> IO (Eval a))

instance Functor Evaluator where
  {-# INLINE fmap #-}
  fmap transform (Evaluator action) =
    Evaluator $ \env -> do
      outcome <- action env
      pure $ case outcome of
        Done value next -> Done (transform value) next
        Unwound transfer next -> Unwound transfer next
        Aborted stop -> Aborted stop

instance Applicative Evaluator where
  {-# INLINE pure #-}
  {-# INLINE (<*>) #-}
  pure value = Evaluator $ \env -> pure (Done value env)
  Evaluator leftAction <*> Evaluator rightAction =
    Evaluator $ \env -> do
      left <- leftAction env
      case left of
        Aborted stop -> pure (Aborted stop)
        Unwound transfer next -> pure (Unwound transfer next)
        Done transform afterLeft -> do
          right <- rightAction afterLeft
          pure $ case right of
            Aborted stop -> Aborted stop
            Unwound transfer next -> Unwound transfer next
            Done value afterRight -> Done (transform value) afterRight

instance Monad Evaluator where
  {-# INLINE (>>=) #-}
  Evaluator action >>= continue =
    Evaluator $ \env -> do
      outcome <- action env
      case outcome of
        Aborted stop -> pure (Aborted stop)
        Unwound transfer next -> pure (Unwound transfer next)
        Done value next -> let Evaluator continued = continue value in continued next
