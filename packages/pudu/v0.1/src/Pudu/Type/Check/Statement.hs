{-| @Type.Check.Statement — what a block and the statements in it mean.

    A statement contains expressions and declarations, and both reach statements
    again, so what this module needs of them arrives as a record rather than an
    import. -}
module Pudu.Type.Check.Statement
  ( FunctionRole (..)
  , StatementNeeds (..)
  , checkAgainst
  , checkBlock
  , checkBlockAgainst
  , checkDiscardedBlock
  , checkMember
  ) where

import Control.Monad (when, zipWithM_)
import Data.Text (Text)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , Declaration (..)
  , Expression (..)
  , Function (..)
  , MatchArm (..)
  , Statement (..)
  )
import Pudu.Source (Span)
import Pudu.Type.Env
  ( Checker
  , DeclaredTypes (..)
  , bindName
  , inTypeScope
  , inTypeScopeWith
  , LoopFrame (..)
  , loopTarget
  , markLoopBroken
  , warn
  , recordExpression
  , report
  )
import Pudu.Type.Check.Pattern (bindPattern)
import Pudu.Type.Check.Place (checkBindingType)
import Pudu.Type.Check.Collection (requireConcreteSetLiteral)
import Pudu.Type.Check.Call (throughBorrow)
import Pudu.Type.Check.Propagation (markResultSpine)
import Pudu.Type.Check.Signature
  ( nonMutatingMethods
  )
import Pudu.Type.Check.Rule
  ( enclosingReturnType
  , selfName
  )
import Pudu.Type.Exhaust (checkExhaustive)
import Pudu.Type.Formation
  ( formOptionalType
  )
import Pudu.Type.Unify (expect, unify, zonk)
import Pudu.Type.Value
  ( NominalId (..)
  , monotype
  , Type (..)
  , boolType
  )

{-| @Check.Statement.Needs — what a statement needs of what it contains.

    A statement holds expressions, may declare something, and a function
    declared inside one is checked as a function. All three reach statements
    again, which is why they arrive rather than being imported. -}
data StatementNeeds = StatementNeeds
  { statementExpression :: DeclaredTypes -> [(Text, Int)] -> Located Expression -> Checker Type
  , statementDeclaration :: DeclaredTypes -> Located Declaration -> Checker ()
  , statementFunction ::
      FunctionRole
      -> DeclaredTypes
      -> [(Text, Int)]
      -> [(Text, [Type])]
      -> Maybe NominalId
      -> Function
      -> Checker ()
  }

{-| A block is a scope: what its statements declare is gone once it ends, so
    an outer binding of the same name is the one a later use reads. -}
checkBlock :: StatementNeeds -> DeclaredTypes -> [(Text, Int)] -> Located Block -> Checker Type
checkBlock needs declared rigid (Located _ block) = inTypeScopeWith $ do
  checkStatements needs declared rigid block
  case blockResult block of
    Nothing -> pure (resultlessBlockType block)
    Just expression -> statementExpression needs declared rigid expression

{-| A block whose value nothing reads: a loop body, or the only branch of an
    `if` without `else`. Its result expression is dropped exactly as a
    statement standing alone is, so it is warned about a discarded result the
    same way, inside the block's scope where its names still resolve. -}
checkDiscardedBlock :: StatementNeeds -> DeclaredTypes -> [(Text, Int)] -> Located Block -> Checker Type
checkDiscardedBlock needs declared rigid (Located _ block) = inTypeScopeWith $ do
  checkStatements needs declared rigid block
  case blockResult block of
    Nothing -> pure (resultlessBlockType block)
    Just expression -> do
      inferred <- statementExpression needs declared rigid expression
      reportDiscardedResult needs declared rigid expression
      pure inferred

{-| The type of a block that has no result expression.

    A direct control transfer cannot produce unit at the block boundary, so it
    preserves the transfer's `Never` type. Every other resultless ending can
    reach that boundary and therefore produces unit. This deliberately looks
    only at the final statement: a nested control form may still fall through. -}
resultlessBlockType :: Block -> Type
resultlessBlockType block = case reverse (blockStatements block) of
  Located _ (ReturnStatement _) : _ -> NeverType
  Located _ (BreakStatement _ _) : _ -> NeverType
  Located _ (ContinueStatement _) : _ -> NeverType
  _ -> UnitTypeValue

{-| Check a block's statements in order, telling each whether the entry after
    it begins with a unary minus, which is where a line break has split one
    expression into two statements. -}
checkStatements :: StatementNeeds -> DeclaredTypes -> [(Text, Int)] -> Block -> Checker ()
checkStatements needs declared rigid block =
  zipWithM_ (checkStatement needs declared rigid) followers statements
 where
  statements = blockStatements block
  followers = map (negated . leading) (drop 1 statements) <> [negated (blockResult block)]
  leading (Located _ statement) = case statement of
    ExpressionStatement expression -> Just expression
    _ -> Nothing
  negated = maybe False (startsNegated . locatedValue)
  startsNegated = \case
    UnaryExpression "-" _ -> True
    BinaryExpression left _ _ -> startsNegated (locatedValue left)
    _ -> False

checkStatement :: StatementNeeds -> DeclaredTypes -> [(Text, Int)] -> Bool -> Located Statement -> Checker ()
checkStatement needs declared rigid beforeNegation (Located spanValue statement) = case statement of
  DeclarationStatement (Located _ (BindingDeclaration _ _ name annotation value _)) -> do
    expected <- formOptionalType declared rigid annotation
    actual <- case annotation of
      Just _ -> checkAgainst needs declared rigid expected value
      Nothing -> statementExpression needs declared rigid value
    unified <- expect (locatedSpan value) expected actual
    {-| The name a binding introduces carries the type it was given, so an
        editor asked about `text` in `let text = "hello"` can answer about
        `text`. Only uses were recorded before, and a reader points at the
        place a name is introduced at least as often as at a use of it. -}
    resolved <- zonk unified
    requireConcreteSetLiteral (locatedSpan value) (locatedValue value) resolved
    checkBindingType annotation name resolved
    recordExpression (locatedSpan name) resolved
    bindName (locatedValue name) (monotype unified)
  DeclarationStatement other -> statementDeclaration needs declared other
  ExpressionStatement expression -> do
    inferred <- statementExpression needs declared rigid expression
    requireConcreteSetLiteral (locatedSpan expression) (locatedValue expression) inferred
    reportDiscardedResult needs declared rigid expression
    reportDiscardedValue inferred beforeNegation expression
  ReturnStatement value -> do
    mapM_ markResultSpine value
    actual <- case value of
      Nothing -> pure UnitTypeValue
      Just expression -> statementExpression needs declared rigid expression
    expected <- enclosingReturnType selfName
    case value of
      Nothing -> do
        _ <- expect spanValue expected UnitTypeValue
        pure ()
      Just expression -> do
        unified <- expect (locatedSpan expression) expected actual
        requireConcreteSetLiteral (locatedSpan expression) (locatedValue expression) unified
        pure ()
  BreakStatement label value -> checkBreak needs declared rigid spanValue label value
  ContinueStatement _ -> pure ()
  {-| The subject is checked, the fallback is required not to fall through, and
      only then does the pattern bind — outside any scope of its own, so the
      names it introduces belong to the block this statement stands in. That is
      the whole difference between this form and `if let`, and the fallback's
      divergence is what pays for it. -}
  LetElseStatement pattern' subject fallback -> do
    borrowed <- statementExpression needs declared rigid subject
    subjectType <- throughBorrow (locatedSpan subject) borrowed
    fallbackType <-
      statementExpression needs declared rigid
        (Located (locatedSpan fallback) (BlockExpression fallback))
    resolvedFallback <- zonk fallbackType
    case resolvedFallback of
      NeverType -> pure ()
      ErrorType -> pure ()
      _ ->
        report "E3036" (locatedSpan fallback)
          "this fallback can carry on past the binding it stands in for"
          ( Just
              ( "end it with return, break, or continue; the binding exists "
                  <> "after this statement only because the fallback cannot reach it"
              )
          )
    bindPattern declared rigid pattern' subjectType
  {-| A destructuring binding checks like an ordinary one and binds like a
      pattern: the annotation, when written, describes the subject as a whole,
      and the pattern's names take the types their positions in it imply. -}
  LetPatternStatement _ pattern' annotation subject -> do
    expected <- formOptionalType declared rigid annotation
    borrowed <- case annotation of
      Just _ -> checkAgainst needs declared rigid expected subject
      Nothing -> statementExpression needs declared rigid subject
    unified <- expect (locatedSpan subject) expected borrowed
    resolved <- zonk unified
    requireConcreteSetLiteral (locatedSpan subject) (locatedValue subject) resolved
    subjectType <- throughBorrow (locatedSpan subject) resolved
    bindPattern declared rigid pattern' subjectType
  InvalidStatement -> pure ()

{-| Check a `break`, against the loop it leaves.

    A `break` carrying a value must leave a `loop`: `while` and `for` finish on
    their own condition, so a value carried out of one would be produced on
    some runs and not others, and there is no type for that. Reported here
    rather than made to work, because the honest fix is a `loop` and saying so
    is more use than inventing a default.

    Every `break` leaving the same loop must carry the same type, which is what
    unifying against the loop's result variable enforces. -}
checkBreak
  :: StatementNeeds
  -> DeclaredTypes
  -> [(Text, Int)]
  -> Span
  -> Maybe (Located Text)
  -> Maybe (Located Expression)
  -> Checker ()
checkBreak needs declared rigid spanValue label value = do
  target <- loopTarget (fmap locatedValue label)
  markLoopBroken (fmap locatedValue label)
  case (target, value) of
    (_, Nothing) -> pure ()
    (Nothing, Just expression) -> do
      _ <- statementExpression needs declared rigid expression
      pure ()
    (Just frame, Just expression) -> do
      carried <- statementExpression needs declared rigid expression
      if frameCarries frame
        then do
          _ <- unify (locatedSpan expression) (frameResult frame) carried
          pure ()
        else
          report "E3029" spanValue "this loop cannot carry a value out of a break"
            ( Just
                ( "while and for finish when their own condition does, so a value "
                    <> "carried out would exist on some runs and not others; use loop"
                )
            )

checkGuard :: StatementNeeds -> DeclaredTypes -> [(Text, Int)] -> Located Expression -> Checker ()
checkGuard needs declared rigid guard = do
  guardType <- statementExpression needs declared rigid guard
  _ <- unify (locatedSpan guard) boolType guardType
  pure ()

{-| Check one expression and record the type it was given, so tooling can
    report it later. -}
{-| The way [[Type Check Call]] checks an expression.

    A call's arguments are expressions and an expression may be a call, so one
    direction has to be a capability rather than an import. This is that
    direction. -}

checkAgainst :: StatementNeeds -> DeclaredTypes -> [(Text, Int)] -> Type -> Located Expression -> Checker Type
checkAgainst needs declared rigid expected located@(Located spanValue expression) = do
  resolved <- zonk expected
  if not (worthPushing resolved)
    then fallback
    else case expression of
      IfExpression condition thenBlock (Just elseBranch) -> do
        conditionType <- statementExpression needs declared rigid condition
        _ <- unify (locatedSpan condition) boolType conditionType
        _ <- checkBlockAgainst needs declared rigid resolved thenBlock
        _ <- checkAgainst needs declared rigid resolved elseBranch
        recordExpression spanValue resolved
        pure resolved
      IfLetExpression pattern' subject thenBlock (Just elseBranch) -> do
        borrowed <- statementExpression needs declared rigid subject
        subjectType <- throughBorrow (locatedSpan subject) borrowed
        inTypeScope $ do
          bindPattern declared rigid pattern' subjectType
          _ <- checkBlockAgainst needs declared rigid resolved thenBlock
          pure ()
        _ <- checkAgainst needs declared rigid resolved elseBranch
        recordExpression spanValue resolved
        pure resolved
      MatchExpression scrutinee arms -> do
        subject <- statementExpression needs declared rigid scrutinee
        resolvedSubject <- zonk subject
        mapM_ (checkArmAgainst needs declared rigid resolved resolvedSubject) arms
        checkExhaustive declared spanValue resolvedSubject arms
        recordExpression spanValue resolved
        pure resolved
      ArrayExpression members
        | NominalType identity [element] <- resolved
        , nominalName identity == "Array" -> checkMembers resolved element members
      SetExpression members
        | NominalType identity [element] <- resolved
        , nominalName identity == "Set" -> checkMembers resolved element members
      BlockExpression block -> do
        _ <- checkBlockAgainst needs declared rigid resolved block
        recordExpression spanValue resolved
        pure resolved
      _ -> fallback
 where
  checkMembers resolved element members = do
    mapM_ (checkAgainst needs declared rigid element) members
    recordExpression spanValue resolved
    pure resolved

  {-| Returning what `unify` produced, rather than the inferred type, is what
      keeps a failure from being reported twice: the caller unifies again
      against the same expectation, and `ErrorType` absorbs there. -}
  fallback = do
    actual <- statementExpression needs declared rigid located
    unified <- expect spanValue expected actual
    requireConcreteSetLiteral spanValue expression unified
    pure unified

  {-| Only a dynamic expectation changes an outcome, and pushing one inward
      costs a walk. Anything else is left to inference, which already handles
      it and produces the diagnostics readers are used to. -}
  worthPushing typeValue = case typeValue of
    DynamicTypeValue _ -> True
    NominalType _ arguments -> any worthPushing arguments
    TupleTypeValue members -> any worthPushing members
    ReferenceTypeValue _ target -> worthPushing target
    _ -> False

{-| A block checked against an expectation pushes it to the trailing
    expression, which is the block's value. It is a scope, as `checkBlock`'s
    is. -}
checkBlockAgainst :: StatementNeeds -> DeclaredTypes -> [(Text, Int)] -> Type -> Located Block -> Checker Type
checkBlockAgainst needs declared rigid expected (Located blockSpan block) = inTypeScopeWith $ do
  checkStatements needs declared rigid block
  case blockResult block of
    Nothing -> do
      let actual = resultlessBlockType block
      _ <- expect blockSpan expected actual
      pure actual
    Just expression -> checkAgainst needs declared rigid expected expression

checkArmAgainst
  :: StatementNeeds
  -> DeclaredTypes -> [(Text, Int)] -> Type -> Type -> Located MatchArm -> Checker ()
checkArmAgainst needs declared rigid expected subject (Located _ arm) = inTypeScope $ do
  bindPattern declared rigid (armPattern arm) subject
  mapM_ (checkGuard needs declared rigid) (armGuard arm)
  _ <- checkAgainst needs declared rigid expected (armBody arm)
  pure ()

{-| An expression statement whose value is lost where no reader meant it to
    be. Two shapes: arithmetic, a comparison, a literal, or a name, whose only
    work is the value; and any statement with a value that is followed by a
    line beginning with `-`, which a line break has split from it, so the first
    line's value is dropped and the second is negated alone. A call standing
    alone is an answer the writer asked for and is not warned about. -}
reportDiscardedValue :: Type -> Bool -> Located Expression -> Checker ()
reportDiscardedValue inferred beforeNegation (Located spanValue expression) = do
  resolved <- zonk inferred
  when (isPureValue expression || (beforeNegation && carriesValue resolved)) $
    warn "W3004"
      spanValue
      "this value is computed and never used"
      ( Just
          "bind it, return it, or join it to the line above; a line that starts with - begins a new statement"
      )
 where
  isPureValue value = case value of
    LiteralExpression _ -> True
    NameExpression _ -> True
    UnaryExpression operator _ -> operator `elem` ["-", "!", "~"]
    BinaryExpression _ operator _ -> operator `elem` pureOperators
    _ -> False
  pureOperators =
    ["+", "-", "*", "/", "%", "==", "!=", "<", "<=", ">", ">=", "&", "|", "^", "<<", ">>"]
  carriesValue resolved = case resolved of
    UnitTypeValue -> False
    NeverType -> False
    ErrorType -> False
    VariableType _ -> False
    _ -> True

reportDiscardedResult :: StatementNeeds -> DeclaredTypes -> [(Text, Int)] -> Located Expression -> Checker ()
reportDiscardedResult needs declared rigid (Located spanValue expression) = case expression of
  CallExpression callee _ -> case locatedValue callee of
    MemberExpression receiver member
      | locatedValue member `elem` nonMutatingMethods -> do
          receiverType <- statementExpression needs declared rigid receiver
          resolved <- zonk receiverType
          when (isCollection resolved) $
            warn "W3002"
              spanValue
              ( locatedValue member
                  <> " returns a new collection and this result is discarded"
              )
              ( Just
                  ( "assign it back, as in value = value."
                      <> locatedValue member
                      <> "(...), or remove the call"
                  )
              )
    _ -> pure ()
  _ -> pure ()
 where
  isCollection resolved = case resolved of
    NominalType identity _ -> nominalName identity `elem` ["Array", "Str"]
    ReferenceTypeValue _ inner -> isCollection inner
    _ -> False

{-| Check a trait member with a rigid `Self` bound, or an implementation member
    with `Self` aliased to its canonical target. -}
checkMember
  :: StatementNeeds
  -> DeclaredTypes
  -> [(Text, Int)]
  -> [(Text, [Type])]
  -> Maybe NominalId
  -> Located Function
  -> Checker ()
checkMember needs declared enclosing enclosingBounds selfBound (Located _ value) =
  statementFunction needs MemberFunction declared enclosing enclosingBounds selfBound value

{-| @Type.Check.FunctionRole — whether a function owns the module-scope name it
    is written under.

    A member does not: its scheme is recorded under a qualified key, and the
    plain name may belong to an unrelated free function in the same module.
    Tying a member's body to whatever that name happens to hold would unify two
    signatures that were never meant to meet. -}
data FunctionRole = ModuleScopeFunction | MemberFunction
  deriving stock (Eq, Show)
