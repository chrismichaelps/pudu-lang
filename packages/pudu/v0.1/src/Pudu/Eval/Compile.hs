{-| @Pudu.Eval.Compile.Module — function bodies turned into closures once -}
module Pudu.Eval.Compile
  ( Walker (..)
  , Code
  , compileBody
  , blockIntroducesBindings
  ) where

import Data.Char (isUpper)
import Data.IORef (newIORef)
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.IntMap.Strict as IntMap
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import qualified Data.Sequence as Seq
import qualified Data.Set as Set
import Pudu.Eval.Env
  ( declaredOrder
  , Evaluator (..)
  , Unwind (..)
  , abortAt
  , adoptNames
  , bind
  , expectBool
  , integerKindAt
  , lookupLocal
  , lookupModule
  , lookupName
  , readSlot
  , runtimeIO
  , writeSlot
  , tally
  , registerOwnedValue
  , releaseTemporary
  , transferTemporaryDrops
  , unwind
  , withTemporaryDrops
  , withNewFrame
  )
import Pudu.Eval.Call (CallNeeds (..), callClosure, dispatchCall, evaluateCall, prepareMember)
import Pudu.Eval.Call.Argument (argumentPlace, chosenByElement)
import Pudu.Eval.Call.Enter (enterWith, entersDirectly)
import Pudu.Eval.Call.Path (flattenPath, pathValue, qualifiedParts)
import Pudu.Eval.Record (recordConstructor)
import Pudu.Eval.Compile.Layout (boundNames, slotLayout)
import Pudu.Eval.Compile.Operation (operationFor)
import Pudu.Eval.Compile.Site (callParts, directCallee, lendsExclusively, siteEntry)
import Pudu.Eval.Compile.Walker
import Pudu.Eval.Render (renderValue)
import Pudu.Eval.Loop (LoopNeeds (..), evaluateFor, evaluateLoop, evaluateWhile, evaluateWhileLet, forReads)
import Pudu.Eval.Match (integerLiteralValue, literalValue, matchPattern)
import Pudu.Eval.MultiMap (multiMapWrapper)
import Pudu.Eval.ImplementationHead (ImplementationHead (..))
import Pudu.Eval.Operator (applyUnary, readIndex, readMemberValue, unwrapTry)
import Pudu.Eval.Place (Lent (..), exclusiveParameters, noneLent, plainPlace, storePlace)
import Pudu.Eval.State (Prepared (..))
import Pudu.Eval.Value (Captured (..), Closure (..), Value (..))
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , Declaration (..)
  , Expression (..)
  , FieldInit (..)
  , Function (..)
  , FunctionBody (..)
  , Literal (IntegerValue, ResolvedInteger)
  , MatchArm (..)
  , Parameter (..)
  , Pattern (WildcardPattern)
  , Statement (..)
  , TypeParam (..)
  )
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Syntax.Pattern (patternBindings)
import Pudu.Source (Span, spanStart, unOffset)

{-| Compile a function body, on slots when its binders and accesses admit a
    fixed layout. -}
compileBody :: Walker -> Closure -> FunctionBody -> Evaluator Prepared
compileBody walker closure body = do
  code <- case body of
    BlockBody block -> compileBlock scoped block
    ExpressionBody expression -> compileExpression scoped expression
  pure Prepared{preparedLayout = layout, preparedArity = arity, preparedCode = code}
 where
  function = closureFunction closure
  parameters = map (locatedValue . parameterName . locatedValue) (functionParameters function)
  layout = slotLayout parameters body
  scoped = walker{walkSlots = layout, walkLocals = locals}
  arity
    | functionAsync function || not (null (exclusiveParameters function)) = Nothing
    | otherwise = Just (length parameters)
  declared = case closureCaptured closure of
    Just captured -> capturedFrameCount captured == capturedModuleDepth captured
    Nothing -> False
  locals
    | declared = Just (Set.unions [boundNames body, Set.fromList parameters, witnesses])
    | otherwise = Nothing
  -- A call binds type witnesses beside the parameters, under these names.
  witnesses = Set.fromList $
    "Self" : map (locatedValue . typeParamName . locatedValue) (functionTypeParams function)
      <> maybe [] headParameters (closureImplementation closure)
      <> map fst (closureWitnesses closure)

compileExpression :: Walker -> Located Expression -> Evaluator Code
compileExpression walker located@(Located spanValue expression) = case expression of
  -- A literal's kind is the checker's answer for its span, read once here
  -- rather than each time the literal is reached.
  LiteralExpression literal -> case literal of
    IntegerValue _ -> do
      selected <- integerKindAt spanValue
      let value = integerLiteralValue selected literal
      pure (pure value)
    ResolvedInteger kind number -> let value = IntValue kind number in pure (pure value)
    _ -> let value = literalValue literal in pure (pure value)
  -- A local of a body on slots is read by position; a path that starts at one
  -- is that local's fields, read in turn.
  NameExpression (first :| rest)
    | Just position <- slotOf walker first ->
        pure (foldl (\base field -> base >>= \value -> readMemberValue spanValue value field) (readSlot position) rest)
  NameExpression (first :| rest) -> do
    -- A function bound in module scope does not change once the program is
    -- linked, so it is found once here. A local of the same first name, bound
    -- later by the body, still wins, which is what lexical scope says.
    let written = Text.intercalate "." (first : rest)
    global <- lookupModule written
    case global of
      Just value | settledName walker first, constantName first || isFunction value -> pure (pure value)
      Just function@(FunctionValue _) -> pure $ do
        local <- lookupLocal first
        case local of
          Nothing -> pure function
          Just _ -> walkExpression walker located
      _ -> case rest of
        [] -> pure $ do
          found <- lookupName first
          case found of
            Just value -> pure value
            Nothing -> abortAt (Just spanValue) "E7001" ("undefined name " <> first) Nothing
        _ -> pure (walkExpression walker located)
  TryExpression target -> do
    inner <- compileExpression walker target
    pure (inner >>= unwrapTry spanValue)
  UnaryExpression operator operand -> do
    inner <- compileExpression walker operand
    pure (inner >>= applyUnary spanValue operator)
  BinaryExpression left operator right -> compileBinary walker located left operator right
  BlockExpression block -> compileBlock walker block
  IfExpression condition thenBlock elseBranch -> do
    test <- compileExpression walker condition
    taken <- compileBlock walker thenBlock
    otherwise' <- traverse (compileExpression walker) elseBranch
    let selected = case otherwise' of
          Nothing -> taken >> pure UnitValue
          Just _ -> taken
    pure $ do
      truth <- test >>= expectBool spanValue
      if truth then selected else maybe (pure UnitValue) id otherwise'
  -- The loop itself is the tree walker's, so its step limit and its handling of
  -- `break` and `continue` are written once; only the condition and the body
  -- it runs are compiled.
  WhileExpression label condition body -> do
    test <- compileExpression walker condition
    turn <- compileBlock walker body
    let needs = (turning walker turn){loopEvaluate = const test}
    pure (evaluateWhile needs spanValue (fmap locatedValue label) condition body)
  WhileLetExpression label pattern' subject body -> do
    test <- compileExpression walker subject
    turn <- compileBlock walker body
    let needs = (turning walker turn){loopEvaluate = const test}
    pure (evaluateWhileLet needs spanValue (fmap locatedValue label) pattern' subject body)
  LoopExpression label body -> do
    turn <- compileBlock walker body
    pure (evaluateLoop (turning walker turn) spanValue (fmap locatedValue label) body)
  MemberExpression target member
    | Just (first : _) <- flattenPath expression
    , Just _ <- slotOf walker first -> do
        inner <- compileExpression walker target
        pure (inner >>= \value -> readMemberValue spanValue value (locatedValue member))
  MemberExpression target member
    | Just (first : _) <- flattenPath expression
    , settledName walker first -> do
        linked <- pathValue expression
        case linked of
          Just value -> pure (pure value)
          Nothing -> do
            inner <- compileExpression walker target
            pure (inner >>= \value -> readMemberValue spanValue value (locatedValue member))
  MemberExpression target member -> do
    inner <- compileExpression walker target
    pure $ do
      tally "member"
      -- A chain of names may name a module's member rather than read a value.
      linked <- pathValue expression
      case linked of
        Just value -> pure value
        Nothing -> inner >>= \value -> readMemberValue spanValue value (locatedValue member)
  MultiIndexExpression _ _ ->
    pure (abortAt (Just spanValue) "E7001" "this indexing was not checked" Nothing)
  IndexExpression target index -> do
    container <- compileExpression walker target
    key <- compileExpression walker index
    pure $ do
      tally "index"
      held <- container
      chosen <- key
      readIndex (locatedSpan index) held chosen
  -- Like `while`, the iteration itself is the tree walker's, so every way of
  -- walking a value and the step limit are written once; the body is compiled.
  ForExpression label binder iterated body -> do
    sequenceCode <- compileExpression walker iterated
    turn <- compileBlock walker body
    let needs = turning walker turn
        outer = forReads (locatedValue binder) body
    pure $ do
      sequence' <- sequenceCode
      evaluateFor needs outer spanValue (fmap locatedValue label) binder sequence' body
  IfLetExpression pattern' subject thenBlock elseBranch -> do
    subjectCode <- compileExpression walker subject
    taken <- compileBlock walker thenBlock
    otherwise' <- traverse (compileExpression walker) elseBranch
    pure $ do
      value <- subjectCode
      case matchPattern pattern' value of
        -- Without an `else` the expression answers unit whichever way it went.
        Just bindings -> withBindings (walkSlots walker) bindings $ case otherwise' of
          Nothing -> taken >> pure UnitValue
          Just _ -> taken
        Nothing -> maybe (pure UnitValue) id otherwise'
  TupleExpression [] -> pure (pure UnitValue)
  TupleExpression members -> do
    codes <- mapM (compileExpression walker) members
    pure $ withTemporaryDrops $ do
      values <- evaluateOwnedCodes (zip members codes)
      transferTemporaryDrops
      pure (TupleValue values)
  ArrayExpression members -> do
    codes <- mapM (compileExpression walker) members
    pure $ withTemporaryDrops $ do
      values <- evaluateOwnedCodes (zip members codes)
      transferTemporaryDrops
      pure (ArrayValue (Seq.fromList values))
  RecordExpression path fields -> do
    codes <- mapM (compileFieldInit walker spanValue) fields
    let build = recordConstructor path (map (locatedValue . fieldInitName . locatedValue) fields)
    pure $ withTemporaryDrops $ do
      values <- sequence codes
      record <- declaredOrder (build values)
      transferTemporaryDrops
      pure record
  MatchExpression scrutinee arms -> do
    subject <- compileExpression walker scrutinee
    compiled <- mapM (compileArm walker) arms
    pure (subject >>= chooseArm spanValue (walkSlots walker) compiled)
  -- A module's function called by name, with nothing lent to it, is called
  -- directly: this is the path the call machinery takes for such a call, with
  -- what it decides on every call decided here once.
  CallExpression callee arguments
    | Just (first : rest) <- flattenPath (locatedValue callee)
    , Nothing <- slotOf walker first
    , not (any lendsExclusively arguments) -> do
        resolved <- lookupModule (Text.intercalate "." (first : rest))
        case resolved of
          Just (FunctionValue closure)
            | null (exclusiveParameters (closureFunction closure))
            , directCallee callee closure -> do
                codes <- mapM (compileExpression walker) arguments
                general <- compileCallKnown walker spanValue callee arguments (zip arguments codes)
                known <- runtimeIO (newIORef Nothing)
                let invoke = maybe (\callSpan values -> callClosure (walkCallNeeds walker) closure values callSpan) id (multiMapWrapper closure)
                    enter = case multiMapWrapper closure of
                      Nothing | settledName walker first, not (closureCallsItself closure) ->
                        siteEntry (walkCallNeeds walker) closure known (length codes)
                      _ -> pure Nothing
                    careful = withTemporaryDrops $ do
                      local <- lookupLocal first
                      case local of
                        Just _ -> general
                        Nothing -> do
                          values <- evaluateOwnedCodes (zip arguments codes)
                          result <- invoke (Just spanValue) values
                          transferTemporaryDrops
                          pure result
                pure $ enter >>= maybe careful (\entry -> Evaluator (enterWith entry (Just spanValue) codes))
          _ -> compileCall walker spanValue callee arguments
  CallExpression callee arguments -> compileCall walker spanValue callee arguments
  _ -> pure (walkExpression walker located)

constantName :: Text -> Bool
constantName = maybe False (isUpper . fst) . Text.uncons

isFunction :: Value -> Bool
isFunction value = case value of
  FunctionValue _ -> True
  _ -> False

{-| A call through the call machinery, which reaches the callee, its receiver,
    and each argument through the needs it is given; each is answered by its
    compiled code, found by where it starts and, where two start together, by
    the syntax itself. -}
compileCall :: Walker -> Span -> Located Expression -> [Located Expression] -> Evaluator Code
compileCall walker spanValue callee arguments = case locatedValue callee of
  MemberExpression target (Located _ member)
    | lendsNothing, Nothing <- qualifiedParts (locatedValue callee), not (chosenByElement (locatedValue target)) -> do
        receiver <- compileExpression walker target
        codes <- mapM (compileExpression walker) arguments
        general <- compileCallKnown walker spanValue callee arguments ((target, receiver) : zip arguments codes)
        let lent = noneLent{lentSelf = plainPlace target, lentArguments = places}
        pure $ settled general $ do
          held <- receiver
          invoke <- prepareMember id needs spanValue (locatedSpan callee) held member
          sequence codes >>= invoke lent
  NameExpression (_ :| [])
    | lendsNothing -> do
        reached <- compileExpression walker callee
        codes <- mapM (compileExpression walker) arguments
        general <- compileCallKnown walker spanValue callee arguments ((callee, reached) : zip arguments codes)
        pure $ settled general $ do
          held <- reached
          sequence codes >>= dispatchCall needs spanValue noneLent{lentArguments = places} held
  _ -> compileCallKnown walker spanValue callee arguments []
 where
  needs = walkCallNeeds walker
  lendsNothing = not (any lendsExclusively arguments)
  places = map argumentPlace arguments
  {-| What the syntax of the call settles is settled here once, for a run that
      neither drops values nor counts its work. -}
  settled (Evaluator general) (Evaluator direct) =
    Evaluator $ \env -> if entersDirectly env then direct env else general env

{-| A call whose parts are already compiled, such as the arguments a direct
    call compiled before asking for its general form, are not compiled again.
    Every part is compiled once per body; without that, a call nested in its
    own argument cost twice as much at every level. -}
compileCallKnown
  :: Walker -> Span -> Located Expression -> [Located Expression]
  -> [(Located Expression, Code)] -> Evaluator Code
compileCallKnown walker spanValue callee arguments known = do
    let reached = callParts callee arguments
        knownSpans = Map.fromList [(locatedSpan part, code) | (part, code) <- known]
        pending = filter (\part -> not (Map.member (locatedSpan part) knownSpans)) reached
    codes <- mapM (\part -> (,) part <$> compileExpression walker part) pending
    let table = IntMap.fromListWith (<>) $
          [(startOf part, [(part, code)]) | (part, code) <- known]
            <> [(startOf part, [(part, code)]) | (part, code) <- codes]
        answer part = case IntMap.lookup (startOf part) table of
          Just [(candidate, code)] | locatedSpan candidate == locatedSpan part -> code
          Just several | Just code <- lookup part several -> code
          _ -> walkExpression walker part
        needs = (walkCallNeeds walker){callEvaluate = answer}
    pure (evaluateCall needs spanValue callee arguments)
 where
  startOf part = unOffset (spanStart (locatedSpan part))

{-| A field written with its value, or written as a name standing for itself. -}
compileFieldInit :: Walker -> Span -> Located FieldInit -> Evaluator (Evaluator (Text, Value))
compileFieldInit walker recordSpan (Located _ field) = do
  let name = locatedValue (fieldInitName field)
      ownerSpan = maybe (locatedSpan (fieldInitName field)) locatedSpan (fieldInitValue field)
  case fieldInitValue field of
    Just expression -> do
      code <- compileExpression walker expression
      pure $ do
        value <- code
        registerOwnedValue ownerSpan value
        pure (name, value)
    Nothing -> pure $ do
      found <- lookupName name
      case found of
        Just existing -> registerOwnedValue ownerSpan existing >> pure (name, existing)
        Nothing -> abortAt (Just recordSpan) "E7001" ("undefined name " <> name) Nothing

{-| An arm's pattern with its guard and body compiled. -}
data Arm = Arm !(Located Pattern) !(Maybe Code) !Code

compileArm :: Walker -> Located MatchArm -> Evaluator Arm
compileArm walker (Located _ arm) = do
  guard' <- traverse (compileExpression walker) (armGuard arm)
  body <- compileExpression walker (armBody arm)
  pure (Arm (armPattern arm) guard' body)

{-| The first arm whose pattern matches and whose guard holds, run in a frame
    holding what its pattern bound. A guard answering anything but `true`
    rejects the arm. -}
chooseArm :: Span -> Maybe (Map Text Int) -> [Arm] -> Value -> Evaluator Value
chooseArm spanValue slots arms subject = case arms of
  [] ->
    abortAt (Just spanValue) "E7011" ("no match arm accepted " <> renderValue subject)
      (Just "add a case that covers this value")
  Arm pattern' guard' body : rest -> case matchPattern pattern' subject of
    Nothing -> chooseArm spanValue slots rest subject
    Just bindings -> do
      let scoped = withBindings slots bindings
      accepted <- case guard' of
        Nothing -> pure True
        Just test -> do
          value <- scoped test
          pure (value == BoolValue True)
      if accepted then scoped body else chooseArm spanValue slots rest subject

compileBinary
  :: Walker -> Located Expression -> Located Expression -> Text -> Located Expression -> Evaluator Code
compileBinary walker located@(Located spanValue _) left operator right = case operator of
  "=" -> case plainPlace left of
    _ | Located _ (NameExpression (name :| [])) <- left, Just position <- slotOf walker name -> do
        value <- compileExpression walker right
        pure (value >>= writeSlot position >> pure UnitValue)
    Just place -> do
      value <- compileExpression walker right
      pure $ do
        held <- value
        storePlace place held
        pure UnitValue
    Nothing -> pure (walkExpression walker located)
  "&&" -> do
    first <- compileExpression walker left
    second <- compileExpression walker right
    pure $ do
      truth <- first >>= expectBool spanValue
      if not truth then pure (BoolValue False) else BoolValue <$> (second >>= expectBool spanValue)
  "||" -> do
    first <- compileExpression walker left
    second <- compileExpression walker right
    pure $ do
      truth <- first >>= expectBool spanValue
      if truth then pure (BoolValue True) else BoolValue <$> (second >>= expectBool spanValue)
  "in" -> pure (walkExpression walker located)
  _ -> do
    first <- compileExpression walker left
    second <- compileExpression walker right
    let operation = operationFor spanValue operator
    pure $ do
      leftValue <- first
      rightValue <- second
      operation leftValue rightValue

{-| A block's statements in order, then its result, in a frame of its own when
    one of its statements binds a name. -}
compileBlock :: Walker -> Located Block -> Evaluator Code
compileBlock walker (Located _ block) = do
  steps <- mapM (compileStatement walker) (blockStatements block)
  result <- maybe (pure (pure UnitValue)) (compileExpression walker) (blockResult block)
  let run = sequence_ steps >> result
  -- A body on slots keeps every local in its slot frame, so its blocks open none.
  let scoped = blockIntroducesBindings block && walkSlots walker == Nothing
  pure (if scoped then withNewFrame run else run)

compileStatement :: Walker -> Located Statement -> Evaluator (Evaluator ())
compileStatement walker located@(Located _ statement) = case statement of
  DeclarationStatement (Located _ (BindingDeclaration _ _ name _ value _)) -> do
    code <- compileExpression walker value
    pure $ case slotOf walker (locatedValue name) of
      Just position -> code >>= writeSlot position
      Nothing -> code >>= bind (locatedValue name)
  ExpressionStatement expression -> do
    code <- compileExpression walker expression
    pure (code >> pure ())
  ReturnStatement (Just expression) -> do
    code <- compileExpression walker expression
    pure (code >>= unwind . ReturnUnwind)
  LetElseStatement pattern' subject fallback -> do
    code <- compileExpression walker subject
    otherwise' <- compileBlock walker fallback
    pure $ code >>= \value -> case matchPattern pattern' value of
      Just bindings -> keepBindings walker bindings >> adoptNames (patternBindings pattern')
      Nothing -> releaseTemporary (locatedSpan subject) value >> otherwise' >> pure ()
  LetPatternStatement _ (Located _ WildcardPattern) _ subject -> do
    code <- compileExpression walker subject
    pure (code >>= releaseTemporary (locatedSpan subject))
  LetPatternStatement _ pattern' _ subject -> do
    code <- compileExpression walker subject
    pure $ code >>= \value -> case matchPattern pattern' value of
      Just bindings -> keepBindings walker bindings >> adoptNames (patternBindings pattern')
      Nothing -> unmatchedBinding pattern' value
  _ -> pure (walkStatement walker located)

{-| Whether a block binds a name, and so needs a frame of its own. -}
blockIntroducesBindings :: Block -> Bool
blockIntroducesBindings block = any statementIntroduces (blockStatements block)
 where
  statementIntroduces (Located _ statement) = case statement of
    DeclarationStatement (Located _ BindingDeclaration{}) -> True
    LetElseStatement{} -> True
    LetPatternStatement{} -> True
    _ -> False
