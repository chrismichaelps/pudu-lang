{-| @Eval.Loop.Kernel — complete pure regions and bounded closed function calls. -}
module Pudu.Eval.Loop.Kernel (pureForArray, pureForRange, pureInfiniteLoop, pureLoop) where

import Data.Int (Int64)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import GHC.IOArray (IOArray, newIOArray, unsafeReadIOArray, unsafeWriteIOArray)
import Pudu.Comptime.Limits (iterationLimit)
import Pudu.Eval.Env
  ( Env (..), Eval (..), Evaluator (..), abortAt, callLimit, descend, expectBool, integerKindAt
  , inDeclaredRecord, lookupLocal, lookupModule, lookupName, tally, updateExisting )
import Pudu.Diagnostic.Arithmetic (CheckedOperation (..))
import Pudu.Eval.Frame (frameLookup)
import Pudu.Eval.Loop.Step (Step, finallyStep, liftStep, runStep, stopStep)
import qualified Pudu.Eval.Loop.Unboxed as Unboxed
import qualified Pudu.Eval.Vm.Tagged as Tagged
import Pudu.Eval.Match (integerLiteralValue, literalValue)
import Pudu.Eval.MultiMap (callMultiMapAdd, callMultiMapContains, multiMapWrapper)
import Pudu.Eval.Operator (applyUnary, checkedResult, combine, readIndex, readMember)
import Pudu.Eval.Place (exclusiveParameters)
import Pudu.IntegerLiteral (integerKindMeet)
import Pudu.Eval.Record (recordConstructor)
import Pudu.Eval.Value (Builtin (..), Closure (..), Value (..))
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..), Declaration (..), Expression (..), FieldInit (..), Function (..), FunctionBody (..)
  , Literal (IntegerValue), Parameter (..), Pattern (..), Statement (..) )
import Pudu.Source (Span)

type Slots = IOArray Int Value
type Code = Slots -> Env -> Step Value
data Plan = Plan !Code !(Set Text) !(Set Text) !(Set Text) !Int
data Region = LoopRegion | ClosedRegion deriving stock (Eq)
type Invocation = Span -> Slots -> Env -> [Value] -> Step Value

{-| Eligibility is all-or-nothing; planning reads bindings but executes no source. -}
pureLoop :: Span -> Located Expression -> Located Block -> Evaluator (Maybe (Evaluator Value))
pureLoop spanValue condition body = do
  unboxed <- Unboxed.planRegion spanValue layout condition body
  case unboxed of
    Just region -> do
      values <- mapM lookupName names
      case sequence values >>= traverse Unboxed.platformIntValue of
        Just ints -> Evaluator $ \env -> do
          writable <- mapM (boundIn (envFrames env)) (Set.toList (Unboxed.regionWrittenNames region))
          if and writable
            then pure (Done (Just (runUnboxedOnly region ints)) env)
            else pure (Done Nothing env)
        Nothing -> tryTaggedWhile
    Nothing -> tryTaggedWhile
 where
  names = Set.toAscList (readsOf condition <> readsOfBlock body)
  layout = Map.fromList (zip names [0 ..])
  tryTaggedWhile = do
    values <- mapM lookupName names
    case sequence values of
      Nothing -> planBoxedFallback
      Just initial -> case traverse Tagged.classifyValue initial of
        Nothing -> planBoxedFallback
        Just kinds -> do
          let tLayout = Map.fromList (zip names (zip [0 ..] kinds))
          planned <- Tagged.planTaggedWhile spanValue tLayout condition body
          case planned of
            Nothing -> planBoxedFallback
            Just region -> Evaluator $ \env -> do
              writable <- mapM (boundIn (envFrames env)) (Set.toList (Tagged.taggedWrittenNames region))
              if and writable
                then pure (Done (Just (runTaggedOnly region initial)) env)
                else pure (Done Nothing env)
  runTaggedOnly region initial = Evaluator $ \env -> do
    outcome <- Tagged.executeTaggedRegion region env initial (not (envEffects env))
    case outcome of
      Left stopped -> pure stopped
      Right finals -> do
        let Evaluator commit = mapM_ (\(name, value) -> updateExisting name value) finals >> pure UnitValue
        commit env
  runUnboxedOnly region ints = Evaluator $ \env -> do
    outcome <- Unboxed.executeRegion region env ints (not (envEffects env))
    case outcome of
      Left stopped -> pure stopped
      Right finals -> do
        let Evaluator commit = mapM_ (\(name, value) -> updateExisting name value) finals >> pure UnitValue
        commit env
  planBoxedFallback = do
    test <- planExpression LoopRegion layout condition
    turn <- planBlock LoopRegion layout body
    case (test, turn) of
      (Just (Plan testCode _ testWrites testCallees testScratch),
        Just (Plan bodyCode _ bodyWrites bodyCallees bodyScratch))
        | Set.null ((testWrites <> bodyWrites) `Set.intersection` (testCallees <> bodyCallees)) -> do
            values <- mapM lookupName names
            case sequence values of
              Nothing -> pure Nothing
              Just initial -> Evaluator $ \env -> do
                writable <- mapM (boundIn (envFrames env)) (Set.toList (testWrites <> bodyWrites))
                pure (Done (if and writable
                  then Just (execute spanValue names initial (testWrites <> bodyWrites)
                    (max testScratch bodyScratch) Nothing testCode bodyCode)
                  else Nothing) env)
      _ -> pure Nothing
  boundIn [] _ = pure False
  boundIn (frame : rest) name = do
    found <- frameLookup name frame
    case found of
      Just _ -> pure True
      Nothing -> boundIn rest name

{-| Plan and run a pure integer `for x in low..high` (or `low..=high`) range loop
    directly on the C11 register VM when all captured outer bindings are platform `Int`s. -}
pureForRange
  :: Span -> Maybe Text -> Integer -> Integer -> Bool -> Located Block
  -> Evaluator (Maybe (Evaluator Value))
pureForRange spanValue mVar low high inclusive body
  | low < toInteger (minBound :: Int64) || low > toInteger (maxBound :: Int64) = pure Nothing
  | high < toInteger (minBound :: Int64) || high > toInteger (maxBound :: Int64) = pure Nothing
  | otherwise = do
      unboxed <- Unboxed.planForRange spanValue layout mVar (fromInteger low) (fromInteger high) inclusive body
      case unboxed of
        Nothing -> tryTaggedFor
        Just region -> do
          values <- mapM lookupName names
          case sequence values >>= traverse Unboxed.platformIntValue of
            Just ints -> Evaluator $ \env -> do
              writable <- mapM (boundIn (envFrames env)) (Set.toList (Unboxed.regionWrittenNames region))
              if and writable
                then pure (Done (Just (runUnboxedOnly region ints)) env)
                else pure (Done Nothing env)
            Nothing -> tryTaggedFor
 where
  rawNames = readsOfBlock body
  outerNames = maybe rawNames (`Set.delete` rawNames) mVar
  names = Set.toAscList outerNames
  layout = Map.fromList (zip names [0 ..])
  tryTaggedFor = do
    values <- mapM lookupName names
    case sequence values of
      Nothing -> pure Nothing
      Just initial -> case traverse Tagged.classifyValue initial of
        Nothing -> pure Nothing
        Just kinds -> do
          let tLayout = Map.fromList (zip names (zip [0 ..] kinds))
          planned <- Tagged.planTaggedForRange spanValue tLayout mVar (fromInteger low) (fromInteger high) inclusive body
          case planned of
            Nothing -> pure Nothing
            Just region -> Evaluator $ \env -> do
              writable <- mapM (boundIn (envFrames env)) (Set.toList (Tagged.taggedWrittenNames region))
              if and writable
                then pure (Done (Just (runTaggedOnly region initial)) env)
                else pure (Done Nothing env)
  runTaggedOnly region initial = Evaluator $ \env -> do
    outcome <- Tagged.executeTaggedRegion region env initial (not (envEffects env))
    case outcome of
      Left stopped -> pure stopped
      Right finals -> do
        let Evaluator commit = mapM_ (\(name, value) -> updateExisting name value) finals >> pure UnitValue
        commit env
  runUnboxedOnly region ints = Evaluator $ \env -> do
    outcome <- Unboxed.executeRegion region env ints (not (envEffects env))
    case outcome of
      Left stopped -> pure stopped
      Right finals -> do
        let Evaluator commit = mapM_ (\(name, value) -> updateExisting name value) finals >> pure UnitValue
        commit env
  boundIn [] _ = pure False
  boundIn (frame : rest) name = do
    found <- frameLookup name frame
    case found of
      Just _ -> pure True
      Nothing -> boundIn rest name

{-| Plan and run a pure `for x in arr` loop directly on the C11/ARM64 tagged VM
    when `arr` is a homogeneous scalar array and all outer bindings classify cleanly. -}
pureForArray
  :: Span -> Maybe Text -> Value -> Located Block
  -> Evaluator (Maybe (Evaluator Value))
pureForArray spanValue mVar arrVal body =
  case Tagged.classifyValue arrVal of
    Just (Tagged.KindArray elemKind) -> do
      values <- mapM lookupName names
      case sequence values of
        Nothing -> pure Nothing
        Just initial -> case traverse Tagged.classifyValue initial of
          Nothing -> pure Nothing
          Just kinds -> do
            let tLayout = Map.fromList (zip names (zip [0 ..] kinds))
            planned <- Tagged.planTaggedForArray spanValue tLayout mVar elemKind body
            case planned of
              Nothing -> pure Nothing
              Just region -> Evaluator $ \env -> do
                writable <- mapM (boundIn (envFrames env)) (Set.toList (Tagged.taggedWrittenNames region))
                if and writable
                  then pure (Done (Just (runTaggedOnly region (initial ++ [arrVal]))) env)
                  else pure (Done Nothing env)
    _ -> pure Nothing
 where
  rawNames = readsOfBlock body
  outerNames = maybe rawNames (`Set.delete` rawNames) mVar
  names = Set.toAscList outerNames
  runTaggedOnly region initial = Evaluator $ \env -> do
    outcome <- Tagged.executeTaggedRegion region env initial (not (envEffects env))
    case outcome of
      Left stopped -> pure stopped
      Right finals -> do
        let Evaluator commit = mapM_ (\(name, value) -> updateExisting name value) finals >> pure UnitValue
        commit env
  boundIn [] _ = pure False
  boundIn (frame : rest) name = do
    found <- frameLookup name frame
    case found of
      Just _ -> pure True
      Nothing -> boundIn rest name

{-| Plan and run a pure `loop { ... break ... }` region on the C11 VM. -}
pureInfiniteLoop :: Span -> Located Block -> Evaluator (Maybe (Evaluator Value))
pureInfiniteLoop spanValue body = do
  unboxed <- Unboxed.planInfiniteLoop spanValue layout body
  case unboxed of
    Nothing -> tryTaggedLoop
    Just region -> do
      values <- mapM lookupName names
      case sequence values >>= traverse Unboxed.platformIntValue of
        Just ints -> Evaluator $ \env -> do
          writable <- mapM (boundIn (envFrames env)) (Set.toList (Unboxed.regionWrittenNames region))
          if and writable
            then pure (Done (Just (runUnboxedOnly region ints)) env)
            else pure (Done Nothing env)
        Nothing -> tryTaggedLoop
 where
  names = Set.toAscList (readsOfBlock body)
  layout = Map.fromList (zip names [0 ..])
  tryTaggedLoop = do
    values <- mapM lookupName names
    case sequence values of
      Nothing -> pure Nothing
      Just initial -> case traverse Tagged.classifyValue initial of
        Nothing -> pure Nothing
        Just kinds -> do
          let tLayout = Map.fromList (zip names (zip [0 ..] kinds))
          planned <- Tagged.planTaggedInfiniteLoop spanValue tLayout body
          case planned of
            Nothing -> pure Nothing
            Just region -> Evaluator $ \env -> do
              writable <- mapM (boundIn (envFrames env)) (Set.toList (Tagged.taggedWrittenNames region))
              if and writable
                then pure (Done (Just (runTaggedOnly region initial)) env)
                else pure (Done Nothing env)
  runTaggedOnly region initial = Evaluator $ \env -> do
    outcome <- Tagged.executeTaggedRegion region env initial (not (envEffects env))
    case outcome of
      Left stopped -> pure stopped
      Right finals -> do
        let Evaluator commit = mapM_ (\(name, value) -> updateExisting name value) finals >> pure UnitValue
        commit env
  runUnboxedOnly region ints = Evaluator $ \env -> do
    outcome <- Unboxed.executeRegion region env ints (not (envEffects env))
    case outcome of
      Left stopped -> pure stopped
      Right finals -> do
        let Evaluator commit = mapM_ (\(name, value) -> updateExisting name value) finals >> pure UnitValue
        commit env
  boundIn [] _ = pure False
  boundIn (frame : rest) name = do
    found <- frameLookup name frame
    case found of
      Just _ -> pure True
      Nothing -> boundIn rest name

{-| The machine-word region runs when the region planned into the integer
    grammar and every snapshot binding is a platform Int; otherwise the boxed
    execution runs unchanged. Both commit the same names in the same order. -}
execute
  :: Span -> [Text] -> [Value] -> Set Text -> Int -> Maybe Unboxed.Region -> Code -> Code -> Evaluator Value
execute spanValue names initial written scratch unboxed test body = Evaluator $ \env ->
  case (unboxed, traverse Unboxed.platformIntValue initial) of
    (Just region, Just ints) -> do
      outcome <- Unboxed.executeRegion region env ints (not (envEffects env))
      case outcome of
        Left stopped -> pure stopped
        Right finals -> do
          let Evaluator commit = mapM_ (\(name, value) -> updateExisting name value) finals >> pure UnitValue
          commit env
    _ -> case runBoxed of
      Evaluator run -> run env
 where
  runBoxed :: Evaluator Value
  runBoxed = Evaluator $ \env -> do
    slots <- newIOArray (0, length names + scratch - 1) UnitValue
    mapM_ (uncurry (unsafeWriteIOArray slots)) (zip [0 ..] initial)
    outcome <- runStep (loop slots env (0 :: Int))
    case outcome of
      Left stopped -> pure stopped
      Right _ -> do
        finals <- mapM (\(position, name) -> do
          value <- unsafeReadIOArray slots position
          pure (name, value)) [(position, name) | (position, name) <- zip [0 ..] names, name `Set.member` written]
        let Evaluator commit = mapM_ (\(name, value) -> updateExisting name value) finals >> pure UnitValue
        commit env
   where
    loop slots env iterations
      | iterations > iterationLimit && not (envEffects env) =
          action env (abortAt (Just spanValue) "E7002" "loop exceeded the evaluation step limit"
            (Just "a constant is folded while the compiler runs; restructure the loop"))
      | otherwise = bindResult (test slots env) $ \value ->
          bindResult (boolean env spanValue value) $ \truth -> case truth of
            True -> bindResult (body slots env) (\_ -> loop slots env (iterations + 1))
            _ -> pure UnitValue

{-| Primitive actions are pure apart from the runtime's own call tally. -}
{-# INLINE action #-}
action :: Env -> Evaluator Value -> Step Value
action env (Evaluator run) = do
  outcome <- liftStep (run env)
  case outcome of
    Done value _ -> pure value
    other -> stopStep other

{-# INLINE bindResult #-}
bindResult :: Step a -> (a -> Step b) -> Step b
bindResult = (>>=)

planExpression :: Region -> Map.Map Text Int -> Located Expression -> Evaluator (Maybe Plan)
planExpression region layout (Located spanValue expression) = case expression of
  NameExpression (name :| []) -> pure $ do
    position <- Map.lookup name layout
    pure (Plan (\slots _ -> liftStep (unsafeReadIOArray slots position)) (Set.singleton name) Set.empty Set.empty 0)
  LiteralExpression literal -> do
    value <- case literal of
      IntegerValue _ -> do
        selected <- integerKindAt spanValue
        pure (integerLiteralValue selected literal)
      _ -> pure (literalValue literal)
    pure (Just (Plan (\_ _ -> pure value) Set.empty Set.empty Set.empty 0))
  UnaryExpression operator operand | operator `elem` ["&", "*", "-", "!", "~"] -> do
    planned <- planExpression region layout operand
    pure $ do
      Plan inner names written callees scratch <- planned
      let code = if operator == "&" || operator == "*"
            then inner
            else \slots env -> bindResult (inner slots env) (action env . applyUnary spanValue operator)
      pure (Plan code names written callees scratch)
  BinaryExpression (Located _ (NameExpression (name :| []))) "=" right | region == LoopRegion -> do
    planned <- planExpression region layout right
    pure $ do
      position <- Map.lookup name layout
      Plan inner names written callees scratch <- planned
      let code slots env = bindResult (inner slots env) $ \value -> do
            liftStep (unsafeWriteIOArray slots position value)
            pure UnitValue
      pure (Plan code (Set.insert name names) (Set.insert name written) callees scratch)
  BinaryExpression left operator right | operator `elem` ["+", "-", "*", "/", "%", "<", ">", "<=", ">=", "==", "!=", "&&", "||"] -> do
    lhs <- planExpression region layout left
    rhs <- planExpression region layout right
    pure $ do
      a@(Plan leftCode _ _ _ _) <- lhs
      b@(Plan rightCode _ _ _ _) <- rhs
      let apply = scalar spanValue operator
          code slots env = bindResult (leftCode slots env) $ \x ->
            if operator == "&&" || operator == "||"
              then bindResult (boolean env spanValue x) $ \truth ->
                if truth == (operator == "||")
                  then pure (BoolValue truth)
                  else bindResult (rightCode slots env) (\y -> fmap BoolValue (boolean env spanValue y))
              else bindResult (rightCode slots env) (action env . apply x)
      pure (joined code [a, b])
  CallExpression callee arguments | region == LoopRegion -> do
    target <- planCallee layout callee (length arguments)
    args <- traverse (planExpression region layout) arguments
    pure $ do
      (prefix, invoke, needed) <- target
      plans <- sequence args
      let code = withArguments plans (invoke spanValue)
          Plan combined names written callees scratch = joined code plans
      pure (Plan combined names written (Set.insert prefix callees) (max needed scratch))
  IndexExpression target index -> do
    receiver <- planExpression region layout target
    subscript <- planExpression region layout index
    pure $ do
      a@(Plan receiverCode _ _ _ _) <- receiver
      b@(Plan indexCode _ _ _ _) <- subscript
      let code slots env = bindResult (receiverCode slots env) $ \value ->
            bindResult (indexCode slots env) (action env . readIndex spanValue value)
      pure (joined code [a, b])
  MemberExpression target member | region == ClosedRegion -> do
    planned <- planExpression region layout target
    pure $ do
      inner@(Plan code _ _ _ _) <- planned
      let access slots env = bindResult (code slots env)
            (\value -> action env (readMember spanValue value (locatedValue member)))
      pure (joined access [inner])
  RecordExpression path fields | region == ClosedRegion -> do
    planned <- traverse planField fields
    pure $ do
      named <- sequence planned
      let labels = map fst named
          construct = recordConstructor path labels
          build = withArguments (map snd named)
            (\_ env values -> pure (inDeclaredRecord (envRecordFields env) (construct (zip labels values))))
      pure (joined build (map snd named))
  BlockExpression block -> planBlock region layout block
  IfExpression condition thenBlock elseBranch -> do
    test <- planExpression region layout condition
    taken <- planBlock region layout thenBlock
    alternative <- case elseBranch of
      Nothing -> pure (Just (Plan (\_ _ -> pure UnitValue) Set.empty Set.empty Set.empty 0))
      Just branch -> planExpression region layout branch
    pure $ do
      a@(Plan testCode _ _ _ _) <- test
      b@(Plan thenCode _ _ _ _) <- taken
      c@(Plan elseCode _ _ _ _) <- alternative
      let selected = case elseBranch of
            Nothing -> \slots env -> thenCode slots env >> pure UnitValue
            Just _ -> thenCode
          code slots env = bindResult (testCode slots env) $ \value ->
            bindResult (boolean env spanValue value) $ \truth ->
              if truth then selected slots env else elseCode slots env
      pure (joined code [a, b, c])
  _ -> pure Nothing
 where
  planField (Located _ field) = do
    let name = locatedValue (fieldInitName field)
        value = maybe (Located spanValue (NameExpression (name :| []))) id (fieldInitValue field)
    planned <- planExpression region layout value
    pure ((name,) <$> planned)

planBlock :: Region -> Map.Map Text Int -> Located Block -> Evaluator (Maybe Plan)
planBlock region layout (Located _ block) = do
  statements <- traverse planStatement (blockStatements block)
  final <- traverse (planExpression region layout) (blockResult block)
  pure $ do
    leading <- sequence statements
    trailing <- sequence final
    let plans = leading <> maybe [] (: []) trailing
        finish = case trailing of
          Nothing -> \_ _ -> pure UnitValue
          Just (Plan finalCode _ _ _ _) -> finalCode
        code = foldr before finish leading
        before (Plan first _ _ _ _) rest slots env = bindResult (first slots env) (\_ -> rest slots env)
    pure (joined code plans)
 where
  planStatement (Located _ (ExpressionStatement expression)) = planExpression region layout expression
  planStatement _ = pure Nothing

joined :: Code -> [Plan] -> Plan
joined code plans = Plan code
  (Set.unions [names | Plan _ names _ _ _ <- plans])
  (Set.unions [written | Plan _ _ written _ _ <- plans])
  (Set.unions [callees | Plan _ _ _ callees _ <- plans])
  (foldl max 0 [scratch | Plan _ _ _ _ scratch <- plans])

argumentsCode :: [Plan] -> Slots -> Env -> Step [Value]
argumentsCode plans = foldr prepend (\_ _ -> pure []) plans
 where
  prepend (Plan code _ _ _ _) rest slots env = bindResult (code slots env) $ \value ->
    fmap (value :) (rest slots env)

{-| Prepare common arities without materializing intermediate argument results. -}
withArguments :: [Plan] -> (Slots -> Env -> [Value] -> Step Value) -> Code
withArguments plans invoke = case plans of
  [] -> \slots env -> invoke slots env []
  [Plan first _ _ _ _] -> \slots env ->
    bindResult (first slots env) (\a -> invoke slots env [a])
  [Plan first _ _ _ _, Plan second _ _ _ _] -> \slots env ->
    bindResult (first slots env) $ \a ->
      bindResult (second slots env) (\b -> invoke slots env [a, b])
  [Plan first _ _ _ _, Plan second _ _ _ _, Plan third _ _ _ _] -> \slots env ->
    bindResult (first slots env) $ \a ->
      bindResult (second slots env) $ \b ->
        bindResult (third slots env) (\c -> invoke slots env [a, b, c])
  _ -> let arguments = argumentsCode plans
        in \slots env -> bindResult (arguments slots env) (invoke slots env)

planCallee :: Map.Map Text Int -> Located Expression -> Int -> Evaluator (Maybe (Text, Invocation, Int))
planCallee layout callee arity = do
  native <- if arity == 3 then nativeCallee callee else pure Nothing
  case native of
    Just (prefix, invoke) -> pure (Just (prefix,
      \spanValue _ env values -> action env (invoke (Just spanValue) values), 0))
    Nothing -> closedCallee (Map.size layout) callee arity

closedCallee :: Int -> Located Expression -> Int -> Evaluator (Maybe (Text, Invocation, Int))
closedCallee offset (Located _ (NameExpression (name :| []))) arity = do
  local <- lookupLocal name
  found <- lookupModule name
  case (local, found) of
    (Nothing, Just (FunctionValue closure))
      | not (functionAsync function)
      , closureSelf closure == Nothing
      , Just _ <- closureCaptured closure
      , null (exclusiveParameters function)
      , length parameters == arity
      , Set.size (Set.fromList names) == arity
      , all ((== Nothing) . parameterDefault . locatedValue) parameters
      , Just (Located _ body) <- functionBody function -> do
          let layout = Map.fromList (zip names [offset ..])
          planned <- case body of
            ExpressionBody expression -> planExpression ClosedRegion layout expression
            BlockBody block -> planBlock ClosedRegion layout block
          pure $ do
            Plan code _ _ _ _ <- planned
            let positions = take arity [offset ..]
                invoke spanValue slots env values =
                  bindResult (action env (tally "closure call" >>
                    if envDepth env > callLimit
                      then descend (Just spanValue) >> pure UnitValue
                      else pure UnitValue)) $ \_ -> do
                        liftStep (install slots offset values)
                        finallyStep (code slots env)
                          (mapM_ (\position -> unsafeWriteIOArray slots position UnitValue) positions)
            pure (name, invoke, arity)
     where
      function = closureFunction closure
      parameters = functionParameters function
      names = map (locatedValue . parameterName . locatedValue) parameters
    _ -> pure Nothing
 where
  -- All argument calls finish before this shared scratch region is written.
  install _ _ [] = pure ()
  install slots position (value : rest) = do
    unsafeWriteIOArray slots position value
    install slots (position + 1) rest
closedCallee _ _ _ = pure Nothing

{-# INLINE boolean #-}
boolean :: Env -> Span -> Value -> Step Bool
boolean _ _ (BoolValue flag) = pure flag
boolean env spanValue value = fmap (== BoolValue True)
  (action env (BoolValue <$> expectBool spanValue value))

scalar :: Span -> Text -> Value -> Value -> Evaluator Value
scalar spanValue operator = case operator of
  "+" -> arithmetic CheckedAdd (+)
  "-" -> arithmetic CheckedSubtract (-)
  "*" -> arithmetic CheckedMultiply (*)
  "%" -> \left right -> case (left, right) of
    (IntValue a x, IntValue b y) | y /= 0 -> pure (IntValue (integerKindMeet a b) (rem x y))
    _ -> general left right
  "<" -> comparison (<)
  ">" -> comparison (>)
  "<=" -> comparison (<=)
  ">=" -> comparison (>=)
  "==" -> comparison (==)
  "!=" -> comparison (/=)
  _ -> general
 where
  general = combine spanValue operator
  arithmetic operation operation' left right = case (left, right) of
    (IntValue a x, IntValue b y) -> checkedResult spanValue (integerKindMeet a b) operation (operation' x y)
    _ -> general left right
  comparison predicate left right = case (left, right) of
    (IntValue _ x, IntValue _ y) -> pure (BoolValue (predicate x y))
    _ -> general left right

nativeCallee :: Located Expression -> Evaluator (Maybe (Text, Maybe Span -> [Value] -> Evaluator Value))
nativeCallee (Located primitiveSpan expression) = case path expression of
  Just names@(first : _) -> do
    local <- lookupLocal first
    found <- lookupModule (Text.intercalate "." names)
    pure $ case (local, found) of
      (Nothing, Just (FunctionValue closure)) -> (first,) <$> multiMapWrapper closure
      (Nothing, Just (BuiltinValue MultiMapAddBuiltin)) -> Just (first, \callSpan -> callMultiMapAdd (maybe primitiveSpan id callSpan))
      (Nothing, Just (BuiltinValue MultiMapContainsBuiltin)) -> Just (first, \callSpan -> callMultiMapContains (maybe primitiveSpan id callSpan))
      _ -> Nothing
  _ -> pure Nothing
 where
  path (NameExpression names) = Just (foldr (:) [] names)
  path (MemberExpression (Located _ target) member) = (<> [locatedValue member]) <$> path target
  path _ = Nothing

readsOf :: Located Expression -> Set Text
readsOf (Located _ expression) = case expression of
  NameExpression (name :| []) -> Set.singleton name
  UnaryExpression _ operand -> readsOf operand
  BinaryExpression left _ right -> readsOf left <> readsOf right
  CallExpression callee arguments ->
    let recv = case callee of
          Located _ (MemberExpression target _) -> readsOf target
          _ -> Set.empty
     in recv <> Set.unions (map readsOf arguments)
  MemberExpression target _ -> readsOf target
  IndexExpression target index -> readsOf target <> readsOf index
  MultiIndexExpression target indices -> foldMap readsOf (target : indices)
  BlockExpression block -> readsOfBlock block
  IfExpression condition thenBlock elseBranch -> readsOf condition <> readsOfBlock thenBlock <> maybe Set.empty readsOf elseBranch
  WhileExpression _ condition body -> readsOf condition <> readsOfBlock body
  LoopExpression _ body -> readsOfBlock body
  ForExpression _ binder iterated body ->
    let bodyReads = case locatedValue binder of
          BindingPattern (Located _ nm) -> Set.delete nm (readsOfBlock body)
          _ -> readsOfBlock body
     in readsOf iterated <> bodyReads
  RangeExpression mLow _ mHigh -> maybe Set.empty readsOf mLow <> maybe Set.empty readsOf mHigh
  _ -> Set.empty

readsOfBlock :: Located Block -> Set Text
readsOfBlock (Located _ block) =
  let (readsAcc, _) = foldl' step (Set.empty, Set.empty) (blockStatements block)
      finalReads = maybe Set.empty (\result -> Set.difference (readsOf result) boundInBlock) (blockResult block)
      boundInBlock = snd (foldl' step (Set.empty, Set.empty) (blockStatements block))
   in readsAcc <> finalReads
 where
  step (acc, bound) (Located _ stmt) = case stmt of
    ExpressionStatement expression -> (acc <> Set.difference (readsOf expression) bound, bound)
    DeclarationStatement (Located _ (BindingDeclaration _ _ (Located _ name) _ rhs _)) ->
      (acc <> Set.difference (readsOf rhs) bound, Set.insert name bound)
    _ -> (acc, bound)
