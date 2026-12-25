{-| @Eval.Module — evaluates a resolved module -}
{-| The evaluator's core. What a caller reaches to run a program is
    [[Eval Program]], which depends on this rather than the other way round. -}
module Pudu.Eval
  ( EvalOutcome (..)
  , awaitTask
  , callClosure
  , callNeeds
  , evaluate
  , evaluateBlockInFrame
  , outcomeOf
  , runCounted
  , runWithEffects
  , scopeTo
  ) where

import Pudu.Eval.TypeWitness (selectTypes, witnessOf)
import Pudu.Eval.Record (recordConstructor)
import Data.Map.Strict (Map)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.IntMap.Strict as IntMap
import qualified Data.Map.Strict as Map
import qualified Data.Sequence as Seq
import Data.Text (Text)
import Pudu.Diagnostic (Diagnostic)
import Pudu.Eval.Env
  ( declaredOrder
  , Env (..)
  , integerKindAt
  , tally
  , Eval (..)
  , Evaluator (..)
  , abortAt
  , capturedFrames
  , bind
  , expectBool
  , lookupName
  , unwind
  , Unwind (..)
  , withFrame
  , withNewFrame
  , adopt
  , adoptNames
  , releaseTemporary
  , registerOwnedValue
  , transferTemporaryDrops
  , withTemporaryDrops
  , updateExisting, Fixed (..), changeFixed
  )
import Pudu.Eval.Runtime (withRuntimeEnv)
import Pudu.Eval.Compile (Walker (..), blockIntroducesBindings, compileBody)
import Pudu.Eval.Compile.Walker (unmatchedBinding)
import Pudu.Eval.Loop
  ( LoopNeeds (..)
  , evaluateFor
  , forReads
  , evaluateLoop
  , evaluateWhile
  , evaluateWhileLet
  )
import Pudu.Eval.Call
  ( CallNeeds (..)
  , evaluateCall
  , evaluateScope
  , lastPathSegment
  , pathValue
  , readPath
  )
import qualified Pudu.Eval.Call as Call
import Pudu.Eval.Call.Path (readName)
import Pudu.Eval.Match (integerLiteralValue, literalValue, matchPattern)
import Pudu.Eval.Keyed (setContains, setFromMembers)
import Pudu.Eval.Operator (applyUnary, combine, readIndex, readMember, unwrapTry)
import Pudu.Eval.Order (comparableValue)
import Pudu.Eval.Place (placeOf, storeName, storePlace)
import Pudu.Eval.Capture (callsItself, reachableNames)
import Pudu.Eval.Render (renderValue, valueKind)
import Pudu.Eval.Watch (beingWatched, reaching)
import Pudu.Eval.Value
  ( Closure (..)
  , Value (..)
  )
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Pattern (patternBindings)
import Pudu.Ownership (moveOperator)
import Pudu.Frontend.Syntax.Tree
  ( Literal (IntegerValue, ResolvedInteger)
  , Block (..)
  , lambdaName
  , FieldInit (..)
  , Declaration (..)
  , Expression (..)
  , MatchArm (..)
  , Pattern (WildcardPattern)
  , Statement (..)
  )
import Data.IORef (IORef, newIORef)
import System.Environment (lookupEnv)
import Data.Unique (newUnique)
import Pudu.Source (Span)

{-| @Eval.Outcome — a value or the diagnostic that stopped evaluation -}
data EvalOutcome = EvalOutcome
  { outcomeValue :: !(Maybe Value)
  , outcomeDiagnostics :: ![Diagnostic]
  }
  deriving stock (Eq, Show)

runCounted :: Maybe (IORef (Map.Map Text Int)) -> Evaluator Value -> IO EvalOutcome
runCounted counters (Evaluator action) = do
  -- A program's run compiles its function bodies unless the tree walker is
  -- asked for by name; it is the reference the compiled bodies are held to.
  -- `PUDU_VM=off` likewise keeps every loop off the register VMs.
  mode <- lookupEnv "PUDU_EVAL"
  bodies <- if mode == Just "tree" then pure Nothing else Just <$> newIORef IntMap.empty
  vm <- lookupEnv "PUDU_VM"
  run <- newUnique
  withRuntime $ \env ->
    outcomeOf <$> action (changeFixed (\fixed -> fixed
      { fixedEffects = True, fixedTally = counters, fixedCompiledBodies = bodies
      , fixedVm = vm /= Just "off", fixedVmRun = Just run }) env)

{-| Run an evaluation, choosing whether the program may reach the world.

    Compile-time folding passes `False`: a constant is evaluated while the
    compiler runs, and letting it read a file or print would make compilation
    depend on the world the compiler happened to be in, and would produce output
    nobody asked for. -}
runWithEffects :: Bool -> Evaluator Value -> IO EvalOutcome
runWithEffects effects (Evaluator action) =
  withRuntime $ \env -> outcomeOf <$> action (changeFixed (\fixed -> fixed{fixedEffects = effects}) env)

{-| Allocate one resource set for a run and close it on every exit path.

    Workers stop before secured connections, sockets, and handles close, so a
    child cannot race teardown while finishing an effect. Independent evaluations own disjoint
    stores and therefore cannot invalidate one another's tokens. -}
withRuntime :: (Env -> IO EvalOutcome) -> IO EvalOutcome
withRuntime action = do
  (outcome, problems) <- withRuntimeEnv action
  pure outcome{outcomeDiagnostics = outcomeDiagnostics outcome <> problems}

{-| What a finished evaluation answers with. A control transfer that reached the
    top is the value it carried; only an abort has nothing to answer. -}
outcomeOf :: Eval Value -> EvalOutcome
outcomeOf outcome = case outcome of
  Done value _ -> EvalOutcome{outcomeValue = Just value, outcomeDiagnostics = []}
  Unwound (ReturnUnwind value) _ ->
    EvalOutcome{outcomeValue = Just value, outcomeDiagnostics = []}
  Unwound _ _ -> EvalOutcome{outcomeValue = Just UnitValue, outcomeDiagnostics = []}
  Aborted stop -> EvalOutcome{outcomeValue = Nothing, outcomeDiagnostics = [stop]}

evaluateBlock :: Located Block -> Evaluator Value
evaluateBlock located@(Located _ block)
  | blockIntroducesBindings block = withNewFrame (evaluateBlockInFrame located)
  | otherwise = evaluateBlockInFrame located

{-| Interactive top-level bindings use the frame their context retains. Nested
    lexical blocks still enter through evaluateBlock and keep normal scoping. -}
evaluateBlockInFrame :: Located Block -> Evaluator Value
evaluateBlockInFrame (Located _ block) = do
  watched <- beingWatched
  let step :: Span -> Evaluator a -> Evaluator a
      step = if watched then reaching else const id
  mapM_ (\statement -> step (locatedSpan statement) (evaluateStatement statement)) (blockStatements block)
  case blockResult block of
    Nothing -> pure UnitValue
    Just expression -> step (locatedSpan expression) (evaluate expression)

evaluateStatement :: Located Statement -> Evaluator ()
evaluateStatement (Located _ statement) = case statement of
  DeclarationStatement (Located _ (BindingDeclaration _ _ name _ value _)) -> do
    evaluated <- evaluate value
    bind (locatedValue name) evaluated
    adopt name
  DeclarationStatement _ -> pure ()
  ExpressionStatement expression -> evaluate expression >>= releaseTemporary (locatedSpan expression)
  ReturnStatement Nothing -> unwind (ReturnUnwind UnitValue)
  ReturnStatement (Just expression) -> do
    value <- evaluate expression
    unwind (ReturnUnwind value)
  BreakStatement label value -> do
    carried <- maybe (pure UnitValue) evaluate value
    unwind (BreakUnwind (fmap locatedValue label) carried)
  ContinueStatement label -> unwind (ContinueUnwind (fmap locatedValue label))
  {-| The bindings enter the frame already open rather than a new one, which is
      what makes them visible to every statement after this. The fallback needs
      no forcing: typing has already established that it cannot reach them. -}
  LetElseStatement pattern' subject fallback -> do
    value <- evaluate subject
    case matchPattern pattern' value of
      Just bindings -> mapM_ (uncurry bind) bindings >> adoptNames (patternBindings pattern')
      Nothing -> releaseTemporary (locatedSpan subject) value >> evaluateBlock fallback >> pure ()
  {-| A destructuring binding has no fallback, because the parser admitted only
      a pattern that tests nothing a binding could not answer. What is left is a
      sequence's length, and a sequence of the wrong length is reported here —
      where the binding is, with the pattern the reader wrote beside it. -}
  LetPatternStatement _ (Located _ WildcardPattern) _ subject ->
    evaluate subject >>= releaseTemporary (locatedSpan subject)
  LetPatternStatement _ pattern' _ subject -> do
    value <- evaluate subject
    case matchPattern pattern' value of
      Just bindings -> mapM_ (uncurry bind) bindings >> adoptNames (patternBindings pattern')
      Nothing -> unmatchedBinding pattern' value
  InvalidStatement -> pure ()

{-| Evaluation is not counted per expression.

    A tally on every node of every program costs more than it reports: measured
    on a quarter-megabyte parse, a bind there took the run from 0.93s to 1.50s,
    and writing it against the environment directly still left it at 1.30s.
    `evaluate` is the hottest function in the evaluator and nothing belongs in
    it that the program did not ask for.

    What is counted is counted where the evaluator already stops: a name lookup,
    which every way of reaching a name goes through, and the constructs that
    already open a block to do their work. Those are the costs worth knowing and
    they are free to take. -}
{-| What a loop needs of the evaluator, tied once here. -}
{-| What a call needs of the evaluator, tied once here. -}
{-| Calling, awaiting, and scoping with the record already supplied, so a
    caller that only wants to run something does not have to know there is one.
    [[Eval Program]] and the loop forms reach these. -}
callClosure :: Closure -> [Value] -> Maybe Span -> Evaluator Value
callClosure = Call.callClosure callNeeds

awaitTask :: Span -> Value -> Evaluator Value
awaitTask = Call.awaitTask callNeeds

scopeTo :: [Map Text Value] -> Value -> Value
scopeTo = Call.scopeTo

callNeeds :: CallNeeds
callNeeds = CallNeeds{callEvaluate = evaluate, callBlock = evaluateBlock, callCompile = compileBody walker}

{-| The tree walker, handed to the compiler for what it does not compile. -}
walker :: Walker
walker =
  Walker
    { walkExpression = evaluate
    , walkStatement = evaluateStatement
    , walkLoopNeeds = loopNeeds
    , walkCallNeeds = callNeeds
    , walkSlots = Nothing
    , walkLocals = Nothing
    }

{-| A range's end, which must be a whole number.

    The checker already requires it, so reaching this means an `unsafe` region
    or a foreign value produced something else, and a range built from it would
    silently cover nothing. -}
rangeBound :: Span -> Value -> Evaluator Integer
rangeBound spanValue value = case value of
  IntValue _ number -> pure number
  _ ->
    abortAt (Just spanValue) "E7001"
      ("a range end must be a whole number, not a " <> valueKind value) Nothing

loopNeeds :: LoopNeeds
loopNeeds =
  LoopNeeds
    { loopEvaluate = evaluate
    , loopTurn = withFrame
    , loopBlock = evaluateBlock
    , loopClosure = callClosure
    }

evaluate :: Located Expression -> Evaluator Value
evaluate = evaluateHere

evaluateHere :: Located Expression -> Evaluator Value
evaluateHere (Located spanValue expression) = case expression of
  {-| A literal is built as the type inference gave it, not as it was spelled.
      A suffix says the kind outright; without one the checker's answer for this
      span is the kind, and only where it has none is the platform integer the
      right default. -}
  LiteralExpression literal -> case literal of
    IntegerValue _ -> do
      selected <- integerKindAt spanValue
      pure (integerLiteralValue selected literal)
    ResolvedInteger kind number -> pure (IntValue kind number)
    _ -> pure (literalValue literal)
  NameExpression names -> readPath spanValue names
  UnaryExpression operator operand
    | operator == moveOperator -> moveOut operand
    | otherwise -> evaluate operand >>= applyUnary spanValue operator
  BinaryExpression left operator right -> applyBinary spanValue left operator right
  CallExpression callee arguments -> evaluateCall callNeeds spanValue callee arguments
  MemberExpression target member -> do
    tally "member"
    {-| A member access on a linked module is a name, not a read: `Std.Char.toUpper`
        is one binding, while `record.field.inner` is two reads. Trying the whole
        chain as a path first is what lets a module's function be passed as a
        value, which is how `mapChars(text, Char.toUpper)` works at all. -}
    linked <- pathValue expression
    case linked of
      Just value -> pure value
      Nothing -> do
        value <- evaluate target
        readMember spanValue value (locatedValue member)
  {-| Both ends are evaluated once, here, so a range used twice reads its ends
      once each rather than once per use. -}
  RangeExpression lower inclusive upper -> do
    low <- mapM (fmap (rangeBound spanValue) . evaluate) lower
    high <- mapM (fmap (rangeBound spanValue) . evaluate) upper
    RangeValue <$> sequence low <*> pure inclusive <*> sequence high
  IndexExpression target index -> do
    tally "index"
    container <- evaluate target
    key <- evaluate index
    readIndex (locatedSpan index) container key
  {-| Checking rewrites every accepted multi-index into a call, so one that
      reaches here was never checked. -}
  MultiIndexExpression _ _ ->
    abortAt (Just spanValue) "E7001" "this indexing was not checked" Nothing
  TryExpression target -> do
    value <- evaluate target
    unwrapTry spanValue value
  AwaitExpression target -> evaluate target >>= awaitTask spanValue
  TupleExpression members -> case members of
    [] -> pure UnitValue
    _ -> withTemporaryDrops $ do
      values <- evaluateOwnedExpressions members
      transferTemporaryDrops
      pure (TupleValue values)
  ArrayExpression members -> withTemporaryDrops $ do
    values <- evaluateOwnedExpressions members
    transferTemporaryDrops
    pure (ArrayValue (Seq.fromList values))
  SetExpression members -> do
    withTemporaryDrops $ do
      values <- evaluateOwnedExpressions members
      case filter (not . comparableValue) values of
        offender : _ ->
          abortAt (Just spanValue) "E7008"
            ("a " <> valueKind offender <> " cannot be a set member")
            (Just "use a value the language can order, such as text, a number, or a tuple of those")
        [] -> transferTemporaryDrops >> pure (setFromMembers values)
  UnsafeExpression _ body -> evaluateBlock body
  MacroCall _ _ ->
    abortAt (Just spanValue) "E7001" "macro call reached evaluation unexpanded" Nothing
  {-| Types are erased at run time, so a type application evaluates to what it
      was applied to. It exists to tell the checker which instantiation was
      meant, and the checker has already been told by the time this runs. -}
  TypeApplication target arguments -> do
    value <- evaluate target
    case value of
      FunctionValue closure -> do
        chosen <- mapM witnessOf arguments
        pure (FunctionValue (selectTypes chosen closure))
      TraitMethodValue provider member _ | [receiver] <- arguments ->
        TraitMethodValue provider member . Just <$> witnessOf receiver
      _ -> pure value
  LambdaExpression value -> do
    {-| A literal captures the environment it was written in, so calling it
        later means what it meant then. A declaration does not, and the two
        cases are distinguished by this field rather than by asking what kind
        of function it is.

        What it captures is what it can reach: module scope whole, and of the
        frames a call pushed, only the names the literal mentions. Capturing the
        whole stack kept every value that happened to be in scope alive for as
        long as the literal was. -}
    captured <- capturedFrames (reachableNames value)
    pure (FunctionValue (Closure lambdaName value Nothing Nothing (Just captured) [] Nothing (callsItself value)))
  ScopeExpression body -> evaluateScope callNeeds spanValue body
  RecordExpression path fields -> do
    withTemporaryDrops $ do
      values <- mapM (evaluateFieldInit spanValue) fields
      record <- declaredOrder (recordConstructor path (map (locatedValue . fieldInitName . locatedValue) fields) values)
      transferTemporaryDrops
      pure record
  {-| A record that is another record with some fields different.

      The base is evaluated first and its fields kept in the order it declared
      them, so an update does not reorder what it did not mention — two records
      of one type compare and render the same whether either was written
      whole or as a change to the other.

      Every field of the result is decided before the record is returned. A
      field left as a pending choice would hold both the record it came from
      and this update's written fields, so a record updated in a loop would
      keep every earlier version, and everything those versions held, alive. -}
  RecordUpdateExpression path source fields -> do
    base <- evaluate source
    withTemporaryDrops $ do
      written <- mapM (evaluateFieldInit spanValue) fields
      case base of
        RecordValue heldName held -> do
          let updated = [(name, maybe value id (lookup name written)) | (name, value) <- held]
          foldr (\(_, value) rest -> value `seq` rest) () updated
            `seq` transferTemporaryDrops >> pure (RecordValue heldName updated)
        _ ->
          abortAt (Just spanValue) "E7001"
            (lastPathSegment path <> " can only be updated from a record of the same type")
            Nothing
  BlockExpression block -> evaluateBlock block
  IfExpression condition thenBlock elseBranch -> do
    test <- evaluate condition
    truth <- expectBool spanValue test
    if truth
      then case elseBranch of
        Nothing -> evaluateBlock thenBlock >> pure UnitValue
        Just _ -> evaluateBlock thenBlock
      else case elseBranch of
        Nothing -> pure UnitValue
        Just branch -> evaluate branch
  IfLetExpression pattern' subject thenBlock elseBranch -> do
    value <- evaluate subject
    case matchPattern pattern' value of
      Just bindings -> withFrame bindings $ adoptNames (patternBindings pattern') >> case elseBranch of
        Nothing -> evaluateBlock thenBlock >> pure UnitValue
        Just _ -> evaluateBlock thenBlock
      Nothing -> do
        releaseTemporary (locatedSpan subject) value
        case elseBranch of
          Nothing -> pure UnitValue
          Just branch -> evaluate branch
  MatchExpression scrutinee arms -> do
    subject <- evaluate scrutinee
    evaluateArms spanValue subject arms
  WhileExpression label condition body ->
    evaluateWhile loopNeeds spanValue (fmap locatedValue label) condition body
  WhileLetExpression label pattern' subject body ->
    evaluateWhileLet loopNeeds spanValue (fmap locatedValue label) pattern' subject body
  LoopExpression label body -> evaluateLoop loopNeeds spanValue (fmap locatedValue label) body
  ForExpression label binder iterated body -> do
    sequence' <- evaluate iterated
    evaluateFor loopNeeds (forReads (locatedValue binder) body) spanValue (fmap locatedValue label) binder sequence' body
  {-| A compile-time loop is unrolled before checking, so one that reaches
      evaluation means derive instantiation did not run: the same refusal
      class as an unexpanded macro call. -}
  ComptimeForExpression _ ->
    abortAt (Just spanValue) "E7001" "compile-time loop reached evaluation unexpanded" Nothing
  InvalidExpression -> abortAt (Just spanValue) "E7001" "cannot evaluate invalid syntax" Nothing

{-| A use that moves a value needing drop reads it and leaves its binding
    holding nothing, so the scope that declared it does not drop it again. -}
moveOut :: Located Expression -> Evaluator Value
moveOut operand@(Located at held) = case held of
  NameExpression (name :| []) -> do
    value <- readPath at (name :| [])
    _ <- updateExisting name UnitValue
    pure value
  _ -> evaluate operand

evaluateFieldInit :: Span -> Located FieldInit -> Evaluator (Text, Value)
evaluateFieldInit recordSpan (Located _ field) = do
  let name = locatedValue (fieldInitName field)
      ownerSpan = maybe (locatedSpan (fieldInitName field)) locatedSpan (fieldInitValue field)
  value <- case fieldInitValue field of
    Just expression -> evaluate expression
    Nothing -> do
      found <- lookupName name
      case found of
        Just existing -> pure existing
        Nothing -> abortAt (Just recordSpan) "E7001" ("undefined name " <> name) Nothing
  registerOwnedValue ownerSpan value
  pure (name, value)

{-| Evaluate consumed aggregate members in source order, registering each
    result before a later member can stop. -}
evaluateOwnedExpressions :: [Located Expression] -> Evaluator [Value]
evaluateOwnedExpressions [] = pure []
evaluateOwnedExpressions (located : rest) = do
  value <- evaluate located
  registerOwnedValue (locatedSpan located) value
  (value :) <$> evaluateOwnedExpressions rest

evaluateArms :: Span -> Value -> [Located MatchArm] -> Evaluator Value
evaluateArms spanValue subject arms = case arms of
  [] ->
    abortAt (Just spanValue) "E7011" ("no match arm accepted " <> renderValue subject)
      (Just "add a case that covers this value")
  Located _ arm : rest -> case matchPattern (armPattern arm) subject of
    Nothing -> evaluateArms spanValue subject rest
    Just bindings -> do
      guarded <- withFrame bindings (evaluateGuard (armGuard arm))
      if guarded
        then withFrame bindings (adoptNames (patternBindings (armPattern arm)) >> evaluate (armBody arm))
        else evaluateArms spanValue subject rest

evaluateGuard :: Maybe (Located Expression) -> Evaluator Bool
evaluateGuard guard = case guard of
  Nothing -> pure True
  Just expression -> do
    value <- evaluate expression
    case value of
      BoolValue flag -> pure flag
      _ -> pure False

applyBinary :: Span -> Located Expression -> Text -> Located Expression -> Evaluator Value
applyBinary spanValue left operator right = case operator of
  "=" -> case left of
    Located targetSpan (NameExpression (name :| [])) -> do
      value <- evaluateOperand right
      storeName targetSpan name value
      pure UnitValue
    _ -> do
      target <- placeOf evaluate left
      case target of
        Just place -> do
          value <- evaluateOperand right
          storePlace place value
          pure UnitValue
        Nothing -> abortAt (Just spanValue) "E7001" "assignment target is not a place" Nothing
  "&&" -> do
    leftValue <- evaluateOperand left
    truth <- expectBool spanValue leftValue
    if not truth then pure (BoolValue False) else evaluateOperand right >>= expectBoolValue spanValue
  "||" -> do
    leftValue <- evaluateOperand left
    truth <- expectBool spanValue leftValue
    if truth then pure (BoolValue True) else evaluateOperand right >>= expectBoolValue spanValue
  "in" -> do
    candidate <- evaluateOperand left
    container <- evaluateOperand right
    case container of
      SetValue _ -> pure (BoolValue (setContains container candidate))
      _ -> abortAt (Just spanValue) "E7001"
        ("membership needs a Set, found a " <> valueKind container) Nothing
  _ -> do
    leftValue <- evaluateOperand left
    rightValue <- evaluateOperand right
    combine spanValue operator leftValue rightValue

evaluateOperand :: Located Expression -> Evaluator Value
{-# INLINE evaluateOperand #-}
evaluateOperand located@(Located spanValue expression) = case expression of
  LiteralExpression (ResolvedInteger kind number) -> pure (IntValue kind number)
  NameExpression (name :| []) -> readName spanValue name
  _ -> evaluate located

expectBoolValue :: Span -> Value -> Evaluator Value
expectBoolValue spanValue value = BoolValue <$> expectBool spanValue value
