{-| @Eval.Call — calling something, reaching a name through a path, and the
    scopes a task is joined in.

    A call's arguments are expressions and an expression may be a call, so what
    this module needs of the evaluator arrives as a record rather than an
    import. -}
module Pudu.Eval.Call
  ( CallNeeds (..)
  , applyFunction
  , awaitTask
  , callClosure
  , callClosureLending
  , dispatchCall
  , evaluateCall
  , evaluateCallee
  , evaluateScope
  , lastPathSegment
  , directEntry
  , pathValue
  , prepareMember
  , readPath
  , runClosure
  , scopeTo
  ) where

import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Eval.Builtin
  ( callArrayMethod
  , callCharFromCode
  , callCharMethod
  , callConvertInteger
  , callDecimal
  , callDisplay
  , callFloatKernel
  , callEffect
  , callMapMethod
  , callMapOf
  , callPanic
  , callHashing
  , callSetMethod
  , Apply
  , callSetOf
  , callShow
  , callStringMethod
  , prepareStringMethodFast
  , isDecimalBuiltin
  , isHashingBuiltin
  )
import Pudu.Eval.Builtin.Lanes (callLaneKernel)
import Pudu.Eval.Builtin.NumericMethod (callNumericMethod)
import Control.Concurrent (forkIO)
import Pudu.Eval.Outside (noteOutside)
import Control.Concurrent.MVar (newEmptyMVar, putMVar)
import Control.Exception (SomeException, try)
import Pudu.Diagnostic (diagnosticMessage)
import Pudu.Eval.Bytes (callBytesMethod, callBytesOf)
import Pudu.Eval.Call.Argument (argumentOf, receiverOf)
import Pudu.Eval.Call.Enter (Entry, enterGiven, entersDirectly, entryOf, strayTransfer)
import Pudu.Eval.Call.Needs (CallNeeds (..))
import Pudu.Eval.Call.Scope (scopeTo)
import Pudu.Eval.Call.Path
  ( qualifiedPath
  , lastPathSegment
  , pathValue
  , qualifiedCallee
  , qualifiedParts
  , readPath
  , selectTypes
  , typeArgumentNames
  , withSelf
  , witnessOf
  )
import Pudu.Eval.HashMap (callBucketsMethod, callBucketsOf)
import Pudu.Eval.Loop.Tier (tryTaggedFunction)
import Pudu.Eval.Loop.Unboxed (tryEvalPureIntFn)
import Pudu.Eval.Concurrent (threadRegister)
import Pudu.Eval.Foreign (callForeign)
import Pudu.Eval.Foreign.Callback (callCallbackValue)
import Pudu.Eval.Compile.Cache (compiledBody)
import Pudu.Eval.Env
  ( tally
  , adoptNames
  , compiledBodies
  , enterSlots
  , currentConcurrentStore
  , withCaptured
  , adoptChild
  , closeScope
  , openScope
  , registerOwnedValue
  , registerTemporaryValue
  , releaseChild
  , transferTemporaryDrops
  , withTemporaryDrops
  , Eval (..)
  , Evaluator (..)
  , abortAt
  , effectsAdmitted
  , ascend
  , catchUnwind
  , descend
  , lookupMemberOf
  , lookupMethod
  , passing
  , unwind
  , Unwind (..)
  , withFrame, envPlace, Fixed (..), changeFixed
  )
import Pudu.Eval.Loop
  ( firstBound
  , receiverOwners
  )
import Pudu.Eval.Operator (isBuiltinMethod, readMember, unwrapTry)
import Pudu.Eval.Place
  ( Lent (..)
  , exclusiveParameters
  , noneLent
  , returnLoan
  , withFrameKeeping
  )
import Pudu.Eval.MultiMap (multiMapWrapper)
import Pudu.Ownership (moveOperator)
import Pudu.Eval.Range (callRangeMethod)
import Pudu.Eval.Render (valueKind)
import Pudu.Eval.State (Prepared (..))
import Pudu.Eval.TypeWitness (selectImplementation)
import Pudu.Eval.Value
  ( Builtin (..)
  , builtinName
  , Closure (..)
  , intOf
  , Value (..)
  )
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , Expression (..)
  , Function (..)
  , FunctionBody (..)
  , Parameter (..)
  )
import Pudu.Source (Span)

{-| A member in callee position prefers a method over a field of the same name,
    matching how the same call is typed: `value.name()` reads as a call, and a
    field holding a function must be parenthesized to be called. -}
evaluateCall :: CallNeeds -> Span -> Located Expression -> [Located Expression] -> Evaluator Value
evaluateCall needs spanValue callee arguments = withTemporaryDrops $
  case typeArgumentNames (locatedValue callee) of
    Just (names, inner) -> prepare inner (Just names)
    Nothing -> prepare callee Nothing
 where
  withArguments invoke = do
    given <- evaluateArguments arguments
    result <- invoke noneLent{lentArguments = map fst given} (map snd given)
    transferTemporaryDrops
    pure result

  evaluateArguments = go []
   where
    go done [] = pure (reverse done)
    go done (argument : rest) = do
      given <- argumentOf needs argument
      case locatedValue argument of
        UnaryExpression operator _ | operator == moveOperator ->
          registerTemporaryValue (snd given)
        _ -> registerOwnedValue (locatedSpan argument) (snd given)
      go (given : done) rest

  prepare written@(Located memberSpan expression) names = case expression of
    MemberExpression target (Located _ member) -> do
      static <- case qualifiedParts expression of
        Just _ -> qualifiedPath (locatedValue target)
        Nothing -> pure False
      if static
        then withArguments (invokeQualified written names)
        else do
          (place, receiver) <- receiverOf needs target
          registerOwnedValue (locatedSpan target) receiver
          select <- maybe (pure id) (const (selectTypes <$> chosen)) names
          invoke <- prepareMember select needs spanValue memberSpan receiver member
          withArguments (\lent -> invoke lent{lentSelf = place})
    _ -> case qualifiedParts expression of
      Just _ -> withArguments (invokeQualified written names)
      Nothing -> do
        target <- readCallee written names
        withArguments (invokeValue names target)

  chosen = case locatedValue callee of
    TypeApplication _ written -> mapM witnessOf written
    _ -> pure []

  readCallee written names = case names of
    Just _ -> callEvaluate needs written
    Nothing -> evaluateCallee needs written

  invokeValue (Just names) target lent values = case target of
    BuiltinValue ConvertIntegerBuiltin -> callConvertInteger spanValue names values
    FunctionValue closure -> do
      selected <- chosen
      dispatchCall needs spanValue lent (FunctionValue (selectTypes selected closure)) values
    _ -> dispatchCall needs spanValue lent target values
  invokeValue Nothing target lent values = dispatchCall needs spanValue lent target values

  invokeQualified written names lent values = do
    qualified <- qualifiedCallee written values
    case (qualified, names, locatedValue written) of
      (Nothing, Nothing, MemberExpression target (Located _ member)) -> do
        (place, receiver) <- receiverOf needs target
        invoke <- prepareMember id needs spanValue (locatedSpan written) receiver member
        invoke lent{lentSelf = place} values
      _ -> do
        target <- maybe (readCallee written names) pure qualified
        invokeValue names target lent values

{-| Select a method or field from the retained receiver before the arguments run. -}
prepareMember
  :: (Closure -> Closure) -> CallNeeds -> Span -> Span -> Value -> Text
  -> Evaluator (Lent -> [Value] -> Evaluator Value)
prepareMember select needs spanValue memberSpan receiver member = case receiver of
  StrValue text
    | Just direct <- prepareStringMethodFast spanValue member text -> pure (const direct)
  _ -> do
    method <- receiverOwners receiver >>= firstBound (ownedMethod member)
    target <- case method of
      Just (owner, FunctionValue closure) ->
        pure (FunctionValue (select (withSelf (TypeWitnessValue owner []) closure{closureSelf = Just receiver})))
      _ -> readMember memberSpan receiver member
    pure (\lent values -> dispatchCall needs spanValue lent target values)

{-| The method an owner installs under this member, with the owner that held
    it, so the call can name its `Self`. A member checking gave to a trait
    carries the trait in its name, so a built-in name written plain is the
    built-in method, whatever another module declares under it. -}
ownedMethod :: Text -> Text -> Evaluator (Maybe (Text, Value))
ownedMethod member = \owner -> (>>= \found -> if isBuiltinMethod owner member then Nothing else Just (owner, found))
  <$> implemented owner
 where
  implemented = lookupMemberOf member

{-| `[]` on a type implementing `Std.Index`: the receiver's own `index` or
    `setIndex`, called as a qualified call is, with the receiver as its first
    argument. The receiver of `setIndex` arrives lent, so its change is written
    back to the place it came from. -}
callIndexMember :: CallNeeds -> Span -> Lent -> Text -> [Value] -> Evaluator Value
callIndexMember needs spanValue lent member values = case values of
  receiver : _ -> do
    owners <- receiverOwners receiver
    found <- firstBound (\owner -> lookupMethod (owner <> "." <> member)) owners
    case found of
      Just (FunctionValue closure) -> callClosureLending needs closure values lent (Just spanValue)
      _ -> abortAt (Just spanValue) "E7001"
        ("a " <> valueKind receiver <> " has no " <> member <> " for []") Nothing
  [] -> abortAt (Just spanValue) "E7003" ("[] needs a value to call " <> member <> " on") Nothing

{-| Apply an evaluated callee to evaluated arguments. -}
dispatchCall :: CallNeeds -> Span -> Lent -> Value -> [Value] -> Evaluator Value
dispatchCall needs spanValue lent target values =
  case target of
    FunctionValue closure -> callClosureLending needs closure values lent (Just spanValue)
    TraitMethodValue provider member witness ->
      callTraitMethod needs spanValue lent provider member witness values
    ForeignValue binding -> callForeign applyCallback spanValue binding lent values
    ForeignCallbackValue callback -> callCallbackValue applyCallback spanValue callback values
    SumValue owner name [] -> pure (SumValue owner name values)
    BuiltinValue PanicBuiltin -> callPanic spanValue values
    BuiltinValue IndexOperatorBuiltin -> callIndexMember needs spanValue lent "index" values
    BuiltinValue SetIndexOperatorBuiltin -> callIndexMember needs spanValue lent "setIndex" values
    BuiltinValue CharFromCodeBuiltin -> callCharFromCode spanValue values
    BuiltinValue MapOfBuiltin -> callMapOf spanValue values
    BuiltinValue SetOfBuiltin -> callSetOf spanValue values
    BuiltinValue BytesOfBuiltin -> callBytesOf spanValue values
    BuiltinValue BucketsOfBuiltin -> callBucketsOf spanValue values
    BuiltinValue SpawnThreadBuiltin -> callSpawnThread (applyFunction needs) spanValue values
    BuiltinValue AttemptActionBuiltin ->
      callAttempt AttemptActionBuiltin (\message _ -> message `seq` StrValue message) (applyFunction needs) spanValue values
    BuiltinValue AttemptTracedBuiltin ->
      callAttempt AttemptTracedBuiltin (\message place -> message `seq` place `seq` TupleValue [StrValue message, StrValue place])
        (applyFunction needs) spanValue values
    BuiltinValue hashing
      | isHashingBuiltin hashing -> callHashing spanValue hashing values
    BuiltinValue ShowBuiltin -> callShow spanValue values
    BuiltinValue DisplayBuiltin -> callDisplay spanValue values
    BuiltinValue ConvertIntegerBuiltin -> callConvertInteger spanValue [] values
    BuiltinValue (FloatKernelBuiltin kernel) -> callFloatKernel spanValue kernel values
    BuiltinValue (LaneKernelBuiltin kernel) -> callLaneKernel spanValue kernel values
    BuiltinValue builtin
      | isDecimalBuiltin builtin -> callDecimal spanValue builtin values
    BuiltinValue effect -> callEffect spanValue effect values
    ArrayMethodValue method receiver -> callArrayMethod (applyFunction needs) spanValue method receiver values
    StringMethodValue method receiver -> callStringMethod spanValue method receiver values
    MapMethodValue method receiver -> callMapMethod spanValue method receiver values
    SetMethodValue method receiver -> callSetMethod spanValue method receiver values
    RangeMethodValue method receiver ->
      callRangeMethod (applyFunction needs) spanValue method receiver values
    CharMethodValue method receiver -> callCharMethod spanValue method receiver values
    NumericMethodValue method receiver -> callNumericMethod spanValue method receiver values
    BytesMethodValue method receiver -> callBytesMethod spanValue method receiver values
    BucketsMethodValue method receiver -> callBucketsMethod spanValue method receiver values
    TextMethodValue receiver -> callDisplay spanValue (receiver : values)
    _ -> abortAt (Just spanValue) "E7001" ("cannot call a " <> valueKind target) Nothing
 where
  applyCallback at handler arguments = dispatchCall needs at noneLent handler arguments

{-| The first argument keeps its original loan position while selecting the
    canonical trait provider. The checked witness preserves erased arguments
    of a generic implementation. -}
callTraitMethod :: CallNeeds -> Span -> Lent -> Text -> Text -> Maybe Value -> [Value] -> Evaluator Value
callTraitMethod needs at lent provider member witness values = case values of
  receiver : _ -> do
    owners <- receiverOwners receiver
    found <- firstBound select owners
    case found of
      Just (owner, FunctionValue closure) -> do
        selected <- case witness of
          Just held@(TypeWitnessValue name _) | name `elem` owners -> selectImplementation at held closure
          _ -> pure (withSelf (TypeWitnessValue owner []) closure)
        callClosureLending needs selected values lent (Just at)
      _ -> abortAt (Just at) "E7001" ("no implementation of " <> provider <> "." <> member <> " for the receiver") Nothing
  [] -> abortAt (Just at) "E7003" "missing argument for parameter self"
    (Just "supply the argument or give the parameter a default")
 where
  select owner = fmap (owner,) <$> lookupMethod (provider <> "." <> owner <> "." <> member)

{-| A two-segment path in callee position may select a method explicitly: by the
    type that implements it, as in `Bot.label(bot)`, or by the trait that
    declares it, as in `A.label(bot)`. The trait form dispatches on the first
    argument's type, which is the receiver the method is being called on. -}

{-| Supplied arguments bind left to right; a parameter with no argument uses its
    default. A default belongs to the declaration, so it is evaluated where the
    body runs (the function's own module, its captures and witnesses), with the
    earlier parameters bound, never in the caller's scope. -}
bindArguments :: CallNeeds -> Closure -> [Located Parameter] -> [Value] -> Maybe Span -> Evaluator [(Text, Value)]
bindArguments needs closure parameters arguments callSpan = go parameters arguments []
 where
  go [] [] collected = pure (reverse collected)
  go [] (_ : _) collected =
    abortAt callSpan "E7003" "too many arguments in call"
      (Just "pass one argument per declared parameter") >> pure (reverse collected)
  go (Located _ parameter : rest) supplied collected = case supplied of
    value : remaining ->
      go rest remaining ((locatedValue (parameterName parameter), value) : collected)
    [] -> case parameterDefault parameter of
      Just expression -> do
        value <- withCaptured (closureCaptured closure)
          (withFrame (closureWitnesses closure <> reverse collected) (callEvaluate needs expression))
        go rest [] ((locatedValue (parameterName parameter), value) : collected)
      Nothing -> do
        _ <-
          abortAt callSpan "E7003"
            ("missing argument for parameter " <> locatedValue (parameterName parameter))
            (Just "supply the argument or give the parameter a default")
        pure (reverse collected)

{-| A block evaluates its statements in order and yields its trailing
    expression, or unit when it has none. A control transfer inside it travels
    outward untouched. -}

evaluateCallee :: CallNeeds -> Located Expression -> Evaluator Value
evaluateCallee needs located@(Located calleeSpan expression) = case expression of
  MemberExpression target member -> do
    receiver <- callEvaluate needs target
    owners <- receiverOwners receiver
    method <- firstBound (ownedMethod (locatedValue member)) owners
    case method of
      Just (owner, FunctionValue closure) ->
        pure (FunctionValue (withSelf (TypeWitnessValue owner []) closure{closureSelf = Just receiver}))
      _ -> readMember calleeSpan receiver (locatedValue member)
  _ -> callEvaluate needs located


{-| Await starts the retained async body. The tree evaluator has no scheduler,
    but preserving this cold boundary keeps calls and awaits observably ordered. -}
awaitTask :: CallNeeds -> Span -> Value -> Evaluator Value
awaitTask needs spanValue task = case task of
  TaskValue closure bindings callSpan -> do
    releaseChild task
    result <- runClosure needs closure bindings callSpan
    case result of
      SumValue "Result" "Ok" _ -> unwrapTry spanValue result
      SumValue "Result" "Err" _ -> unwrapTry spanValue result
      _ -> pure result
  _ -> abortAt (Just spanValue) "E7008" ("cannot await a " <> valueKind task)
    (Just "await a task returned by an async function")

{-| Apply a predicate function and interpret the result as a boolean. -}
{-| A field written without a value takes the binding with the field's own
    name, exactly as the record pattern's shorthand binds it. -}

{-| Evaluate a structured scope.

    Every task started inside becomes a child of the scope. On normal exit the
    children that were never awaited are joined in the order they started, so no
    task outlives the region that began it and a failure among them is selected
    by position rather than by a race. On a control transfer out of the body the
    children are joined first, which is the cleanup the semantics require before
    the transfer continues. -}
evaluateScope :: CallNeeds -> Span -> Located Block -> Evaluator Value
evaluateScope needs spanValue body = do
  openScope
  outcome <- catchUnwind (callBlock needs body)
  children <- closeScope
  mapM_ (joinChild needs spanValue) children
  case outcome of
    Right value -> pure value
    Left transfer -> unwind transfer

{-| Start a prepared closure body. Async calls retain these bindings in a cold
    task; ordinary calls enter here immediately. -}
runClosure :: CallNeeds -> Closure -> [(Text, Value)] -> Maybe Span -> Evaluator Value
runClosure needs closure bindings callSpan = passing (closureName closure) callSpan $ do
  tried <- onSelfCallingTiers closure bindings
  case tried of
    Just result -> pure result
    Nothing -> do
      deeper <- descend callSpan
      transferTemporaryDrops
      outcome <- withCaptured (closureCaptured closure) $ withFrame bindings $
        adoptParameters closure >> closureOutcome needs closure
      ascend deeper
      settled callSpan outcome

{-| Run a body the same way, answering the final values of the named parameters
    as well. The frame is read after `return` and `?` have been caught, so every
    way the body finishes answers them. -}
runClosureKeeping
  :: CallNeeds -> Closure -> [(Text, Value)] -> [Text] -> Maybe Span -> Evaluator (Value, [Value])
runClosureKeeping needs closure bindings kept callSpan = passing (closureName closure) callSpan $ do
  deeper <- descend callSpan
  transferTemporaryDrops
  (outcome, finals) <-
    withCaptured (closureCaptured closure) $ withFrameKeeping bindings kept $
      adoptParameters closure >> closureOutcome needs closure
  ascend deeper
  result <- settled callSpan outcome
  pure (result, finals)

{-| Parameters that own a value needing drop are dropped when the call ends. -}
adoptParameters :: Closure -> Evaluator ()
adoptParameters closure =
  adoptNames (map (parameterName . locatedValue) (functionParameters (closureFunction closure)))

closureOutcome :: CallNeeds -> Closure -> Evaluator (Either Unwind Value)
closureOutcome needs closure = catchUnwind $ case functionBody (closureFunction closure) of
  Nothing -> pure UnitValue
  Just (Located bodySpan body) -> do
    cache <- compiledBodies
    case cache of
      Just compiled -> do
        prepared <- compiledBody compiled bodySpan (callCompile needs closure body)
        maybe id enterSlots (preparedLayout prepared) (preparedCode prepared)
      Nothing -> case body of
        BlockBody block -> callBlock needs block
        ExpressionBody expression -> callEvaluate needs expression

settled :: Maybe Span -> Either Unwind Value -> Evaluator Value
settled callSpan outcome = case outcome of
  Right result -> pure result
  Left (ReturnUnwind result) -> pure result
  Left _ -> strayTransfer callSpan

{-| Supplied arguments bind left to right; a parameter with no argument uses its
    default, evaluated in the environment the earlier parameters already
    extended. -}

applyFunction :: CallNeeds -> Span -> Value -> [Value] -> Evaluator Value
applyFunction needs spanValue function arguments = case function of
  ForeignCallbackValue callback ->
    callCallbackValue (\at handler values -> dispatchCall needs at noneLent handler values) spanValue callback arguments
  FunctionValue closure -> callClosure needs closure arguments (Just spanValue)
  TraitMethodValue provider member witness ->
    callTraitMethod needs spanValue noneLent provider member witness arguments
  ArrayMethodValue method receiver -> callArrayMethod (applyFunction needs) spanValue method receiver arguments
  StringMethodValue method receiver -> callStringMethod spanValue method receiver arguments
  MapMethodValue method receiver -> callMapMethod spanValue method receiver arguments
  SetMethodValue method receiver -> callSetMethod spanValue method receiver arguments
  RangeMethodValue method receiver ->
    callRangeMethod (applyFunction needs) spanValue method receiver arguments
  CharMethodValue method receiver -> callCharMethod spanValue method receiver arguments
  NumericMethodValue method receiver -> callNumericMethod spanValue method receiver arguments
  BytesMethodValue method receiver -> callBytesMethod spanValue method receiver arguments
  BucketsMethodValue method receiver -> callBucketsMethod spanValue method receiver arguments
  TextMethodValue receiver -> callDisplay spanValue (receiver : arguments)
  _ -> abortAt (Just spanValue) "E7001" ("cannot call a " <> valueKind function) Nothing

{-| Evaluate a structured scope.

    Every task started inside becomes a child of the scope. On normal exit the
    children that were never awaited are joined in the order they started, so no
    task outlives the region that began it and a failure among them is selected
    by position rather than by a race. On a control transfer out of the body the
    children are joined first, which is the cleanup the semantics require before
    the transfer continues. -}

{-| Join one child. A child that already failed propagates its failure, which is
    what keeps a scope from reporting success while a task it owned did not. -}
joinChild :: CallNeeds -> Span -> Value -> Evaluator ()
joinChild needs spanValue child = do
  _ <- awaitTask needs spanValue child
  pure ()

{-| Await starts the retained async body. The tree evaluator has no scheduler,
    but preserving this cold boundary keeps calls and awaits observably ordered. -}


{-| Apply an evaluated callee to evaluated arguments. -}

callClosure :: CallNeeds -> Closure -> [Value] -> Maybe Span -> Evaluator Value
callClosure needs closure arguments = callClosureLending needs closure arguments noneLent

{-| Call a closure, handing each `&mut` parameter's final value back to the
    place its argument was lent from. -}
callClosureLending :: CallNeeds -> Closure -> [Value] -> Lent -> Maybe Span -> Evaluator Value
callClosureLending needs closure arguments lent callSpan
  | [_, _, _] <- arguments
  , Just invoke <- multiMapWrapper closure = invoke callSpan arguments
  | otherwise = do
      admitted <- directEntry needs closure (length supplied)
      case admitted of
        Nothing -> ordinaryClosureLending needs closure arguments lent callSpan
        Just entry -> do
          tried <-
            if closureCallsItself closure
              then passing (closureName closure) callSpan (onSelfCallingTiers closure (closureWitnesses closure <> zip names supplied))
              else pure Nothing
          maybe (Evaluator (enterGiven entry callSpan supplied)) pure tried
 where
  supplied = maybe arguments (: arguments) (closureSelf closure)
  names = parameterNames closure

{-| How to enter a closure given this many arguments, its receiver included,
    without the general path, when this run and this function admit it. -}
directEntry :: CallNeeds -> Closure -> Int -> Evaluator (Maybe Entry)
directEntry needs closure given = Evaluator $ \env ->
  if not (entersDirectly env)
    then pure (Done Nothing env)
    else case (functionBody (closureFunction closure), closureCaptured closure) of
      (Just (Located bodySpan body), captured@(Just _)) ->
        let Evaluator found = do
              cache <- compiledBodies
              case cache of
                Nothing -> pure Nothing
                Just compiled -> do
                  prepared <- compiledBody compiled bodySpan (withCaptured captured (callCompile needs closure body))
                  pure (entryOf closure prepared given)
         in found env
      _ -> pure (Done Nothing env)

parameterNames :: Closure -> [Text]
parameterNames closure =
  map (locatedValue . parameterName . locatedValue) (functionParameters (closureFunction closure))

{-| The tiers that run a function calling itself without the evaluator. -}
onSelfCallingTiers :: Closure -> [(Text, Value)] -> Evaluator (Maybe Value)
onSelfCallingTiers closure bindings = do
  fast <- tryEvalPureIntFn closure bindings
  maybe (tryTaggedFunction closure bindings) (pure . Just) fast

ordinaryClosureLending :: CallNeeds -> Closure -> [Value] -> Lent -> Maybe Span -> Evaluator Value
ordinaryClosureLending needs closure arguments lent callSpan = do
  tally "closure call"
  let value = closureFunction closure
      parameters = functionParameters value
      supplied = maybe arguments (: arguments) (closureSelf closure)
      places = case closureSelf closure of
        Just _ -> lentSelf lent : lentArguments lent
        Nothing -> lentArguments lent
      returned =
        [ (locatedValue (parameterName parameter), place)
        | position <- exclusiveParameters value
        , (Located _ parameter, Just place) <-
            take 1 (drop position (zip parameters (places <> repeat Nothing)))
        ]
  supplied' <- bindArguments needs closure parameters supplied callSpan
  let bindings = closureWitnesses closure <> supplied'
  if functionAsync value
    then do
      transferTemporaryDrops
      let task = TaskValue closure bindings callSpan
      adoptChild task
      pure task
    else case returned of
      [] -> runClosure needs closure bindings callSpan
      _ -> do
        (result, finals) <- runClosureKeeping needs closure bindings (map fst returned) callSpan
        mapM_ (uncurry returnLoan) (zip (map snd returned) finals)
        pure result

{-| Start a prepared closure body. Async calls retain these bindings in a cold
    task; ordinary calls enter here immediately. -}

{-| Start a thread running a function, and answer the token naming it.

    Dispatched here rather than beside the other effects because starting one
    means calling back into evaluation, and the apply that does it is what this
    module owns. Everything a started thread is afterwards — joining it, and
    what it reports — belongs to [[Eval Concurrent]].

    The thread is given the environment as it stands at the call. That is the
    same environment an ordinary call would run in, and it is safe to share
    because every value in it is immutable: the things two threads can both
    change are the channel, the lock, and the cell, and each of those is a
    token into a table rather than a value.

    A thread that failed reports what it said rather than taking the program
    down with it. A runtime that unwound past a boundary the program cannot see
    would take away the only decision worth having, which is the same rule
    every other effect here follows. -}
callSpawnThread :: Apply -> Span -> [Value] -> Evaluator Value
callSpawnThread apply spanValue arguments = case arguments of
  [action] -> do
    admitted <- effectsAdmitted
    if not admitted
      then
        abortAt (Just spanValue) "E7009" "spawnThread reaches outside the program"
          ( Just
              ( "a compile-time constant is folded while the compiler runs, so it "
                  <> "cannot start a thread"
              )
          )
      else do
        concurrent <- currentConcurrentStore
        Evaluator $ \env -> do
          noteOutside
          slot <- newEmptyMVar
          let Evaluator body = apply spanValue action []
          threadId <- forkIO $ do
            outcome <- try (body (changeFixed (\fixed -> fixed{fixedCallbackAncestry = Set.empty}) env)) :: IO (Either SomeException (Eval Value))
            putMVar slot (reported outcome)
          token <- threadRegister concurrent threadId slot
          pure (Done (VariantValue "Ok" [intOf (fromIntegral token)]) env)
  _ -> abortAt (Just spanValue) "E7012" "spawnThread expects one function" Nothing
 where
  reported = threadReport

{-| What a thread's action said when it failed, which is what joining it
    answers; Nothing when it finished. -}
threadReport :: Either SomeException (Eval Value) -> Maybe Text
threadReport outcome = case outcome of
  Left problem -> Just (Text.pack (show problem))
  Right (Aborted diagnostic) -> Just (diagnosticMessage diagnostic)
  Right _ -> Nothing

{-| `attemptAction` runs an action on the calling thread and answers what
    starting it on a thread of its own and joining that thread would: Ok when
    it finished, the message when it failed. The action sees the state a
    started thread would, so nothing it binds reaches the caller.
    `attemptTracedAction` answers beside the message where the failure happened and
    the calls it passed through. -}
callAttempt :: Builtin -> (Text -> Text -> Value) -> Apply -> Span -> [Value] -> Evaluator Value
callAttempt builtin failed apply spanValue arguments = case arguments of
  [action] -> do
    admitted <- effectsAdmitted
    if not admitted
      then
        abortAt (Just spanValue) "E7009" (builtinName builtin <> " reaches outside the program")
          (Just "a compile-time constant is folded while the compiler runs, so it cannot run an action apart")
      else Evaluator $ \env -> do
        let Evaluator body = apply spanValue action []
        outcome <- try (body (changeFixed (\fixed -> fixed{fixedCallbackAncestry = Set.empty}) env)) :: IO (Either SomeException (Eval Value))
        let place = case outcome of
              Right (Aborted stop) -> envPlace env stop
              _ -> ""
            {-| Read before it is answered, so the answer does not hold the run
                that stopped. -}
            answer = case failed <$> threadReport outcome <*> Just place of
              Just problem -> problem `seq` VariantValue "Err" [problem]
              Nothing -> VariantValue "Ok" [UnitValue]
        answer `seq` pure (Done answer env)
  _ -> abortAt (Just spanValue) "E7012" (builtinName builtin <> " expects one function") Nothing
