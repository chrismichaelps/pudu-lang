{-| @Type.Check.Expression — what an expression's type is.

    An expression contains blocks and blocks contain expressions, so one of the
    two directions has to be an argument rather than an import. This is that
    direction, the shape the parser, the call checker, and record construction
    already use for their own recursion. -}
module Pudu.Type.Check.Expression
  ( CheckSurroundings (..)
  , checkExpression
  ) where

import Control.Monad (foldM, unless, when)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Foreign.Crossing (isAbsentLoanArgument)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , ComptimeFor (..)
  , Constraint (..)
  , Expression (..), Function
  , Parameter
  )
import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Source (Span, spanOrigin, typeArgumentsKey)
import Pudu.Type.Env
  ( Checker
  , DeclaredTypes (..)
  , bindName
  , finalizeIntegerLiteralsBetween
  , finalizeIntegerLiteralsSince
  , freshVariable
  , inDeriveChecking
  , inTypeScope
  , inTypeScopeWith
  , integerLiteralCheckpoint
  , enterUnsafe
  , lookupName
  , lookupField
  , lookupTypeParams
  , recordExpression
  , report
  , validateIntegerLiteralsSince
  , withAdditionalRigidBounds
  , withLocalObligations
  )
import Pudu.Type.Check.Pattern (bindPattern, canonicalVariant, qualifiedVariantType, substituteRigid)
import Pudu.Type.Check.Reflection
  ( checkBuildCall, checkSequenceElement, fieldCallee, reflectedParameters )
import Pudu.Type.Check.Bound (checkBounds)
import Pudu.Type.Check.Iteration (iterationElement)
import Pudu.Type.Check.Subscript (builtinMultiIndex, indexedByMember, subscriptType)
import Pudu.Type.Check.Safety
  ( checkComptimeCall
  , dottedName
  , reportUnusedCapabilities
  )
import Pudu.Type.Check.Call
  ( CheckExpression (..)
  , selectedStaticCallee
  , parameterStaticCallee
  , checkCalleeLending
  , throughBorrow
  , traitQualifiedCall
  )
import Pudu.Type.Check.Record
  ( CheckValue (..)
  , recordType
  , recordUpdateType
  )
import Pudu.Type.Check.Rule
  ( awaitType
  , binaryType
  , enclosingFunctionType
  , enclosingReturnType
  , instantiateWith
  , callType
  , elementType
  , rangeType
  , sliceType
  , literalType
  , memberType
  , nameType
  , selfName
  , qualifiedTraitValueType
  , qualifiedMemberType
  , localValueHead
  , tryType
  , unaryType
  )
import Pudu.Type.Check.Propagation (reportRedundantPropagation)
import Pudu.Type.Check.Argument (checkArguments)
import Pudu.Type.Check.Attribute (checkAttributeRead)
import Pudu.Type.Check.Deferred (settleMembers)
import Pudu.Type.Check.Static (checkStaticArguments)
import Pudu.Type.Check.Place
  ( admitLending
  , checkAssignment
  , checkExclusiveCapture
  , checkLending
  , checkLent
  , checkTypeArguments
  )
import Pudu.Type.Check.Expression.Control
  ( aroundLoop
  , checkArms
  , lambdaType
  , literalIndex
  )
import Pudu.Type.Exhaust (checkExhaustive)
import Pudu.Type.Formation (formBoundFor, formOptionalType, formType)
import Pudu.Type.Check.Method (dischargeObligations)
import Pudu.Type.Unify (unify, zonk)
import Pudu.Type.Value
  ( Type (..)
  , boolType
  , callbackRecordMembers
  , integerType
  , monotype
  , nullableLoanInputs
  )

{-| @Check.Expression.CheckSurroundings — what an expression needs of the
    constructs around it.

    A block's type is the statements in it, a value checked against an expected
    type may push that type inward, and a function literal binds parameters —
    all three are decided where declarations and statements are, and all three
    are reached from inside an expression. -}
data CheckSurroundings = CheckSurroundings
  { aroundBlock :: DeclaredTypes -> [(Text, Int)] -> Located Block -> Checker Type
  , aroundDiscardedBlock :: DeclaredTypes -> [(Text, Int)] -> Located Block -> Checker Type
  , aroundAgainst :: DeclaredTypes -> [(Text, Int)] -> Type -> Located Expression -> Checker Type
  , aroundParameter :: DeclaredTypes -> [(Text, Int)] -> Located Parameter -> Checker Type
  }

{-| The block an `if` runs: without an `else`, nothing reads its value. -}
branchBlock
  :: CheckSurroundings -> Maybe elseBranch -> DeclaredTypes -> [(Text, Int)] -> Located Block -> Checker Type
branchBlock around elseBranch = case elseBranch of
  Nothing -> aroundDiscardedBlock around
  Just _ -> aroundBlock around

expressionChecker :: CheckSurroundings -> CheckExpression
expressionChecker around = CheckExpression (checkExpression around)

checkExpression
  :: CheckSurroundings -> DeclaredTypes -> [(Text, Int)] -> Located Expression -> Checker Type
checkExpression = checkExpressionUse False

checkExpressionUse
  :: Bool -> CheckSurroundings -> DeclaredTypes -> [(Text, Int)] -> Located Expression -> Checker Type
checkExpressionUse direct around declared rigid (Located spanValue expression) = do
  typeValue <- inferExpression around declared rigid spanValue expression
  resolved <- zonk typeValue
  recordExpression spanValue resolved
  case () of
    _ | direct -> pure typeValue
      | Just _ <- callbackRecordMembers resolved -> do
          report "E3063" spanValue "a callback group constructor must be called directly"
            (Just "call the group by name with a record of handlers")
          pure ErrorType
      | null (nullableLoanInputs resolved) -> pure typeValue
      | otherwise -> do
          report "E3102" spanValue "a foreign function with a nullable loan must be called directly"
            (Just "call the declared foreign function by name")
          pure ErrorType

directName :: Located Expression -> Bool
directName (Located _ expression) = case expression of
  NameExpression _ -> True
  MemberExpression receiver _ -> directName receiver
  _ -> False

checkNullableArgument
  :: CheckSurroundings -> DeclaredTypes -> [(Text, Int)] -> [(Int, Type)]
  -> (Int, Located Expression) -> Checker Type
checkNullableArgument around declared rigid nullable (index, argument) = do
  actual <- checkExpression around declared rigid argument
  case lookup index nullable of
    Just expected | isAbsentLoanArgument argument -> do
      resolved <- zonk actual
      case resolved of
        NominalType "Option" [_] -> do
          recordExpression (locatedSpan argument) expected
          pure expected
        _ -> pure actual
    _ -> pure actual

callbackGroupInput :: [Text] -> Span -> Type -> Checker Type
callbackGroupInput names at actual = do
  formed <- zonk actual
  case formed of
    NominalType owner arguments -> do
      fields <- lookupField owner
      parameters <- maybe [] id <$> lookupTypeParams owner
      case fields of
        Just members -> case traverse (\name -> lookup name members) names of
          Just handlers ->
            pure (TupleTypeValue (map (substituteRigid (zip parameters arguments)) handlers))
          Nothing -> refuseGroup
        Nothing -> refuseGroup
    ErrorType -> pure ErrorType
    _ -> refuseGroup
 where
  refuseGroup = do
    report "E3063" at "a callback group needs a record with all its named handlers"
      (Just ("supply " <> Text.intercalate ", " names))
    pure ErrorType

functionLiteral
  :: CheckSurroundings -> DeclaredTypes -> [(Text, Int)] -> [Type] -> Function -> Checker Type
functionLiteral around declared rigid =
  lambdaType
    (aroundParameter around declared rigid)
    (aroundBlock around declared rigid)
    (checkExpression around declared rigid)
    declared
    rigid

{-| A function literal checked with the input types its context gives. -}
literalAgainst
  :: CheckSurroundings -> DeclaredTypes -> [(Text, Int)] -> [Type] -> Span -> Function -> Checker Type
literalAgainst around declared rigid given at value = do
  typeValue <- functionLiteral around declared rigid given value
  recordExpression at =<< zonk typeValue
  pure typeValue

inferExpression
  :: CheckSurroundings -> DeclaredTypes -> [(Text, Int)] -> Span -> Expression -> Checker Type
inferExpression around declared rigid spanValue expression = case expression of
  LiteralExpression literal -> literalType spanValue literal
  NameExpression names@(_ :| (_ : _))
    | Just _ <- spanOrigin spanValue -> do
        generated <- canonicalVariant declared spanValue (ModuleName names)
        maybe (nameType spanValue names) pure generated
  NameExpression names@(_ :| (_ : _)) -> do
    variant <- qualifiedVariantType declared spanValue expression
    found <- case variant of
      Nothing -> do
        method <- case NonEmpty.nonEmpty (NonEmpty.init names) of
          Just owner -> qualifiedTraitValueType declared spanValue (NameExpression owner) (NonEmpty.last names)
          Nothing -> pure Nothing
        maybe (nameType spanValue names) pure method
      Just value -> pure value
    checkExclusiveCapture spanValue names found
    pure found
  NameExpression names -> do
    found <- nameType spanValue names
    checkExclusiveCapture spanValue names found
    pure found
  UnaryExpression operator operand -> do
    actual <- checkExpression around declared rigid operand
    when (operator == "&mut") (checkLent spanValue operand)
    unaryType spanValue operator actual
  BinaryExpression left operator right -> do
    leftType <- checkExpression around declared rigid left
    rightType <- checkExpression around declared rigid right
    checkAssignment operator left
    binaryType spanValue operator leftType rightType
  CallExpression callee arguments -> do
    admitLending arguments
    checkComptimeCall spanValue callee
    dispatched <- traitQualifiedCall (expressionChecker around) declared rigid callee arguments
    case dispatched of
      Just (calleeType, argumentTypes) -> do
        checkLending calleeType Nothing arguments argumentTypes
        callType spanValue calleeType argumentTypes
      Nothing -> do
        let direct = CheckExpression $ \scope parameters operand ->
              checkExpressionUse (locatedSpan operand == locatedSpan callee && directName callee)
                around scope parameters operand
        (calleeType, receiver) <- checkCalleeLending direct declared rigid callee
        checking <- inDeriveChecking
        building <- if checking then fieldCallee <$> zonk calleeType else pure Nothing
        case (building, arguments) of
          (Just shape, [callback]) ->
            checkBuildCall (checkExpression around) declared rigid spanValue shape callback
          _ -> do
            let nullable = nullableLoanInputs calleeType
            argumentTypes <- checkArguments
              (checkNullableArgument around declared rigid nullable)
              (literalAgainst around declared rigid)
              calleeType arguments
            case (callbackRecordMembers calleeType, arguments, argumentTypes) of
              (Just members, [argument], [actual]) -> do
                handlers <- callbackGroupInput members (locatedSpan argument) actual
                callType spanValue calleeType [handlers]
              _ -> do
                checkLending calleeType receiver arguments argumentTypes
                checkAttributeRead declared callee arguments
                result <- callType spanValue calleeType argumentTypes
                checkStaticArguments declared callee result arguments
                pure result
  MemberExpression target member -> do
    parameter <- parameterStaticCallee rigid spanValue (Located spanValue expression) []
    variant <- maybe (qualifiedVariantType declared spanValue expression) (pure . Just) parameter
    qualified <- case variant of
      Just value -> pure (Just value)
      Nothing -> do
        let receiver = locatedValue target
            label = locatedValue member
        trait <- qualifiedTraitValueType declared spanValue receiver label
        maybe (qualifiedMemberType declared spanValue receiver label) (pure . Just) trait
    case qualified of
      Just value -> pure value
      Nothing -> do
        targetType <- checkExpression around declared rigid target
        memberType spanValue targetType (locatedValue member)
  {-| A range is a value like any other, so it is typed where it is written
      rather than only where it is used. -}
  RangeExpression lower _ upper -> do
    lowerType <- mapM (checkExpression around declared rigid) lower
    upperType <- mapM (checkExpression around declared rigid) upper
    rangeType spanValue lowerType upperType
  {-| Indexing by a number reads one element; indexing by a range reads the
      stretch it names. One expression, because it is one question asked of one
      value, and the index decides which answer it wants. -}
  IndexExpression target index -> do
    targetType <- checkExpression around declared rigid target
    indexType <- checkExpression around declared rigid index
    resolvedTarget <- zonk targetType
    resolvedIndex <- zonk indexType
    if indexedByMember resolvedTarget
      then subscriptType spanValue resolvedTarget [(locatedSpan index, indexType)]
      else case resolvedIndex of
        NominalType "Range" _ -> sliceType spanValue targetType
        _ -> do
          _ <- unify (locatedSpan index) integerType indexType
          elementType spanValue (literalIndex index) targetType
  MultiIndexExpression target indices -> do
    targetType <- checkExpression around declared rigid target
    indexTypes <- mapM (checkExpression around declared rigid) indices
    resolvedTarget <- zonk targetType
    if indexedByMember resolvedTarget
      then subscriptType spanValue resolvedTarget (zip (map locatedSpan indices) indexTypes)
      else builtinMultiIndex spanValue resolvedTarget (length indices)
  TryExpression target -> do
    checkpoint <- integerLiteralCheckpoint
    targetType <- checkExpression around declared rigid target
    finalizeIntegerLiteralsSince checkpoint
    resolvedTarget <- zonk targetType
    declaredResult <- enclosingReturnType selfName
    tryType spanValue resolvedTarget declaredResult
  AwaitExpression target -> do
    checkpoint <- integerLiteralCheckpoint
    targetType <- checkExpression around declared rigid target
    finalizeIntegerLiteralsSince checkpoint
    resolvedTarget <- zonk targetType
    (asynchronous, declaredResult) <- enclosingFunctionType selfName
    awaitType spanValue asynchronous resolvedTarget declaredResult
  {-| An empty tuple is the unit *value*, not a tuple of nothing. The evaluator
      already produces `UnitValue` for it, and typing it as an empty tuple made
      `()` fail against the `()` type it was annotated with. -}
  TupleExpression [] -> pure UnitTypeValue
  TupleExpression members -> TupleTypeValue <$> mapM (checkExpression around declared rigid) members
  ArrayExpression members -> do
    elementTypes <- mapM (checkExpression around declared rigid) members
    inferredElementType <- case elementTypes of
      [] -> freshVariable
      first : rest -> foldM (unify spanValue) first rest
    pure (NominalType "Array" [inferredElementType])
  SetExpression members -> do
    elementTypes <- mapM (checkExpression around declared rigid) members
    inferredElementType <- case elementTypes of
      [] -> freshVariable
      first : rest -> foldM (unify spanValue) first rest
    pure (NominalType "Set" [inferredElementType])
  MacroCall _ _ -> pure ErrorType
  ComptimeForExpression loop -> do
    checking <- inDeriveChecking
    if checking
      then checkComptimeLoop around declared rigid (Located spanValue loop)
      else do
        report "E3090" spanValue "a compile-time loop outside a derive needs derive instantiation"
          (Just "move the loop into a derive definition")
        pure ErrorType
  LambdaExpression value -> functionLiteral around declared rigid [] value
  ScopeExpression body -> do
    (asynchronous, _) <- enclosingFunctionType selfName
    unless asynchronous $
      report "E3026" spanValue "a structured scope needs an async function"
        (Just "declare the enclosing function async; a scope joins the tasks it starts")
    aroundBlock around declared rigid body
  UnsafeExpression capabilities body -> do
    enterUnsafe (map locatedValue capabilities)
    bodyType <- aroundBlock around declared rigid body
    reportUnusedCapabilities spanValue
    pure bodyType
  RecordExpression path fields -> recordType (checkValue around) declared rigid spanValue path fields
  RecordUpdateExpression path source fields ->
    recordUpdateType (checkValue around) declared rigid spanValue path source fields
  BlockExpression block -> aroundBlock around declared rigid block
  IfExpression condition thenBlock elseBranch -> do
    conditionCheckpoint <- integerLiteralCheckpoint
    conditionType <- checkExpression around declared rigid condition
    _ <- unify (locatedSpan condition) boolType conditionType
    validateIntegerLiteralsSince conditionCheckpoint
    branchCheckpoint <- integerLiteralCheckpoint
    thenType <- branchBlock around elseBranch declared rigid thenBlock
    case elseBranch of
      Nothing -> do
        finalizeIntegerLiteralsSince branchCheckpoint
        pure UnitTypeValue
      Just branch -> do
        elseType <- checkExpression around declared rigid branch
        unified <- unify spanValue thenType elseType
        validateIntegerLiteralsSince branchCheckpoint
        resolvedThen <- zonk thenType
        resolvedElse <- zonk elseType
        case (resolvedThen, resolvedElse) of
          (ErrorType, _) -> pure ErrorType
          (_, ErrorType) -> pure ErrorType
          _ -> zonk unified
  IfLetExpression pattern' subject thenBlock elseBranch -> do
    subjectCheckpoint <- integerLiteralCheckpoint
    borrowed <- checkExpression around declared rigid subject
    subjectType <- throughBorrow borrowed
    subjectEnd <- integerLiteralCheckpoint
    branchCheckpoint <- integerLiteralCheckpoint
    thenType <- inTypeScopeWith $ do
      bindPattern declared rigid pattern' subjectType
      branchBlock around elseBranch declared rigid thenBlock
    result <- case elseBranch of
      Nothing -> pure UnitTypeValue
      Just branch -> do
        elseType <- checkExpression around declared rigid branch
        unified <- unify spanValue thenType elseType
        resolvedThen <- zonk thenType
        resolvedElse <- zonk elseType
        case (resolvedThen, resolvedElse) of
          (ErrorType, _) -> pure ErrorType
          (_, ErrorType) -> pure ErrorType
          _ -> zonk unified
    finalizeIntegerLiteralsBetween subjectCheckpoint subjectEnd
    validateIntegerLiteralsSince branchCheckpoint
    pure result
  MatchExpression scrutinee arms -> do
    subjectCheckpoint <- integerLiteralCheckpoint
    borrowed <- checkExpression around declared rigid scrutinee
    {-| A match reads its subject; it does not consume it. Looking through a
        borrow is what lets a function take `&Option[T]` and still match on it,
        and every language with both references and patterns does the same. A
        pattern that binds by value from a borrowed subject is an ownership
        question, and ownership checking is where it belongs — not here, where
        the only available answer would be to refuse the match entirely. -}
    subjectType <- throughBorrow borrowed
    subjectEnd <- integerLiteralCheckpoint
    result <- checkArms (checkExpression around declared rigid) declared rigid spanValue subjectType arms
    finalizeIntegerLiteralsBetween subjectCheckpoint subjectEnd
    resolvedSubject <- zonk subjectType
    checkExhaustive declared spanValue resolvedSubject arms
    declaredResult <- enclosingReturnType selfName >>= zonk
    reportRedundantPropagation spanValue arms declaredResult
    zonk result
  {-| A `while let` is `()` for the same reason every `while` is: it finishes
      when its pattern stops matching, so a value carried out would exist on
      some runs and not others. Bindings live in the body alone. -}
  WhileLetExpression label pattern' subject body -> do
    subjectCheckpoint <- integerLiteralCheckpoint
    borrowed <- checkExpression around declared rigid subject
    subjectType <- throughBorrow borrowed
    subjectEnd <- integerLiteralCheckpoint
    _ <- inTypeScopeWith $ do
      bindPattern declared rigid pattern' subjectType
      aroundLoop label UnitTypeValue False (aroundDiscardedBlock around declared rigid body)
    finalizeIntegerLiteralsBetween subjectCheckpoint subjectEnd
    pure UnitTypeValue
  WhileExpression label condition body -> do
    conditionCheckpoint <- integerLiteralCheckpoint
    conditionType <- checkExpression around declared rigid condition
    _ <- unify (locatedSpan condition) boolType conditionType
    validateIntegerLiteralsSince conditionCheckpoint
    _ <- aroundLoop label UnitTypeValue False (aroundDiscardedBlock around declared rigid body)
    pure UnitTypeValue
  {-| A `loop` has the type its `break` statements carry.

      One that never breaks does not finish, so its type is `Never` and it may
      stand where any type is wanted. That is not a special case bolted on: a
      loop with no exit genuinely produces no value, and `Never` is the type of
      an expression that produces none. -}
  LoopExpression label body -> do
    result <- freshVariable
    broken <- aroundLoop label result True (aroundDiscardedBlock around declared rigid body)
    if broken then zonk result else pure NeverType
  ForExpression label binder iterated body -> do
    {-| The iterated expression's integer literals are settled before its
        element type is read.

        A literal defers its type until inference has seen enough to choose
        one, which is right nearly everywhere and wrong here: the binder's type
        comes from this expression and nothing else, so leaving it a variable
        meant the loop body could ask it for any method at all. `for x in
        [1, 2, 3] { x.length() }` passed because `x` had no type yet, not
        because whole numbers have a length. -}
    iteratedCheckpoint <- integerLiteralCheckpoint
    iteratedType <- checkExpression around declared rigid iterated
    finalizeIntegerLiteralsSince iteratedCheckpoint
    resolved <- zonk iteratedType
    element <- iterationElement spanValue resolved
    _ <- inTypeScope $ do
      bindPattern declared rigid binder element
      aroundLoop label UnitTypeValue False (aroundDiscardedBlock around declared rigid body)
    pure UnitTypeValue
  {-| A type application pins what inference could not settle.

      Only a name can carry one: a scheme belongs to a declaration, and an
      arbitrary expression has already been instantiated by the time it is an
      expression. That is a real restriction and it is reported rather than
      worked around. -}
  TypeApplication target arguments -> do
    checkTypeArguments arguments
    formed <- mapM (formType declared rigid) arguments
    -- The written arguments are a fact of their own, so a copy of the callee
    -- can bind a parameter its signature never mentions.
    recordExpression (typeArgumentsKey spanValue) (TupleTypeValue formed)
    {-| A qualified name carries type arguments as readily as a bare one:
        `Num.small[UInt16](...)` is the same call as `small[UInt16](...)` from
        inside the module, and a caller should not have to import a name
        unqualified to pin its type. A qualifier is written as a member access,
        so the chain is flattened back into the dotted name it stands for. -}
    parameter <- parameterStaticCallee rigid spanValue target formed
    selected <- maybe (selectedStaticCallee declared rigid spanValue (locatedValue target) formed) (pure . Just) parameter
    local <- localValueHead (locatedValue target)
    let written = case dottedName (locatedValue target) of
          Just name | not local || not (Text.isInfixOf "." name) -> Just name
          _ -> Nothing
    case (selected, written) of
      (Just applied, _) -> do
        recordExpression (locatedSpan target) applied
        pure applied
      (Nothing, Just name) -> do
        found <- lookupName name
        case found of
          Just scheme -> do
            applied <- instantiateWith spanValue scheme formed
            recordExpression (locatedSpan target) applied
            pure applied
          Nothing -> do
            report "E2010" spanValue ("unresolved value name " <> name)
              (Just "declare the name, import it, or check the spelling")
            pure ErrorType
      (Nothing, Nothing) -> do
        report "E3028" spanValue "only a name may carry type arguments"
          ( Just
              ( "write the type arguments on the function's own name; an "
                  <> "expression has already been given its types"
              )
          )
        _ <- checkExpression around declared rigid target
        pure ErrorType
  InvalidExpression -> pure ErrorType

{-| Check one compile-time loop generically: the `where` subjects bind as
    rigid loop-local variables, the element binds at its ascribed type, the
    bounds install, and the body checks under both through the surrounding
    chain, so a nested loop checks the same way. Its source is checked before
    the element is bound, and local obligations discharge before the bounds
    disappear without touching the enclosing queue. The loop answers the
    unit type like every other loop, because unrolling repeats the body
    rather than producing one value. -}
checkComptimeLoop
  :: CheckSurroundings
  -> DeclaredTypes
  -> [(Text, Int)]
  -> Located ComptimeFor
  -> Checker Type
checkComptimeLoop around declared rigid (Located _ loop) = do
  let variables = Map.toList (Map.fromList
        (reflectedParameters declared rigid (comptimeForType loop) <>
        [(name, 0) | Located _ constraint <- comptimeForConstraints loop
        , let name = locatedValue (constraintSubject constraint), name `notElem` map fst rigid]))
      rigidHere = rigid <> variables
      bounds =
        [ (locatedValue (constraintSubject constraint), map (formBoundFor declared rigidHere (locatedValue (constraintSubject constraint))) (constraintBounds constraint))
        | Located _ constraint <- comptimeForConstraints loop
        ]
  loopElementType <- formOptionalType declared rigidHere (Just (comptimeForType loop))
  sourceType <- checkExpression around declared rigid (comptimeForSource loop)
  element <- checkSequenceElement (locatedSpan (comptimeForSource loop)) declared rigid loopElementType sourceType
  admitted <- checkBounds declared rigidHere
    [(locatedValue (constraintSubject constraint), constraintBounds constraint)
    | Located _ constraint <- comptimeForConstraints loop]
  when admitted $ withAdditionalRigidBounds bounds $ withLocalObligations $ inTypeScope $ do
    recordExpression (locatedSpan (comptimeForElement loop)) element
    bindName (locatedValue (comptimeForElement loop)) (monotype element)
    _ <- aroundBlock around declared rigidHere (comptimeForBody loop)
    settleMembers
    dischargeObligations
    pure ()
  pure UnitTypeValue

{-| The two directions a field's value may be checked in, handed to record
    construction so it can reach back into checking without importing it. -}
checkValue :: CheckSurroundings -> CheckValue
checkValue around =
  CheckValue{valueOf = checkExpression around, valueAgainst = aroundAgainst around}
