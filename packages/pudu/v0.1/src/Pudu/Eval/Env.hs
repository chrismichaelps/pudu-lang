{-| @Eval.Env.Module — owns evaluation state and abort diagnostics -}
module Pudu.Eval.Env
  ( Env (..)
  , Shared (..)
  , withShared
  , envMethods
  , envVariantOwners
  , envRecordFields
  , envIntegerKinds
  , envTally
  , envScopes
  , envEffects
  , envVm
  , envVmRun
  , envCompiledBodies
  , envHandleStore
  , envChildStore
  , envSocketStore
  , envTlsStore
  , envConcurrentStore
  , envDesktopStore
  , envAudioStreamStore
  , envForeignStore
  , envCallbackAncestry
  , envNativeCallbacks
  , envCallbackStore
  , envDropValue
  , Evaluator (..)
  , Eval (..)
  , Unwind (..)
  , abortAt
  , adoptChild
  , closeScope
  , insideScope
  , openScope
  , releaseChild
  , catchUnwind
  , ascend
  , bind
  , bindMethod
  , lookupMethod
  , callLimit
  , captureEnvironment
  , capturedFrames
  , markModuleScope
  , currentFrame
  , currentMethods
  , replaceMethods
  , currentConcurrentStore
  , currentDesktopStore
  , currentAudioStreamStore
  , currentCallbackAncestry
  , currentCallbackStore
  , currentForeignStore
  , currentHandleStore
  , currentChildStore
  , currentSocketStore
  , currentTlsStore
  , enterCall
  , withCaptured
  , admitCall
  , descend
  , effectsAdmitted
  , emptyEnv
  , integerKindAt
  , Held (..)
  , installDrops
  , dropping
  , ownsAt
  , registerOwned
  , registerOwnedValue
  , registerTemporaryValue
  , withTemporaryDrops
  , transferTemporaryDrops
  , ownedName
  , dropNow
  , adopt
  , adoptNames
  , releaseTemporary
  , scopedFrame
  , tally
  , withTally
  , withIntegerKinds
  , recordVariantOwner
  , variantOwner
  , recordFieldOrder
  , declaredFieldOrder
  , inDeclaredOrder
  , declaredOrder
  , inDeclaredRecord
  , performEffect
  , withoutEffects
  , expectBool
  , lookupName
  , compiledBodies
  , runtimeIO
  , enterSlots
  , readSlot
  , writeSlot
  , lookupLocal
  , lookupModule
  , popFrame
  , pushFrame
  , replaceFrame
  , update
  , updateExisting
  , withFrame
  , withNewFrame
  , unwind
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Comptime.Limits (callDepthLimit)
import Pudu.Eval.Concurrent (ConcurrentStore)
import Pudu.Eval.AudioStream (AudioStreamStore)
import Pudu.Eval.Desktop (DesktopStore)
import Pudu.Eval.Child (ChildStore)
import Pudu.Eval.Handle (HandleStore)
import Pudu.Diagnostic
  ( Diagnostic
  , Severity (Error)
  , diagnostic
  , mkDiagnosticCode
  , withHelp
  )
import Pudu.Diagnostic.Evaluation (callDepthCode, callDepthHelp, callDepthMessage)
import Pudu.Eval.Render (valueKind)
import Pudu.Eval.Socket (SocketStore)
import Pudu.Eval.Tls (TlsStore)
import Pudu.Eval.Frame (frameAssign, frameBind, frameLookup, frameSnapshot)
import Pudu.Eval.Value (Captured (..), Frame (..), Value (..))
import Pudu.Foreign.Callback.Native (NativeCallbackCache)
import Pudu.Foreign.CallbackStore (CallbackKey, CallbackStore)
import Pudu.Foreign.Ownership (ForeignStore)
import Data.IORef (IORef, modifyIORef', newIORef, readIORef, writeIORef)
import GHC.IOArray (IOArray, newIOArray, unsafeReadIOArray, unsafeWriteIOArray)
import Data.Set (Set)
import qualified Data.Set as Set
import Control.Monad (foldM, forM_, when)
import Data.Maybe (listToMaybe)
import Data.Unique (Unique)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Ownership (ownedBinderKind)
import Pudu.Source (Span)

{-| @Eval.Env — name-keyed frames, innermost first -}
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
  {-| The slots of the compiled body now running, which its code reads and
      writes by position. Each call sets its own and restores its caller's. -}
  , envSlots :: !(Maybe (IOArray Int Value))
  {-| What each open scope owns, innermost first, newest entry first. -}
  , envDropScopes :: ![IORef [Held]]
  {-| Temporary operand scopes, innermost first. A call clears only its own
      operands when it hands them to a validated callee. -}
  , envTemporaryDrops :: ![IORef [Held]]
  {-| What the run shares, reached by one step. -}
  , envShared :: !Shared
  }

{-| @Eval.Shared — what a call neither changes nor restores: the program's
    tables, the run's settings and its resource stores. The environment points
    to it, so entering a call copies only the fields a call changes. -}
data Shared = Shared
  { sharedMethods :: !(Map Text Value)
  , sharedVariantOwners :: !(Map Text Text)
  {-| Each record type's fields, and each record-payload variant's, in the
      order the declaration lists them. A record value holds its fields in
      this order whatever order the literal wrote them in, so equality,
      ordering and rendering see one shape per value. -}
  , sharedRecordFields :: !(Map Text [Text])
  , sharedIntegerKinds :: !(Map Span Text)
  {-| Where to tally the work, when someone asked to see it.

      `Nothing` is the ordinary case and costs one comparison. A tally is not
      free, and a program that nobody asked to explain should not pay for the
      explanation. -}
  , sharedTally :: !(Maybe (IORef (Map Text Int)))
  , sharedScopes :: ![[Value]]
  , sharedEffects :: !Bool
  {-| Whether pure loop regions may run on the register VMs. Off, every loop
      runs in the evaluator, the reference the VMs are held to. -}
  , sharedVm :: !Bool
  {-| This run's identity for caches that live across loop entries, such as
      the tagged VM's plans. `Nothing` keeps nothing between entries. -}
  , sharedVmRun :: !(Maybe Unique)
  {-| Function bodies compiled to closures, by the span of the body, when this
      run compiles them. `Nothing` runs every body through the tree walker,
      which is what compile-time evaluation and every other run does. -}
  , sharedCompiledBodies :: !(Maybe (IORef (Map Span (Evaluator Value))))
  , sharedHandleStore :: !HandleStore
  , sharedChildStore :: !ChildStore
  , sharedSocketStore :: !SocketStore
  , sharedTlsStore :: !TlsStore
  , sharedConcurrentStore :: !ConcurrentStore
  , sharedDesktopStore :: !DesktopStore
  , sharedAudioStreamStore :: !AudioStreamStore
  , sharedForeignStore :: !ForeignStore
  , sharedCallbackAncestry :: !(Set CallbackKey)
  , sharedNativeCallbacks :: !NativeCallbackCache
  , sharedCallbackStore :: !(CallbackStore Value Diagnostic)
  {-| How a value that needs drop is dropped, once the program implements
      `Drop`. `Nothing` keeps every scope free of drop bookkeeping. -}
  , sharedDropValue :: !(Maybe (Value -> Evaluator ()))
  }

{-| The environment with what the run shares changed. -}
withShared :: (Shared -> Shared) -> Env -> Env
withShared change env = env{envShared = change (envShared env)}

envMethods :: Env -> Map Text Value
envMethods = sharedMethods . envShared

envVariantOwners :: Env -> Map Text Text
envVariantOwners = sharedVariantOwners . envShared

envRecordFields :: Env -> Map Text [Text]
envRecordFields = sharedRecordFields . envShared

envIntegerKinds :: Env -> Map Span Text
envIntegerKinds = sharedIntegerKinds . envShared

envTally :: Env -> Maybe (IORef (Map Text Int))
envTally = sharedTally . envShared

envScopes :: Env -> [[Value]]
envScopes = sharedScopes . envShared

envEffects :: Env -> Bool
envEffects = sharedEffects . envShared

envVm :: Env -> Bool
envVm = sharedVm . envShared

envVmRun :: Env -> Maybe Unique
envVmRun = sharedVmRun . envShared

envCompiledBodies :: Env -> Maybe (IORef (Map Span (Evaluator Value)))
envCompiledBodies = sharedCompiledBodies . envShared

envHandleStore :: Env -> HandleStore
envHandleStore = sharedHandleStore . envShared

envChildStore :: Env -> ChildStore
envChildStore = sharedChildStore . envShared

envSocketStore :: Env -> SocketStore
envSocketStore = sharedSocketStore . envShared

envTlsStore :: Env -> TlsStore
envTlsStore = sharedTlsStore . envShared

envConcurrentStore :: Env -> ConcurrentStore
envConcurrentStore = sharedConcurrentStore . envShared

envDesktopStore :: Env -> DesktopStore
envDesktopStore = sharedDesktopStore . envShared

envAudioStreamStore :: Env -> AudioStreamStore
envAudioStreamStore = sharedAudioStreamStore . envShared

envForeignStore :: Env -> ForeignStore
envForeignStore = sharedForeignStore . envShared

envCallbackAncestry :: Env -> Set CallbackKey
envCallbackAncestry = sharedCallbackAncestry . envShared

envNativeCallbacks :: Env -> NativeCallbackCache
envNativeCallbacks = sharedNativeCallbacks . envShared

envCallbackStore :: Env -> CallbackStore Value Diagnostic
envCallbackStore = sharedCallbackStore . envShared

envDropValue :: Env -> Maybe (Value -> Evaluator ())
envDropValue = sharedDropValue . envShared

{-| An owned binding of a scope: a name read from the scope's frame when it
    ends, or the value of an earlier binding the same name shadowed. -}
data Held = HeldName !Text | HeldValue !Value

currentHandleStore :: Evaluator HandleStore
currentHandleStore = Evaluator $ \env -> pure (Done (envHandleStore env) env)

currentChildStore :: Evaluator ChildStore
currentChildStore = Evaluator $ \env -> pure (Done (envChildStore env) env)

currentSocketStore :: Evaluator SocketStore
currentSocketStore = Evaluator $ \env -> pure (Done (envSocketStore env) env)

currentTlsStore :: Evaluator TlsStore
currentTlsStore = Evaluator $ \env -> pure (Done (envTlsStore env) env)

currentConcurrentStore :: Evaluator ConcurrentStore
currentConcurrentStore = Evaluator $ \env -> pure (Done (envConcurrentStore env) env)

currentDesktopStore :: Evaluator DesktopStore
currentDesktopStore = Evaluator $ \env -> pure (Done (envDesktopStore env) env)

currentAudioStreamStore :: Evaluator AudioStreamStore
currentAudioStreamStore = Evaluator $ \env -> pure (Done (envAudioStreamStore env) env)

currentCallbackAncestry :: Evaluator (Set CallbackKey)
currentCallbackAncestry = Evaluator $ \env -> pure (Done (envCallbackAncestry env) env)

currentCallbackStore :: Evaluator (CallbackStore Value Diagnostic)
currentCallbackStore = Evaluator $ \env -> pure (Done (envCallbackStore env) env)

currentForeignStore :: Evaluator ForeignStore
currentForeignStore = Evaluator $ \env -> pure (Done (envForeignStore env) env)

{-| Open a structured task scope. Every child started inside it is recorded so
    the scope can join them before it yields. -}
openScope :: Evaluator ()
openScope = Evaluator $ \env -> pure (Done () (withShared (\shared -> shared{sharedScopes = [] : envScopes env}) env))

{-| Close the innermost scope, returning the children it started in the order
    they were started. Deterministic order is what makes failure selection
    predictable rather than a race. -}
closeScope :: Evaluator [Value]
closeScope =
  Evaluator $ \env -> pure $ case envScopes env of
    [] -> Done [] env
    children : rest -> Done (reverse children) (withShared (\shared -> shared{sharedScopes = rest}) env)

{-| Record a child in the innermost open scope, if any. A task started outside
    every scope stays cold, which is what keeps a detached task impossible. -}
adoptChild :: Value -> Evaluator ()
adoptChild child =
  Evaluator $ \env -> pure $ case envScopes env of
    [] -> Done () env
    children : rest -> Done () (withShared (\shared -> shared{sharedScopes = (child : children) : rest}) env)

{-| Drop a child from the innermost scope because it was awaited explicitly, so
    the scope does not run it a second time at exit. -}
releaseChild :: Value -> Evaluator ()
releaseChild child =
  Evaluator $ \env -> pure $ case envScopes env of
    [] -> Done () env
    children : rest -> Done () (withShared (\shared -> shared{sharedScopes = filter (/= child) children : rest}) env)

insideScope :: Evaluator Bool
insideScope = Evaluator $ \env -> pure (Done (not (null (envScopes env))) env)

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

{-| Run an effect, when the environment admits effects at all.

    Compile-time evaluation does not: a constant is folded while the compiler
    runs, and letting it read a file would make compilation depend on the world
    the compiler happened to be in. The refusal names the boundary rather than
    the operation, because every operation behind it is refused for one
    reason. -}
performEffect :: Diagnostic -> IO a -> Evaluator a
performEffect refusal action =
  Evaluator $ \env ->
    if envEffects env
      then do
        value <- action
        pure (Done value env)
      else pure (Aborted refusal)

{-| Whether the environment admits effects. -}
effectsAdmitted :: Evaluator Bool
effectsAdmitted = Evaluator $ \env -> pure (Done (envEffects env) env)

{-| Run an action with effects denied, whatever the caller admitted. -}
withoutEffects :: Evaluator a -> Evaluator a
withoutEffects (Evaluator action) =
  Evaluator $ \env -> do
    outcome <- action (withShared (\shared -> shared{sharedEffects = False}) env)
    pure $ case outcome of
      Done value next -> Done value (withShared (\shared -> shared{sharedEffects = envEffects env}) next)
      Unwound transfer next -> Unwound transfer (withShared (\shared -> shared{sharedEffects = envEffects env}) next)
      Aborted stop -> Aborted stop

{-| Start a control transfer. It travels outward until a construct catches it. -}
unwind :: Unwind -> Evaluator a
unwind transfer = Evaluator $ \env -> pure (Unwound transfer env)

{-| Catch a control transfer at the construct that owns it. A transfer this
    construct does not own is returned so the caller can pass it along. -}
catchUnwind :: Evaluator a -> Evaluator (Either Unwind a)
catchUnwind (Evaluator action) =
  Evaluator $ \env -> do
    outcome <- action env
    pure $ case outcome of
      Done value next -> Done (Right value) next
      Unwound transfer next -> Done (Left transfer) next
      Aborted stop -> Aborted stop

emptyEnv
  :: HandleStore
  -> ChildStore
  -> SocketStore
  -> TlsStore
  -> ConcurrentStore
  -> DesktopStore
  -> AudioStreamStore
  -> ForeignStore
  -> CallbackStore Value Diagnostic
  -> NativeCallbackCache
  -> Env
emptyEnv handles children sockets secured concurrent desktop audioStreams foreignStore callbackStore nativeCallbacks =
  Env
    { envFrames = [MapFrame Map.empty]
    , envFrameCount = 1
    , envModuleDepth = 0
    , envDepth = 0
    , envSlots = Nothing
    , envDropScopes = []
    , envTemporaryDrops = []
    , envShared = Shared
        { sharedMethods = Map.empty
        , sharedVariantOwners = Map.empty
        , sharedRecordFields = Map.empty
        , sharedIntegerKinds = Map.empty
        , sharedTally = Nothing
        , sharedScopes = []
        , sharedEffects = True
        , sharedVm = True
        , sharedVmRun = Nothing
        , sharedCompiledBodies = Nothing
        , sharedHandleStore = handles
        , sharedChildStore = children
        , sharedSocketStore = sockets
        , sharedTlsStore = secured
        , sharedConcurrentStore = concurrent
        , sharedDesktopStore = desktop
        , sharedAudioStreamStore = audioStreams
        , sharedForeignStore = foreignStore
        , sharedCallbackAncestry = Set.empty
        , sharedNativeCallbacks = nativeCallbacks
        , sharedCallbackStore = callbackStore
        , sharedDropValue = Nothing
        }
    }

bind :: Text -> Value -> Evaluator ()
bind name value =
  Evaluator $ \env -> case envFrames env of
    [] -> pure (Done () env{envFrames = [MapFrame (Map.singleton name value)], envFrameCount = 1})
    current : rest -> do
      bound <- frameBind name value current
      pure (Done () env{envFrames = bound : rest})

{-| Assignment writes the binding where it was declared rather than creating a
    new one in the innermost frame. Returns True if the name was found and updated,
    False if no frame contained the binding. -}
updateExisting :: Text -> Value -> Evaluator Bool
{-# INLINE updateExisting #-}
updateExisting name value = Evaluator $ \env -> do
  updated <- go (envFrames env)
  pure $ case updated of
    MissingBinding -> Done False env
    WrittenInPlace -> Done True env
    RebuiltFrames updatedFrames -> Done True env{envFrames = updatedFrames}
 where
  -- One walk of each frame: a frame that does not bind the name answers
  -- nothing, and one that does is written in the same descent.
  go frames = case frames of
    [] -> pure MissingBinding
    current : rest -> do
      assigned <- frameAssign name value current
      case assigned of
        Just replaced -> pure $ case current of
          MapFrame _ -> RebuiltFrames (replaced : rest)
          CellFrame _ -> WrittenInPlace
          SlotFrame{} -> WrittenInPlace
        Nothing -> do
          updated <- go rest
          pure $ case updated of
            RebuiltFrames changed -> RebuiltFrames (current : changed)
            other -> other

data FrameChange = MissingBinding | WrittenInPlace | RebuiltFrames [Frame]

{-| Assignment writes the binding where it was declared rather than creating a
    new one in the innermost frame. -}
update :: Text -> Value -> Evaluator ()
update name value = updateExisting name value >> pure ()

{-| Find a name: lexically first, then among the program's implementations.

    The two namespaces are separate because their scoping rules are opposite. A
    function belongs to the module that declared it, and a module's own name
    must win over another module's. An **implementation is global** — a fact
    about a type and a trait, true everywhere in a program once it exists
    anywhere in it, which is what the orphan rule is for — so it cannot live in
    a frame that only the module declaring it can see. Keeping impls out of the
    frame stack is what lets a library's adapter dispatch to a program's own
    type, which was linked long after the library was. -}
{-| Run an action that is the runtime's own bookkeeping rather than an effect
    the program asked for, so it is never refused for lack of effects. -}
runtimeIO :: IO a -> Evaluator a
runtimeIO action = Evaluator $ \env -> do
  value <- action
  pure (Done value env)

{-| Run a compiled body on slots: the frame its parameters were bound in
    becomes its slot frame, laid out as given, and its code reads and writes
    those slots by position until it finishes, however it finishes. -}
enterSlots :: Map Text Int -> Evaluator a -> Evaluator a
enterSlots layout (Evaluator action) = Evaluator $ \env -> do
  slots <- newIOArray (0, max 0 (Map.size layout - 1)) UnitValue
  extra <- newIORef Map.empty
  (frames, frameCount) <- case envFrames env of
    MapFrame parameters : rest -> do
      -- A parameter is placed by the layout; anything else bound with them
      -- stays reachable by name. One pass does both.
      leftover <- Map.foldrWithKey (place slots) (pure Map.empty) parameters
      writeIORef extra leftover
      pure (SlotFrame layout slots extra : rest, envFrameCount env)
    other -> pure (SlotFrame layout slots extra : other, envFrameCount env + 1)
  outcome <- action env{envFrames = frames, envFrameCount = frameCount, envSlots = Just slots}
  pure $ case outcome of
    Done value next -> Done value next{envSlots = envSlots env}
    Unwound transfer next -> Unwound transfer next{envSlots = envSlots env}
    Aborted stop -> Aborted stop
 where
  place slots name value rest = case Map.lookup name layout of
    Just at -> unsafeWriteIOArray slots at value >> rest
    Nothing -> Map.insert name value <$> rest

{-| The value at a position of the running body's slots. -}
readSlot :: Int -> Evaluator Value
readSlot position = Evaluator $ \env -> case envSlots env of
  Just slots -> do
    value <- unsafeReadIOArray slots position
    pure (Done value env)
  Nothing -> pure (Done UnitValue env)

{-| Write a position of the running body's slots. -}
writeSlot :: Int -> Value -> Evaluator ()
writeSlot position value = Evaluator $ \env -> case envSlots env of
  Just slots -> do
    unsafeWriteIOArray slots position value
    pure (Done () env)
  Nothing -> pure (Done () env)

{-| Where this run keeps compiled bodies, when it compiles them. -}
compiledBodies :: Evaluator (Maybe (IORef (Map Span (Evaluator Value))))
compiledBodies = Evaluator $ \env -> pure (Done (envCompiledBodies env) env)

lookupName :: Text -> Evaluator (Maybe Value)
{-# INLINE lookupName #-}
lookupName name =
  Evaluator $ \env -> do
    {-| Counted here rather than at the call sites, because every way a name is
        reached goes through this one search and a reader wants the total. -}
    case envTally env of
      Nothing -> pure ()
      Just counters -> modifyIORef' counters (Map.insertWith (+) "name lookup" 1)
    found <- search (envFrames env)
    pure (Done (maybe (Map.lookup name (envMethods env)) Just found) env)
 where
  search frames = case frames of
    [] -> pure Nothing
    current : rest -> do
      here <- frameLookup name current
      case here of
        Just _ -> pure here
        Nothing -> search rest

{-| A name bound by a call or a block, ignoring module scope.

    A dotted read like `point.x` first asks whether `point.x` names a linked
    module's member, a search through every module's frame that fails for a
    local value. A value's own name never contains a dot, so when the first
    segment is a local the dotted search cannot be what the reader meant and is
    skipped. Before module scope is marked nothing counts as local. -}
lookupLocal :: Text -> Evaluator (Maybe Value)
lookupLocal name = Evaluator $ \env -> do
  found <- search (localCount env) (envFrames env)
  pure (Done found env)
 where
  localCount env
    | envModuleDepth env <= 0 = 0
    | otherwise = envFrameCount env - envModuleDepth env
  search remaining frames
    | remaining <= 0 = pure Nothing
    | otherwise = case frames of
        [] -> pure Nothing
        current : rest -> do
          here <- frameLookup name current
          case here of
            Just _ -> pure here
            Nothing -> search (remaining - 1) rest

{-| A name bound in module scope, ignoring every frame a call or block pushed.
    Before module scope is marked nothing is answered, since then no frame can
    be told apart as the module's. -}
lookupModule :: Text -> Evaluator (Maybe Value)
lookupModule name = Evaluator $ \env -> do
  found <- answer env
  pure (Done found env)
 where
  answer env
    | envModuleDepth env <= 0 = pure Nothing
    | otherwise = search (drop (envFrameCount env - envModuleDepth env) (envFrames env))
  search frames = case frames of
    [] -> pure Nothing
    current : rest -> do
      here <- frameLookup name current
      case here of
        Just _ -> pure here
        Nothing -> search rest

{-| The implementation a type provides under this name, and nothing else.

    A method call on a receiver asks this rather than `lookupName`. The frames
    also hold every name an import made, and an alias spelled like a type —
    `import Std.Bytes as Bytes` — binds `Bytes.toText` there. Searching them
    for a method dispatched a built-in type's method to whichever module some
    other file had imported under that name. -}
lookupMethod :: Text -> Evaluator (Maybe Value)
lookupMethod name = Evaluator $ \env -> pure (Done (Map.lookup selected (envMethods env)) env)
 where
  selected = case Text.splitOn "::" name of
    [owner, provider, member] | Just receiver <- Text.stripSuffix "." owner ->
      provider <> "." <> receiver <> "." <> member
    _ -> name

{-| Record an implementation's method, where every module can reach it. -}
bindMethod :: Text -> Value -> Evaluator ()
bindMethod name value =
  Evaluator $ \env -> pure (Done () (withShared (\shared -> shared{sharedMethods = Map.insert name value (envMethods env)}) env))

{-| Every implementation the program has so far.

    Read so a module that has just been loaded can tell which methods are its
    own — the ones that were not there before it loaded — and give them the
    environment it was declared in. -}
currentMethods :: Evaluator (Map Text Value)
currentMethods = Evaluator $ \env -> pure (Done (envMethods env) env)

{-| Replace the implementations with a rewritten set.

    Used once per module, to scope the methods that module declared. Nothing
    else rewrites them: an implementation is a fact about a type and a trait,
    and the only thing that changes about one after it is recorded is which
    environment its body reads names in. -}
replaceMethods :: Map Text Value -> Evaluator ()
replaceMethods methods =
  Evaluator $ \env -> pure (Done () (withShared (\shared -> shared{sharedMethods = methods}) env))

{-| Record which sum a variant belongs to.

    A runtime value names the variant it is, not the type that declares it, and
    an implementation is written for the type. Without this, asking whether a
    `Cons` is a sequence looks for `Cons.begin` and finds nothing, while the
    implementation the program wrote sits under `List`. -}
recordVariantOwner :: Text -> Text -> Evaluator ()
recordVariantOwner variant owner =
  Evaluator $ \env ->
    pure (Done () (withShared (\shared -> shared{sharedVariantOwners = Map.insert variant owner (envVariantOwners env)}) env))

{-| What inference settled on for the literal written at this span.

    A literal written without a suffix is not a platform `Int` merely because it
    was written plainly: `let count: Int8 = 127` makes it an `Int8`, and so does
    passing it to a parameter declared one. Only the checker knows, so it says
    here, and building the literal any other way is what let a value outgrow the
    width its declaration promised without a word. -}
{-| Count one unit of work, when the work is being counted.

    The name is the thing being counted, not where it happened: a reader asking
    where the time goes wants "how many name lookups", not a line number, and a
    per-site tally would cost more than the work it measures. -}
tally :: Text -> Evaluator ()
tally what =
  Evaluator $ \env -> do
    case envTally env of
      Nothing -> pure ()
      Just counters -> modifyIORef' counters (Map.insertWith (+) what 1)
    pure (Done () env)

{-| Run an action with the work counted, and answer with the tally. -}
withTally :: Evaluator a -> Evaluator (a, Map Text Int)
withTally (Evaluator action) =
  Evaluator $ \env -> do
    counters <- newIORef Map.empty
    outcome <- action (withShared (\shared -> shared{sharedTally = Just counters}) env)
    collected <- readIORef counters
    pure $ case outcome of
      Done value next -> Done (value, collected) (withShared (\shared -> shared{sharedTally = envTally env}) next)
      Unwound transfer next -> Unwound transfer (withShared (\shared -> shared{sharedTally = envTally env}) next)
      {-| An abort carries a diagnostic and no environment, so there is nothing
          to restore and nothing to count. Leaving it out made this a crash
          rather than the diagnostic the reader was owed. -}
      Aborted reported -> Aborted reported

withIntegerKinds :: Map Span Text -> Evaluator ()
withIntegerKinds kinds =
  Evaluator $ \env -> pure (Done () (withShared (\shared -> shared{sharedIntegerKinds = kinds}) env))

{-| Run drops at the end of every scope from here on. -}
installDrops :: (Value -> Evaluator ()) -> Evaluator ()
installDrops release = Evaluator $ \env -> pure (Done () (withShared (\shared -> shared{sharedDropValue = Just release}) env))

dropping :: Evaluator Bool
dropping = Evaluator $ \env -> pure (Done (maybe False (const True) (envDropValue env)) env)

{-| Whether checking marked the binder or statement at this span as owning a
    value that needs drop. -}
ownsAt :: Span -> Evaluator Bool
ownsAt spanValue = (== Just ownedBinderKind) <$> integerKindAt spanValue

{-| The innermost scope owns the binding just made under this name. A binding
    it already owned under the name is kept by value, since the name now reads
    the new one. -}
registerOwned :: Text -> Evaluator ()
registerOwned name = Evaluator $ \env -> case (envDropScopes env, envFrames env) of
  (scope : _, frame : _) -> do
    held <- readIORef scope
    shadowed <- if any (named name) held then frameLookup name frame else pure Nothing
    let kept = map (\entry -> if named name entry then maybe entry HeldValue shadowed else entry) held
    writeIORef scope (HeldName name : kept)
    pure (Done () env)
  _ -> pure (Done () env)
 where
  named wanted entry = case entry of
    HeldName found -> found == wanted
    HeldValue _ -> False

{-| Keep an owned expression result in the innermost cleanup scope until a
    containing value or a call takes ownership of it. -}
registerOwnedValue :: Span -> Value -> Evaluator ()
registerOwnedValue at value = do
  active <- dropping
  when active $ do
    owns <- ownsAt at
    when owns (registerTemporaryValue value)

registerTemporaryValue :: Value -> Evaluator ()
registerTemporaryValue value = do
  active <- dropping
  when active $ Evaluator $ \env -> case envTemporaryDrops env of
    scope : _ -> do
      modifyIORef' scope (HeldValue value :)
      pure (Done () env)
    [] -> pure (Done () env)

{-| Run an expression with a cleanup scope for temporary owned operands. A
    successful enclosing operation clears the scope at its ownership handoff;
    every other exit drops the still-held operands in reverse evaluation order. -}
withTemporaryDrops :: Evaluator a -> Evaluator a
withTemporaryDrops (Evaluator action) = Evaluator $ \env -> case envDropValue env of
  Nothing -> action env
  Just release -> do
    scope <- newIORef []
    let entered = env
          { envDropScopes = scope : envDropScopes env
          , envTemporaryDrops = scope : envTemporaryDrops env
          }
        leave next = next
          { envDropScopes = drop 1 (envDropScopes next)
          , envTemporaryDrops = drop 1 (envTemporaryDrops next)
          }
    outcome <- action entered
    case outcome of
      Done value next -> do
        cleaned <- dropScope release scope next False
        pure $ case cleaned of
          Right after -> Done value (leave after)
          Left stop -> Aborted stop
      Unwound transfer next -> do
        cleaned <- dropScope release scope next False
        pure $ case cleaned of
          Right after -> Unwound transfer (leave after)
          Left stop -> Aborted stop
      Aborted stop -> do
        cleaned <- dropScope release scope entered True
        pure (Aborted (either id (const stop) cleaned))

{-| Hand the innermost temporary values to the value or callable just made. -}
transferTemporaryDrops :: Evaluator ()
transferTemporaryDrops = Evaluator $ \env -> case envTemporaryDrops env of
  scope : _ -> writeIORef scope [] >> pure (Done () env)
  [] -> pure (Done () env)

{-| Whether the nearest scope binding this name owns its value. -}
ownedName :: Text -> Evaluator Bool
ownedName name = Evaluator $ \env -> do
  held <- mapM readIORef (envDropScopes env)
  pure (Done (any (any isNamed) held) env)
 where
  isNamed entry = case entry of
    HeldName found -> found == name
    HeldValue _ -> False

{-| A binding just made owns its value when checking marked its binder. -}
adopt :: Located Text -> Evaluator ()
adopt name = adoptNames [name]

{-| The bindings a pattern or a parameter list just made, owned where marked. -}
adoptNames :: [Located Text] -> Evaluator ()
adoptNames names = do
  active <- dropping
  when active $ forM_ names $ \(Located at name) -> do
    owns <- ownsAt at
    when owns (registerOwned name)

{-| A statement's value that checking marked as owned is dropped where the
    statement ends. -}
releaseTemporary :: Span -> Value -> Evaluator ()
releaseTemporary at value = do
  active <- dropping
  when active $ do
    owns <- ownsAt at
    when owns (dropNow value)

{-| Drop a value now: a temporary nothing took, or an owned value replaced. -}
dropNow :: Value -> Evaluator ()
dropNow value = Evaluator $ \env -> case envDropValue env of
  Nothing -> pure (Done () env)
  Just release -> let Evaluator run = release value in run env

{-| Run in a new innermost frame, answering its final bindings beside the
    result. While drops run, the frame holds cells so a stop still sees the
    values moves and assignments left, and every outcome drops what the scope
    owns in reverse order before the frame closes. A stop raised while the
    scope is being cleaned up after another stop is the one reported. -}
scopedFrame :: [(Text, Value)] -> Evaluator a -> Evaluator (a, Map Text Value)
scopedFrame bindings (Evaluator action) = Evaluator $ \env -> case envDropValue env of
  Nothing -> do
    outcome <- action env{envFrames = MapFrame (Map.fromList bindings) : envFrames env, envFrameCount = envFrameCount env + 1}
    case outcome of
      Done value next -> do
        final <- maybe (pure Map.empty) frameSnapshot (listToMaybe (envFrames next))
        pure (Done (value, final) (dropInnermostFrame next))
      Unwound transfer next -> pure (Unwound transfer (dropInnermostFrame next))
      Aborted stop -> pure (Aborted stop)
  Just release -> do
    cells <- traverse newIORef (Map.fromList bindings) >>= newIORef
    scope <- newIORef []
    let entered = env{envFrames = CellFrame cells : envFrames env, envFrameCount = envFrameCount env + 1, envDropScopes = scope : envDropScopes env}
        leave next = (dropInnermostFrame next){envDropScopes = drop 1 (envDropScopes next)}
    outcome <- action entered
    case outcome of
      Done value next -> do
        final <- maybe (pure Map.empty) frameSnapshot (listToMaybe (envFrames next))
        cleaned <- dropScope release scope next False
        pure $ case cleaned of
          Right after -> Done (value, final) (leave after)
          Left stop -> Aborted stop
      Unwound transfer next -> do
        cleaned <- dropScope release scope next False
        pure $ case cleaned of
          Right after -> Unwound transfer (leave after)
          Left stop -> Aborted stop
      Aborted stop -> do
        cleaned <- dropScope release scope entered True
        pure (Aborted (either id (const stop) cleaned))

{-| Drop what a scope owns, newest first. Once one drop stops, the rest still
    run, and a second stop ends the cleanup. -}
dropScope :: (Value -> Evaluator ()) -> IORef [Held] -> Env -> Bool -> IO (Either Diagnostic Env)
dropScope release scope env stopping = do
  held <- readIORef scope
  writeIORef scope []
  current <- maybe (pure Map.empty) frameSnapshot (listToMaybe (envFrames env))
  let values = [value | entry <- held, Just value <- [heldValue current entry]]
  go values env stopping Nothing
 where
  heldValue current entry = case entry of
    HeldName name -> Map.lookup name current
    HeldValue value -> Just value
  go values at alreadyStopped first = case values of
    [] -> pure (maybe (Right at) Left first)
    value : rest -> do
      let Evaluator run = release value
      outcome <- run at{envDepth = 0}
      case outcome of
        Done () next -> go rest next{envDepth = envDepth at} alreadyStopped first
        Unwound _ next -> go rest next{envDepth = envDepth at} alreadyStopped first
        Aborted stop
          | alreadyStopped -> pure (Left stop)
          | otherwise -> go rest at True (Just stop)

integerKindAt :: Span -> Evaluator (Maybe Text)
integerKindAt spanValue =
  Evaluator $ \env -> pure (Done (Map.lookup spanValue (envIntegerKinds env)) env)

recordFieldOrder :: Text -> [Text] -> Evaluator ()
recordFieldOrder owner fields =
  Evaluator $ \env ->
    pure (Done () (withShared (\shared -> shared{sharedRecordFields = Map.insert owner fields (envRecordFields env)}) env))

declaredFieldOrder :: Text -> Evaluator (Maybe [Text])
declaredFieldOrder owner =
  Evaluator $ \env -> pure (Done (Map.lookup owner (envRecordFields env)) env)

{-| Written fields rearranged into the declared order. Evaluation already
    happened in written order; only the stored order changes. Fields that are
    not exactly the declared set are left alone, since then the name found
    belongs to some other type. -}
{-| A constructed record with its fields in declaration order, found by its
    owner or, for a construction spelled through an alias, the owner's own
    name. Any other value is returned as it is. -}
declaredOrder :: Value -> Evaluator Value
declaredOrder value = case value of
  RecordValue owner fields -> do
    declared <- declaredFieldOrder owner
    found <- maybe (declaredFieldOrder (last (Text.splitOn "." owner))) (pure . Just) declared
    pure (RecordValue owner (inDeclaredOrder found fields))
  other -> pure other

{-| `declaredOrder` against a table already read from the environment. -}
inDeclaredRecord :: Map Text [Text] -> Value -> Value
inDeclaredRecord table value = case value of
  RecordValue owner fields ->
    let found = maybe (Map.lookup (last (Text.splitOn "." owner)) table) Just (Map.lookup owner table)
     in RecordValue owner (inDeclaredOrder found fields)
  other -> other

inDeclaredOrder :: Maybe [Text] -> [(Text, Value)] -> [(Text, Value)]
inDeclaredOrder declared fields = case declared of
  Just order
    | map fst fields /= order
    , length order == length fields
    , Just arranged <- traverse (\name -> (,) name <$> lookup name fields) order -> arranged
  _ -> fields

{-| The sum a variant belongs to, when the variant is one. -}
variantOwner :: Text -> Evaluator (Maybe Text)
variantOwner variant =
  Evaluator $ \env -> pure (Done (Map.lookup variant (envVariantOwners env)) env)

withFrame :: [(Text, Value)] -> Evaluator a -> Evaluator a
withFrame bindings scoped@(Evaluator action) =
  Evaluator $ \env -> if maybe False (const True) (envDropValue env)
    then let Evaluator run = fst <$> scopedFrame bindings scoped in run env
    else do
    outcome <- action env{envFrames = MapFrame (Map.fromList bindings) : envFrames env, envFrameCount = envFrameCount env + 1}
    pure $ case outcome of
      Done value next -> Done value (dropInnermostFrame next)
      Unwound transfer next -> Unwound transfer (dropInnermostFrame next)
      Aborted stop -> Aborted stop

{-| The environment as it stands, for a function literal to carry away.

    A literal captures every frame in scope rather than only the names its body
    mentions. Capturing selectively would need the resolver's answer about free
    names, and the two would have to agree forever; capturing the environment
    means they cannot disagree. -}
captureEnvironment :: Evaluator [Map Text Value]
captureEnvironment = Evaluator $ \env -> do
  frames <- mapM frameSnapshot (envFrames env)
  pure (Done frames env)

{-| Record that every frame now on the stack is module scope.

    Called once the program's declarations are in place and before its entry
    runs, so the line between what a program declared and what a call pushed is
    drawn where it actually is rather than guessed at. -}
markModuleScope :: Evaluator ()
markModuleScope =
  Evaluator $ \env -> pure (Done () env{envModuleDepth = envFrameCount env})

{-| The environment a function literal captures, holding only what it can reach.

    Module scope is kept whole and by reference: it is alive for the length of
    the program anyway, and a name in it may be looked up by a key the literal
    never spells. The frames above it were pushed by calls and blocks, and hold
    only names somebody wrote — so the literal is given exactly the ones it
    mentions, collapsed into one frame.

    What that buys is not speed at the capture, which was already a pointer
    copy, but what the capture keeps alive afterwards. A literal stored in a
    table used to hold every value that happened to be in scope beside it: two
    hundred closures made in a loop next to a twenty-thousand element array held
    416MB, and hold 76MB now — the same as the loop that makes no closures at
    all. Lookup inside the literal is shallower for the same reason.

    The names are an over-approximation, which is the only safe direction: one
    collected that the literal cannot use costs a map entry, and one missed
    would be a binding that vanished. -}
capturedFrames :: Set Text -> Evaluator Captured
capturedFrames reachable = Evaluator $ \env -> do
  let frames = envFrames env
      localCount = envFrameCount env - envModuleDepth env
  {-| An unmarked stack is every frame the program has, which is what a literal
      written while the module's own declarations are still loading sees. It is
      kept whole: nothing has drawn the line yet, so there is nothing to narrow
      against. -}
  if envModuleDepth env <= 0 || localCount <= 0
    then do
      -- Mutable frames are snapshotted before they escape through a capture.
      kept <- mapM (fmap MapFrame . frameSnapshot) frames
      pure (Done (Captured kept (envFrameCount env) (envModuleDepth env)) env)
    else do
      let (locals, moduleScope) = splitAt localCount frames
      picked <- captureReachable locals reachable
      let captured = Captured (MapFrame picked : moduleScope) (envModuleDepth env + 1) (envModuleDepth env)
      pure (Map.size picked `seq` Done captured env)
 where
  {-| Read only the keys in `reachable` directly from local frames, innermost
      first, avoiding full-frame snapshots of unreachable sibling locals. -}
  captureReachable locals wanted
    | Set.null wanted = pure Map.empty
    | otherwise = foldM (insertIfFound locals) Map.empty (Set.toList wanted)
  insertIfFound locals acc name = do
    found <- findIn locals name
    pure $ case found of
      Just value -> Map.insert name value acc
      Nothing -> acc
  findIn [] _ = pure Nothing
  findIn (frame : rest) name = do
    here <- frameLookup name frame
    case here of
      Just _ -> pure here
      Nothing -> findIn rest name

{-| Run an action in a captured environment, restoring the caller's afterwards.

    A declaration passes `Nothing` and runs where it was called, which is what
    lets a module's functions see each other. A literal passes the frames it
    captured, so a free name means what it meant where the literal was
    written — not what it happens to mean where it is finally called. -}
withCaptured :: Maybe Captured -> Evaluator a -> Evaluator a
withCaptured Nothing action = action
withCaptured (Just captured) (Evaluator action) =
  Evaluator $ \env -> do
    let capFrames = capturedEnvironment captured
    outcome <- action env
      { envFrames = capFrames
      , envFrameCount = capturedFrameCount captured
      , envModuleDepth = capturedModuleDepth captured
      }
    pure $ case outcome of
      Done value next -> Done value next
        { envFrames = envFrames env
        , envFrameCount = envFrameCount env
        , envModuleDepth = envModuleDepth env
        }
      Unwound transfer next -> Unwound transfer next
        { envFrames = envFrames env
        , envFrameCount = envFrameCount env
        , envModuleDepth = envModuleDepth env
        }
      Aborted stop -> Aborted stop

{-| Run a function's body where the function was written, its parameters bound
    in a frame of their own and the call depth one deeper, answering how the
    body ended. The environment is updated once on entry and once on return. -}
enterCall :: Maybe Captured -> [(Text, Value)] -> Evaluator a -> Evaluator (Either Unwind a)
enterCall captured bindings body@(Evaluator action) = Evaluator $ \env -> case envDropValue env of
  Just _ ->
    let Evaluator run = do
          depth <- currentDepth
          setDepth (depth + 1)
          outcome <- withCaptured captured (withFrame bindings (catchUnwind body))
          setDepth depth
          pure outcome
     in run env
  Nothing -> do
    let parameters = MapFrame (Map.fromList bindings)
        entered = case captured of
          Just scope -> env
            { envFrames = parameters : capturedEnvironment scope
            , envFrameCount = capturedFrameCount scope + 1
            , envModuleDepth = capturedModuleDepth scope
            , envDepth = envDepth env + 1
            }
          Nothing -> env
            { envFrames = parameters : envFrames env
            , envFrameCount = envFrameCount env + 1
            , envDepth = envDepth env + 1
            }
        returned next = case captured of
          Just _ -> next
            { envFrames = envFrames env
            , envFrameCount = envFrameCount env
            , envModuleDepth = envModuleDepth env
            , envDepth = envDepth env
            }
          Nothing -> (dropInnermostFrame next){envDepth = envDepth env}
    outcome <- action entered
    pure $ case outcome of
      Done value next -> Done (Right value) (returned next)
      Unwound transfer next -> Done (Left transfer) (returned next)
      Aborted stop -> Aborted stop

{-| Remove the lexical frame a `withFrame` introduced while retaining every
    other part of the nested evaluator's state. Nested frame combinators clean
    their own frames before returning, including during an unwind, so this is
    always the frame owned by the current combinator. -}
dropInnermostFrame :: Env -> Env
dropInnermostFrame env = case envFrames env of
  _ : rest@(_ : _) -> env{envFrames = rest, envFrameCount = envFrameCount env - 1}
  _ -> env

withNewFrame :: Evaluator a -> Evaluator a
withNewFrame scoped@(Evaluator action) = Evaluator $ \env -> if maybe False (const True) (envDropValue env)
  then let Evaluator run = fst <$> scopedFrame [] scoped in run env
  else do
  cells <- newIORef Map.empty
  outcome <- action env{envFrames = CellFrame cells : envFrames env, envFrameCount = envFrameCount env + 1}
  pure $ case outcome of
    Done value next -> Done value (dropInnermostFrame next)
    Unwound transfer next -> Unwound transfer (dropInnermostFrame next)
    Aborted stop -> Aborted stop

pushFrame :: Map Text Value -> Evaluator ()
pushFrame frame = Evaluator $ \env -> pure (Done () env{envFrames = MapFrame frame : envFrames env, envFrameCount = envFrameCount env + 1})

{-| What the innermost frame currently holds.

    Linking an imported module needs it: the module's declarations are loaded
    into a frame of their own, and republishing them under a qualified path
    means reading back exactly what that load produced. -}
currentFrame :: Evaluator (Map Text Value)
currentFrame =
  Evaluator $ \env -> case envFrames env of
    current : _ -> do
      held <- frameSnapshot current
      pure (Done held env)
    [] -> pure (Done Map.empty env)

{-| Replace what the innermost frame holds.

    Linking a module needs it: the module's functions are loaded first so they
    can see each other, and then rewritten to capture the environment they were
    loaded into. -}
replaceFrame :: Map Text Value -> Evaluator ()
replaceFrame frame =
  Evaluator $ \env -> pure $ case envFrames env of
    _ : rest -> Done () env{envFrames = MapFrame frame : rest}
    [] -> Done () env{envFrames = [MapFrame frame], envFrameCount = 1}

popFrame :: Evaluator ()
popFrame =
  Evaluator $ \env -> pure $ case envFrames env of
    _ : rest@(_ : _) -> Done () env{envFrames = rest, envFrameCount = envFrameCount env - 1}
    _ -> Done () env

descend :: Maybe Span -> Evaluator Int
descend callSpan = do
  admitCall callSpan
  depth <- currentDepth
  setDepth (depth + 1)
  pure depth

{-| Refuse a call past the depth every way of running a program allows. -}
admitCall :: Maybe Span -> Evaluator ()
admitCall callSpan = Evaluator $ \env ->
  if envDepth env > callLimit
    then let Evaluator refuse = abortAt callSpan callDepthCode callDepthMessage (Just callDepthHelp) in refuse env
    else pure (Done () env)

ascend :: Int -> Evaluator ()
ascend = setDepth

currentDepth :: Evaluator Int
currentDepth = Evaluator $ \env -> pure (Done (envDepth env) env)

setDepth :: Int -> Evaluator ()
setDepth depth = Evaluator $ \env -> pure (Done () env{envDepth = depth})

callLimit :: Int
callLimit = callDepthLimit

abortAt :: Maybe Span -> Text -> Text -> Maybe Text -> Evaluator a
abortAt spanValue code message help =
  Evaluator $ \_ -> pure $ case buildDiagnostic spanValue code message help of
    Just value -> Aborted value
    Nothing -> Aborted (fallbackDiagnostic spanValue)

buildDiagnostic :: Maybe Span -> Text -> Text -> Maybe Text -> Maybe Diagnostic
buildDiagnostic spanValue code message help = do
  position <- spanValue
  validCode <- mkDiagnosticCode code
  value <- diagnostic validCode Error position message
  pure (maybe value (`withHelp` value) help)

fallbackDiagnostic :: Maybe Span -> Diagnostic
fallbackDiagnostic spanValue =
  case buildDiagnostic spanValue "E7001" "evaluation failed" Nothing of
    Just value -> value
    Nothing -> error "fallbackDiagnostic: evaluation reported no location"

expectBool :: Span -> Value -> Evaluator Bool
expectBool spanValue value = case value of
  BoolValue flag -> pure flag
  _ ->
    abortAt (Just spanValue) "E7001"
      ("expected a bool, found a " <> valueKind value) Nothing >> pure False
