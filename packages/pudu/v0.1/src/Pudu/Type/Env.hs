{-| @Type.Env.Module — owns checker state and declared signatures -}
module Pudu.Type.Env
  ( Checker
  , LoopFrame (..)
  , UnsafeFrame (..)
  , enterLoop
  , enterUnsafe
  , leaveLoop
  , loopTarget
  , markLoopBroken
  , withoutLoops
  , insideUnsafe
  , leaveUnsafe
  , recordComptimeFunction
  , isComptimeFunction
  , inComptime
  , withComptime
  , inDeriveChecking
  , withDeriveChecking
  , recordUnsafeFunction
  , unsafeFunctionCapabilities
  , inheritRestrictions
  , preservingName
  , useCapability
  , useUnsafeRegion
  , CheckerProducts (..)
  , DeclaredTypes (..)
  , NameBinding (..)
  , bindName
  , bindConstructorName
  , aliasName
  , lookupBinding
  , recordDeclaredMethod
  , bindImportedMethod
  , emptyDeclared
  , freshVariable
  , constrainIntegerLiteral
  , finalizeIntegerLiterals
  , isEntryResult
  , joinLiteral
  , noteEntryResult
  , setEntryFunction
  , standsForLiteral
  , finalizeIntegerLiteralsBetween
  , finalizeIntegerLiteralsSince
  , integerLiteralCheckpoint
  , inTypeScope
  , insideClosure
  , capturedFromOutside
  , inTypeScopeWith
  , lookupField
  , lookupDeclaredName
  , finalExpressionTypes
  , finalInstantiations
  , lookupOwnerVariants
  , lookupTypeParams
  , lookupName
  , lookupLocalName
  , qualifiesSomething
  , isImportedMethod
  , isMethodKey
  , lookupVariant
  , lookupVariantIn
  , lookupVariantFields
  , lookupRecordedExpression
  , setWritableNames
  , isWritableName
  , admitLentArgument
  , isLentArgument
  , isMutableField
  , recordUnwrittenParameter
  , markResultSpans
  , recordMethodReceiver
  , recordMoves
  , methodReceivers
  , isResultSpan
  , takeUnwrittenParameters
  , recordExpression
  , recordSelection
  , recordSubscript
  , SubscriptKey (..)
  , recordInstantiation
  , recordProvider
  , recordProviderSelection
  , recordDynamicWidening
  , recordOwner
  , recordTraitMethodOwner
  , recordVariantOwner
  , recordImplementationOwner
  , recordPatternTest
  , patternTests
  , noteStaticTrait
  , isStaticTrait
  , report
  , reportedAt
  , negateIntegerLiteral
  , settleIntegerLiteral
  , rigidBoundsOf
  , rigidSatisfies
  , takeObligations
  , TypeWait (..)
  , OperandUse (..)
  , keepOperand
  , takeOperands
  , WaitKind (..)
  , addWait
  , requeueWait
  , takeWaits
  , forWaits
  , inScopeOf
  , withInputHints
  , inputHints
  , hasErrorReport
  , TraitObligation (..)
  , ObligationKind (..)
  , warn
  , withRigidBounds
  , withAdditionalRigidBounds
  , withLocalObligations
  , lookupImplementations
  , ambiguousProviders
  , markAmbiguousMethod
  , methodProvider
  , recordMethodProvider
  , setProviderNames
  , providerSpelling
  , lookupProviderName
  , addObligation
  , addDynamicObligation
  , resolveVariable
  , runChecker
  , evalChecker
  , InstalledNames
  , installedNames
  , installNames
  , setVariable
  , validateIntegerLiteralsSince
  , withDeclared
  ) where

import Data.Bits (finiteBitSize)
import Data.IntMap.Strict (IntMap)
import qualified Data.IntMap.Strict as IntMap
import Data.IntSet (IntSet)
import qualified Data.IntSet as IntSet
import Data.List (partition)
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Diagnostic
  ( Diagnostic
  , Severity (..)
  , diagnostic
  , diagnosticSeverity
  , mkDiagnosticCode
  , sortDiagnostics
  , withHelp
  )
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName)
import Pudu.Lifecycle.Constants (lifecycleModule, lifecycleSchemas)
import Pudu.Frontend.Syntax.Tree (AttributeParameter, Capability (..), Expression)
import Pudu.Source (Span)
import Pudu.IntegerLiteral (fitsIntegerType)
import Pudu.Type.Frontier (splitSince, splitBetween)
import Pudu.Type.Implementation (ImplementationRule)
import Pudu.Type.Readable (readableTypeWith)
import Pudu.Type.Value
  ( ProviderSelection (..), OwnerSelection (..), NominalId (..), Scheme (..), Type (..), TypeVar (..), integerType, nominalKey, nominalName )

{-| @Type.Env.Declared — what the module's declarations contribute.

    Record fields and sum variants are keyed by the names their declarations
    introduced, which is how a construction or a pattern finds its shape. -}
data DeclaredTypes = DeclaredTypes
  { declaredNames :: !(Map Text NominalId)
  , declaredKinds :: !(Map NominalId [Int])
  , declaredParams :: !(Map NominalId [Text])
  , declaredFields :: !(Map NominalId [(Text, Type)])
  {-| The record fields declared `mut`, which are the only fields an
      assignment may write. Kept apart from the field types because nothing
      but a place asks. -}
  , declaredMutableFields :: !(Set (NominalId, Text))
  , declaredVariants :: !(Map Text (NominalId, [Text], [Type]))
  {-| The same variants, keyed by the type that owns them as well as by their
      name.

      Two modules may each declare a variant called `Text`, and a bare-name
      table can only hold one of them — so a pattern would match against
      whichever module happened to be loaded last, which is not a property of
      the module being checked. Keyed by owner there is no collision to
      resolve. -}
  , declaredOwnedVariants :: !(Map (NominalId, Text) (NominalId, [Text], [Type]))
  , declaredVariantFields :: !(Map (NominalId, Text) [Text])
  , declaredOwners :: !(Map NominalId [Text])
  , declaredImpls :: !(Map (NominalId, NominalId) [ImplementationRule])
  , declaredAliases :: !(Map Text ([Text], Type))
  , declaredTraitNames :: !(Set NominalId)
  {-| The module qualifiers whose interface was found.

      A qualified type name is only worth judging when the module it names is
      one the compiler actually read. Absent from here means nothing could be
      known about it, and silence is the honest answer. -}
  , declaredQualifiers :: !(Set Text)
  {-| Sum types carrying `@static_function`: every function given to one of
      their constructors must name a module-level function. Kept by nominal
      identity, so the rule holds through any import alias. -}
  , declaredStaticFunctions :: !(Set NominalId)
  {-| Every attribute name in reach, with the modules that declare it and the
      literal kind of each argument there. A name absent here is no attribute
      at all. -}
  , declaredAttributes :: !(Map Text (Map ModuleName [AttributeParameter]))
  {-| The attributes the module being checked declares itself. -}
  , declaredOwnAttributes :: !(Map Text [AttributeParameter])
  }
  deriving stock (Eq, Show)

data ObligationKind = CallBound | DynamicWidening
  deriving stock (Eq, Show)

data TraitObligation = TraitObligation !ObligationKind !Span !Type !Type
  deriving stock (Eq, Show)

emptyDeclared :: DeclaredTypes
emptyDeclared =
  DeclaredTypes
    { declaredNames = Map.empty
    , declaredKinds = Map.empty
    , declaredParams = Map.empty
    , declaredFields = Map.empty
    , declaredMutableFields = Set.empty
    , declaredVariants = Map.empty
    , declaredOwnedVariants = Map.empty
    , declaredVariantFields = Map.empty
    , declaredOwners = Map.empty
    , declaredImpls = Map.empty
    , declaredAliases = Map.empty
    , declaredTraitNames = Set.empty
    , declaredQualifiers = Set.empty
    , declaredStaticFunctions = Set.empty
    , declaredAttributes = Map.map (Map.singleton lifecycleModule) lifecycleSchemas
    , declaredOwnAttributes = Map.empty
    }

{-| Constructor identity follows aliases; ordinary bindings clear it on shadowing. -}
data NameBinding
  = ValueBinding !Scheme
  | ConstructorBinding !NominalId !Text !Scheme
  deriving (Eq, Show)

schemeOf :: NameBinding -> Scheme
schemeOf binding = case binding of
  ValueBinding scheme -> scheme
  ConstructorBinding _ _ scheme -> scheme

{-| A read of a value whose type is still open. `waitResult` is the type the use
    of what was read has been given meanwhile, and `waitScope` where it was
    written. -}
data TypeWait = TypeWait
  { waitKind :: !WaitKind
  , waitSpan :: !Span
  , waitType :: !Type
  , waitResult :: !Type
  , waitScope :: !WaitScope
  }

{-| The names, closures, and unsafe regions around a queued read. -}
data WaitScope = WaitScope
  { scopeFrames :: ![Map Text NameBinding]
  , scopeClosureDepths :: ![Int]
  , scopeRegions :: ![UnsafeFrame]
  }

{-| An operand whose type was open when its operator was checked. -}
data OperandUse = OperandUse
  { usedSpan :: !Span
  , usedOperator :: !Text
  , usedOperand :: !Type
  }

{-| What was read: a member, with its receiver when it is called; an
    element, with every index and the written position of a single one; what a
    loop binds; or the text a joined element holds. -}
data WaitKind
  = MemberWait !Text !(Maybe (Located Expression))
  | IndexWait ![(Span, Type)] !(Maybe Integer)
  | IterationWait
  | JoinWait

{-| @Type.Env.State — the checker's working state.

    The checker keeps its own name frames rather than reusing the resolver's
    symbol table: the two phases walk the same tree in the same order, and a
    shared resolved representation is the slice that removes this duplication. -}
data CheckerState = CheckerState
  { stateNext :: !Int
  , stateSubstitution :: !(IntMap Type)
  , stateFrames :: ![Map Text NameBinding]
  , stateImportedMethods :: !(Set Text)
  , stateDeclared :: !DeclaredTypes
  , stateTypes :: ![(SpanKey, Type)]
  , stateVisibleProviderNames :: !(Map Text NominalId)
  {-| Preferred spellings are demanded only when ambiguity needs diagnostic help. -}
  , stateProviderNames :: ~(Map NominalId Text)
  , stateMethodProviders :: !(Map Text NominalId)
  , stateAmbiguousMethods :: !(Map Text [NominalId])
  , stateUnsafeFrames :: ![UnsafeFrame]
  , stateLoopFrames :: ![LoopFrame]
  {-| How deep the name frames were when each enclosing closure began.

      A closure captures what it can see, and the copy it captures is its own.
      An assignment to a name from outside therefore writes the closure's copy
      and leaves the original alone, so the depth is kept in order to tell a
      name the closure declared from one it only captured. -}
  , stateClosureDepths :: ![Int]
  , stateReportedSpans :: !(Set (Span, Text))
  , stateUnsafeFunctions :: !(Map Text [Capability])
  {-| Whether each declared function may run at compile time.

      A map rather than a list of the compile-time ones, because the question
      asked at a call is three-way. A name recorded `True` may be called from a
      compile-time body; one recorded `False` is a declared function that may
      not, and is refused early with a good diagnostic. A name absent from the
      map is a parameter, a local, or a built-in — nothing here knows what it
      holds, and refusing it made higher-order compile-time code unwritable
      while adding no guarantee, since an effect reached while folding is
      refused then and there. -}
  , stateComptimeFunctions :: !(Map Text Bool)
  {-| How many arguments a declared function must be given.

      The parameters without defaults. A function type records what each
      parameter takes and not whether it has to be supplied, so a call missing
      one was accepted and became a runtime fault; the count that decides it is
      known where the declaration is read and is kept here under its name. A
      name absent from the map is a parameter, a local, or a value obtained some
      other way, about which nothing is claimed. -}
  , stateInComptime :: !Bool
  {-| Whether derive definitions are being checked. A compile-time loop inside
      one checks rigidly under its `where` bounds; anywhere else it is refused
      because instantiation has not run. Scoped like `withComptime`, restoring
      the previous setting on exit. -}
  , stateInDeriveChecking :: !Bool
  , stateObligations :: ![TraitObligation]
  {-| Reads of a value whose type was open, latest first. -}
  , stateWaits :: ![TypeWait]
  {-| Reads still to be looked at while an earlier one is being typed. -}
  , stateWaitsBehind :: ![TypeWait]
  {-| Operands to judge once inference has finished, latest first. -}
  , stateOperandsRev :: ![OperandUse]
  {-| Unwritten parameters of the enclosing function literals, with the input
      type each literal's call gives them. -}
  , stateInputHints :: ![(Type, Type)]
  , stateIntegerLiterals :: ![IntegerConstraint]
  {-| Variables that stand for an integer literal, or were joined with one. -}
  , stateLiteralVariables :: !IntSet
  {-| The function whose statements are a prompt's entries, and its result
      once its body is being checked. -}
  , stateEntryFunction :: !(Maybe Text)
  , stateEntryResult :: !(Maybe Type)
  , stateIntegerKinds :: ![(Span, Text)]
  , stateRigidBounds :: !(Map Text [Type])
  {-| Uses of names that reach a `var` binding, from the resolver. -}
  , stateWritableNames :: !(Set SpanKey)
  {-| The `&mut` expressions written directly as a call's arguments, the one
      position where lending a place means something. -}
  , stateLentArguments :: !(Set SpanKey)
  {-| Function literal parameters written without a type, proved not to be
      exclusive references once inference has settled them. -}
  , stateUnwrittenParameters :: ![(Span, Type)]
  , stateDiagnosticsRev :: ![Diagnostic]
  {-| The methods this module's own declarations provide — its impls, the
      trait defaults those inherit, and its traits' members — by owner. -}
  , stateDeclaredMethodsRev :: ![(NominalId, Text, Scheme, Span)]
  {-| The same methods' qualified keys, which `isMethodKey` asks of every call
      on a built-in type. -}
  , stateDeclaredMethodKeys :: !(Set Text)
  {-| Traits declaring a member that takes no `self`. A parameter bounded by
      one of them may be called through statically, which needs its chosen
      type at run time. -}
  , stateStaticTraits :: !(Set NominalId)
  {-| Instantiations of parameters bounded by a static trait, by the span of
      the reference that instantiated them, in the scheme's parameter order. -}
  , stateSelectionsRev :: ![(Span, [Type])]
  {-| How each `[]` on a type implementing `Std.Index` builds its key, by the
      span of the indexing expression. -}
  , stateSubscriptsRev :: ![(Span, SubscriptKey)]
  {-| Every instantiation of a generic value other than a constructor, by the
      span of the reference, with the types it chose for the parameters.
      Ownership checking refuses one that chose a type needing drop. -}
  , stateInstantiationsRev :: ![(Span, [Type])]
  , stateProvidersRev :: ![(Span, ProviderSelection)]
  , stateDynamicWideningsRev :: ![(Span, NominalId, Type)]
  , stateOwnersRev :: ![(Span, OwnerSelection)]
  , statePatternTests :: !(Set Span)
  {-| Expressions whose value is the enclosing function's result: a body's
      tail, the tails of branches standing there, and every `return` operand.
      Marked before their subexpressions are checked, so a match learns its
      position when it is reached. -}
  , stateResultSpans :: !(Set Span)
  {-| The receiver of every call that selected a declared method, with whether
      that method takes `self` by value. Ownership checking reads it after the
      bodies are checked, so a by-value receiver moves and a borrowed one does
      not; a receiver absent here called a builtin method. -}
  , stateMethodReceivers :: !(Map.Map Span Bool)
  {-| The uses ownership checking found to move a value that needs drop. -}
  , stateMoves :: !(Set Span)
  {-| The binders ownership checking found to own a value that needs drop. -}
  , stateOwned :: !(Set Span)
  }

{-| How an indexing expression on a type implementing `Std.Index` passes its
    indices: the one index as the key, all of them as a tuple, or all of them
    as an array. Built-in indexing records nothing. -}
data SubscriptKey = SubscriptSingle | SubscriptTuple | SubscriptArray
  deriving stock (Eq, Show)

type SpanKey = Span

data IntegerConstraint = IntegerConstraint
  { integerConstraintSpan :: !Span
  , integerConstraintValue :: !Integer
  , integerConstraintVariable :: !TypeVar
  }

{-| @Type.Env.Products — the types a run recorded and what it diagnosed -}
data CheckerProducts = CheckerProducts
  {-| Final expression facts are demanded by tooling; live checking still uses
      stateTypes, so diagnostic-only publication need not rebuild this list. -}
  { producedTypes :: ~[(SpanKey, Type)]
  , producedSchemes :: ![(Text, Scheme)]
  , producedDiagnostics :: ![Diagnostic]
  {-| What `recordDeclaredMethod` collected, in declaration order. -}
  , producedMethods :: ![(NominalId, Text, Scheme, Span)]
  {-| The type inference settled on for each integer literal.

      A literal written without a suffix is not a platform `Int` merely because
      it was written plainly: `let count: Int8 = 127` makes it an `Int8`, and so
      does passing it to a parameter declared one. Only the checker knows, and
      without this nothing downstream could — the evaluator built every
      suffixless literal as a platform integer, so the width a declaration
      promised was never enforced on it. -}
  , producedIntegerKinds :: ![(Span, Text)]
  {-| Every recorded static selection with inference settled. -}
  , producedSelections :: ![(Span, [Type])]
  , producedSubscripts :: ![(Span, SubscriptKey)]
  , producedProviders :: ![(Span, ProviderSelection)]
  , producedDynamicWidenings :: ~[(Span, NominalId, Type)]
  , producedOwners :: ![(Span, OwnerSelection)]
  {-| Every use that moves a value needing drop, so each engine stops owning
      it where it moved instead of dropping it at the end of its scope. -}
  , producedMoves :: !(Set Span)
  {-| Every binder that owns a value needing drop, dropped where it ends. -}
  , producedOwned :: !(Set Span)
  }

newtype Checker a = Checker (CheckerState -> (a, CheckerState))

instance Functor Checker where
  fmap transform (Checker action) =
    Checker $ \state -> case action state of
      (value, next) -> next `seq` (transform value, next)

instance Applicative Checker where
  pure value = Checker $ \state -> state `seq` (value, state)
  Checker leftAction <*> Checker rightAction =
    Checker $ \state -> case leftAction state of
      (transform, afterLeft) -> afterLeft `seq` case rightAction afterLeft of
        (value, afterRight) -> afterRight `seq` (transform value, afterRight)

instance Monad Checker where
  Checker action >>= continue =
    Checker $ \state -> case action state of
      (value, next) -> next `seq` case continue value of
        Checker continued -> continued next

{-| The value an action computes, with everything it recorded discarded.

    For work whose only product is its value, such as forming the declarations
    a whole module graph shares, where a diagnostic belongs to the module that
    wrote the declaration and is reported when that module is checked. -}
evalChecker :: Checker a -> a
evalChecker (Checker action) = fst (action initialState)

runChecker :: Checker a -> CheckerProducts
runChecker (Checker action) = case action initialState of
  (_, CheckerState
    { stateSubstitution = substitution
    , stateTypes = types
    , stateFrames = frames
    , stateDiagnosticsRev = diagnostics
    , stateIntegerKinds = kinds
    , stateDeclaredMethodsRev = methods
    , stateSelectionsRev = selections
    , stateSubscriptsRev = subscripts
    , stateProvidersRev = providers
    , stateDynamicWideningsRev = widenings
    , stateOwnersRev = owners
    , stateMoves = moves
    , stateOwned = owned
    }) -> CheckerProducts
      { producedTypes = reverse (map (fmap (resolveFinal substitution)) types)
      , producedSchemes = finalSchemes substitution frames
      , producedDiagnostics = sortDiagnostics (reverse diagnostics)
      , producedIntegerKinds = reverse kinds
      , producedMethods = reverse methods
      , producedProviders = reverse (map (fmap (resolveProvider substitution)) providers)
      , producedDynamicWidenings =
          [(at, trait, resolveFinal substitution payload) | (at, trait, payload) <- reverse widenings]
      , producedOwners = reverse owners
      , producedMoves = moves
      , producedOwned = owned
      , producedSelections = reverse (map (fmap (map (resolveFinal substitution))) selections)
      , producedSubscripts = reverse subscripts
      }
 where
  resolveProvider substitution selected = selected
    { providerArguments = map (resolveFinal substitution) (providerArguments selected)
    , providerReceiver = fmap (resolveFinal substitution) (providerReceiver selected)
    }

{-| The module frame as inference left it, with every variable resolved.

    Documentation and search read this rather than the written annotations,
    so an unannotated declaration still has the signature the compiler gave
    it, and an annotated one is reported exactly as the compiler understood
    it rather than as it was spelled. -}
finalSchemes :: IntMap Type -> [Map Text NameBinding] -> [(Text, Scheme)]
finalSchemes substitution frames = case reverse frames of
  [] -> []
  moduleFrame : _ -> map resolveScheme (Map.toList moduleFrame)
 where
  resolveScheme (name, binding) =
    let scheme = schemeOf binding
    in (name, scheme{schemeType = resolveFinal substitution (schemeType scheme)})

initialState :: CheckerState
initialState =
  CheckerState
    { stateNext = 0
    , stateSubstitution = IntMap.empty
    , stateFrames = [Map.empty]
    , stateImportedMethods = Set.empty
    , stateDeclared = emptyDeclared
    , stateTypes = []
    , stateVisibleProviderNames = Map.empty
    , stateProviderNames = Map.empty
    , stateMethodProviders = Map.empty
    , stateAmbiguousMethods = Map.empty
    , stateUnsafeFrames = []
    , stateLoopFrames = []
    , stateClosureDepths = []
    , stateReportedSpans = Set.empty
    , stateUnsafeFunctions = Map.empty
    , stateComptimeFunctions = Map.empty
    , stateInComptime = False
    , stateInDeriveChecking = False
    , stateObligations = []
    , stateWaits = []
    , stateWaitsBehind = []
    , stateOperandsRev = []
    , stateInputHints = []
    , stateIntegerLiterals = []
    , stateLiteralVariables = IntSet.empty
    , stateEntryFunction = Nothing
    , stateEntryResult = Nothing
    , stateIntegerKinds = []
    , stateRigidBounds = Map.empty
    , stateWritableNames = Set.empty
    , stateLentArguments = Set.empty
    , stateUnwrittenParameters = []
    , stateDiagnosticsRev = []
    , stateDeclaredMethodsRev = []
    , stateDeclaredMethodKeys = Set.empty
    , stateStaticTraits = Set.empty
    , stateSelectionsRev = []
    , stateSubscriptsRev = []
    , stateInstantiationsRev = []
    , stateProvidersRev = []
    , stateDynamicWideningsRev = []
    , stateOwnersRev = []
    , statePatternTests = Set.empty
    , stateResultSpans = Set.empty
    , stateMethodReceivers = Map.empty
    , stateMoves = Set.empty
    , stateOwned = Set.empty
    }

{-| What installing a graph's interfaces left in the checker: the names it
    bound, the restrictions those names carry, and the next free variable.

    A consumer starts from this rather than installing every interface again.
    The frame is a persistent map, so every consumer shares it and pays only for
    what it adds. The next variable travels with it, so a variable the
    installation made can never be confused with one the consumer makes. -}
data InstalledNames = InstalledNames
  { installedFrame :: !(Map Text NameBinding)
  , installedUnsafe :: !(Map Text [Capability])
  , installedComptime :: !(Map Text Bool)
  {-| The imported traits with a member that takes no `self`, whose calls
      through a bounded parameter must carry the types a reference chose. -}
  , installedStatic :: !(Set NominalId)
  , installedNext :: !Int
  }

instance Eq InstalledNames where
  left == right =
    installedFrame left == installedFrame right
      && installedUnsafe left == installedUnsafe right
      && installedComptime left == installedComptime right
      && installedStatic left == installedStatic right
      && installedNext left == installedNext right

instance Show InstalledNames where
  show value = "InstalledNames {" <> show (Map.size (installedFrame value)) <> " names}"

installedNames :: Checker InstalledNames
installedNames =
  Checker $ \state ->
    ( InstalledNames
        { installedFrame = case stateFrames state of
            current : _ -> current
            [] -> Map.empty
        , installedUnsafe = stateUnsafeFunctions state
        , installedComptime = stateComptimeFunctions state
        , installedStatic = stateStaticTraits state
        , installedNext = stateNext state
        }
    , state
    )

{-| Record a method this module's declarations provide for `owner`, so tooling
    can offer what a value of that type — or a parameter bounded by that trait —
    can be called with, from the same facts a call is checked against. The span
    is the method's name: for a generated method, its anchor in the derive that
    wrote it. -}
recordDeclaredMethod :: NominalId -> Located Text -> Scheme -> Checker ()
recordDeclaredMethod owner (Located at name) scheme =
  Checker $ \state ->
    ( ()
    , state
        { stateDeclaredMethodsRev = (owner, name, scheme, at) : stateDeclaredMethodsRev state
        , stateDeclaredMethodKeys = Set.insert (nominalKey owner <> "." <> name) (stateDeclaredMethodKeys state)
        }
    )

{-| Begin from installed names, before anything of the module's own is bound. -}
installNames :: InstalledNames -> Checker ()
installNames installed =
  Checker $ \state ->
    ( ()
    , state
        { stateFrames = case stateFrames state of
            current : rest -> (current <> installedFrame installed) : rest
            [] -> [installedFrame installed]
        , stateUnsafeFunctions = stateUnsafeFunctions state <> installedUnsafe installed
        , stateComptimeFunctions = stateComptimeFunctions state <> installedComptime installed
        , stateStaticTraits = stateStaticTraits state <> installedStatic installed
        , stateNext = max (stateNext state) (installedNext installed)
        }
    )

freshVariable :: Checker Type
freshVariable =
  Checker $ \state ->
    (VariableType (TypeVar (stateNext state)), state{stateNext = stateNext state + 1})

constrainIntegerLiteral :: Span -> Integer -> Maybe Text -> Checker Type
constrainIntegerLiteral spanValue value selectedType =
  Checker $ \state ->
    let variable = TypeVar (stateNext state)
        substitutions = case selectedType of
          Nothing -> stateSubstitution state
          Just name ->
            IntMap.insert (stateNext state) (NominalType (NominalId Nothing name) []) (stateSubstitution state)
        constraint = IntegerConstraint spanValue value variable
     in ( VariableType variable
        , state
            { stateNext = stateNext state + 1
            , stateSubstitution = substitutions
            , stateIntegerLiterals = constraint : stateIntegerLiterals state
            , stateLiteralVariables = IntSet.insert (stateNext state) (stateLiteralVariables state)
            }
        )

{-| Settle a pending integer literal to `Int` when something needs its type now.

    A literal's type stays open until its constraints are finalized, so that
    `let small: UInt8 = 3` can choose the width. A method call cannot wait: the
    member it names has to be looked up on a type, and looking it up on an open
    variable would accept any name and answer an unchecked result. `Int` is the
    type finalization would choose for a literal nothing else constrained, so
    settling early changes no program that checked before except the ones whose
    member did not exist. A literal a queued read uses is left open, because
    the read may still say which type it is. Answers whether the variable was
    settled. -}
settleIntegerLiteral :: TypeVar -> Checker Bool
settleIntegerLiteral variable = do
  constraints <- Checker $ \state -> (stateIntegerLiterals state, state)
  -- A literal's variable may already stand for another open variable, as it
  -- does once `let n = 3` has unified the binding with the literal.
  resolved <- mapM (resolveRemembering . integerConstraintVariable) constraints
  awaited <- Checker $ \state -> (Set.member variable (awaitedVariables state), state)
  if VariableType variable `elem` resolved && not awaited
    then setVariable variable integerType >> pure True
    else pure False

negateIntegerLiteral :: Type -> Checker Bool
negateIntegerLiteral typeValue = case typeValue of
  VariableType variable ->
    Checker $ \state ->
      let (found, constraints) = negateMatching variable (stateIntegerLiterals state)
       in (found, state{stateIntegerLiterals = constraints})
  _ -> pure False

{-| Remember what inference settled on for a literal, so evaluation can build
    it as the type it is rather than as the type it was spelled. -}
{-| The whole span is the key, not its offsets. Two files hold a literal at the
    same offsets all the time, and the evaluator reads one table for a program
    and every module it depends on. -}
noteStaticTrait :: NominalId -> Checker ()
noteStaticTrait owner =
  Checker $ \state -> ((), state{stateStaticTraits = Set.insert owner (stateStaticTraits state)})

isStaticTrait :: NominalId -> Checker Bool
isStaticTrait owner = Checker $ \state -> (Set.member owner (stateStaticTraits state), state)

{-| Canonical evidence consumed once by executable symbol resolution. -}
recordProvider :: Span -> NominalId -> Checker ()
recordProvider at owner = recordProviderSelection at (ProviderSelection owner [] Nothing)

recordProviderSelection :: Span -> ProviderSelection -> Checker ()
recordProviderSelection at selected = Checker $ \state ->
  ((), state{stateProvidersRev = (at, selected) : stateProvidersRev state})

recordDynamicWidening :: Span -> NominalId -> Type -> Checker ()
recordDynamicWidening at trait payload = Checker $ \state ->
  ((), state{stateDynamicWideningsRev = (at, trait, payload) : stateDynamicWideningsRev state})

{-| A checked implementation target retains its full alias-expanded parameter shape. -}
recordImplementationOwner :: Span -> Type -> Checker ()
recordImplementationOwner at target = Checker $ \state ->
  ((), state{stateOwnersRev = (at, ImplementationOwner target) : stateOwnersRev state})

{-| Concrete identity is distinct from a trait provider at the same span. -}
recordOwner :: Span -> NominalId -> Checker ()
recordOwner at owner = Checker $ \state ->
  ((), state{stateOwnersRev = (at, ConcreteOwner owner) : stateOwnersRev state})

{-| An unbound method value retains the checked trait's canonical identity. -}
recordTraitMethodOwner :: Span -> NominalId -> Checker ()
recordTraitMethodOwner at owner = Checker $ \state ->
  ((), state{stateOwnersRev = (at, TraitMethodOwner owner) : stateOwnersRev state})

{-| Variant selections retain declared field order when the payload is named. -}
recordVariantOwner :: Span -> NominalId -> Text -> [Text] -> Checker ()
recordVariantOwner at owner label fields = Checker $ \state ->
  ((), state{stateOwnersRev = (at, VariantOwner owner label fields) : stateOwnersRev state})

{-| Record subject-sensitive tests without retaining checker state in products. -}
recordPatternTest :: Span -> Checker ()
recordPatternTest at = Checker $ \state ->
  ((), state{statePatternTests = Set.insert at (statePatternTests state)})

patternTests :: Checker (Set Span)
patternTests = Checker $ \state -> (statePatternTests state, state)


recordSelection :: Span -> [Type] -> Checker ()
recordSelection spanValue chosen =
  Checker $ \state -> ((), state{stateSelectionsRev = (spanValue, chosen) : stateSelectionsRev state})

recordSubscript :: Span -> SubscriptKey -> Checker ()
recordSubscript spanValue key =
  Checker $ \state -> ((), state{stateSubscriptsRev = (spanValue, key) : stateSubscriptsRev state})

recordInstantiation :: Span -> [Type] -> Checker ()
recordInstantiation spanValue chosen =
  Checker $ \state -> ((), state{stateInstantiationsRev = (spanValue, chosen) : stateInstantiationsRev state})

recordIntegerKind :: Span -> Text -> Checker ()
recordIntegerKind spanValue name =
  Checker $ \state ->
    ((), state{stateIntegerKinds = (spanValue, name) : stateIntegerKinds state})

finalizeIntegerLiterals :: Checker ()
finalizeIntegerLiterals = do
  constraints <- takeIntegerConstraints
  mapM_ finalizeIntegerConstraint constraints

integerLiteralCheckpoint :: Checker Int
integerLiteralCheckpoint =
  Checker $ \state -> (stateNext state, state)

finalizeIntegerLiteralsSince :: Int -> Checker ()
finalizeIntegerLiteralsSince checkpoint = do
  constraints <- takeIntegerConstraintsWith (splitSince literalCreation checkpoint)
  mapM_ finalizeIntegerConstraint constraints

finalizeIntegerLiteralsBetween :: Int -> Int -> Checker ()
finalizeIntegerLiteralsBetween start end = do
  constraints <- takeIntegerConstraintsWith (splitBetween literalCreation start end)
  mapM_ finalizeIntegerConstraint constraints

validateIntegerLiteralsSince :: Int -> Checker ()
validateIntegerLiteralsSince checkpoint = do
  constraints <- takeResolvedIntegerConstraintsSince checkpoint
  mapM_ finalizeIntegerConstraint constraints

finalizeIntegerConstraint :: IntegerConstraint -> Checker ()
finalizeIntegerConstraint constraint = do
  let variable = integerConstraintVariable constraint
      value = integerConstraintValue constraint
      spanValue = integerConstraintSpan constraint
  resolved <- resolveRemembering variable
  selected <- case resolved of
    VariableType unresolved -> do
      setVariable unresolved integerType
      pure integerType
    other -> pure other
  case selected of
    NominalType identity []
      | nominalModule identity == Nothing -> do
          recordIntegerKind spanValue (nominalName identity)
          case fitsIntegerType (finiteBitSize (0 :: Int)) (nominalName identity) value of
            Just True -> pure ()
            Just False -> do
              report "E3018" spanValue
                ( "integer literal " <> Text.pack (show value)
                    <> " does not fit " <> nominalName identity
                )
                (Just "choose a wider integer type or change the literal")
              setVariable variable ErrorType
            Nothing -> nonInteger spanValue variable selected
    ErrorType -> pure ()
    _ -> nonInteger spanValue variable selected
 where
  nonInteger spanValue variable selected = do
    selectedText <- readableTypeWith lookupField selected
    report "E3001" spanValue
      ("expected " <> selectedText <> ", found Int")
      (Just "change the value, or change the declared type it must match")
    setVariable variable ErrorType

takeIntegerConstraints :: Checker [IntegerConstraint]
takeIntegerConstraints =
  Checker $ \state ->
    let (awaited, free) = partition (awaitedLiteral state) (stateIntegerLiterals state)
     in (reverse free, state{stateIntegerLiterals = awaited})

takeIntegerConstraintsWith
  :: ([IntegerConstraint] -> ([IntegerConstraint], [IntegerConstraint]))
  -> Checker [IntegerConstraint]
takeIntegerConstraintsWith select =
  Checker $ \state ->
    let constraints = stateIntegerLiterals state
        (selected, retained) = select constraints
        (awaited, free) = partition (awaitedLiteral state) selected
     in (reverse free, state{stateIntegerLiterals = if null awaited then retained else filter (not . among free) constraints})
 where
  among taken constraint = literalCreation constraint `elem` map literalCreation taken

takeResolvedIntegerConstraintsSince :: Int -> Checker [IntegerConstraint]
takeResolvedIntegerConstraintsSince checkpoint =
  Checker $ \state ->
    let (recent, older) = splitSince literalCreation checkpoint (stateIntegerLiterals state)
        isResolved constraint = case resolveFinal (stateSubstitution state)
          (VariableType (integerConstraintVariable constraint)) of
            VariableType _ -> False
            _ -> True
        (selected, unresolved) = partition isResolved recent
     in (reverse selected, state{stateIntegerLiterals = unresolved <> older})

{-| Whether a queued read uses the literal, so that its receiver may still say
    which integer type it is. -}
awaitedLiteral :: CheckerState -> IntegerConstraint -> Bool
awaitedLiteral state
  | Set.null awaited = const False
  | otherwise = \constraint ->
      case resolveFinal (stateSubstitution state) (VariableType (integerConstraintVariable constraint)) of
        VariableType variable -> Set.member variable awaited
        _ -> False
 where
  awaited = awaitedVariables state

{-| The open types the queued reads have been given in use. -}
awaitedVariables :: CheckerState -> Set TypeVar
awaitedVariables state = Set.fromList
  [ variable
  | wait <- stateWaitsBehind state <> stateWaits state
  , used <- waitResult wait : waitIndices (waitKind wait)
  , variable <- openVariables (resolveFinal (stateSubstitution state) used)
  ]
 where
  waitIndices kind = case kind of
    IndexWait indices _ -> map snd indices
    _ -> []

openVariables :: Type -> [TypeVar]
openVariables typeValue = case typeValue of
  VariableType variable -> [variable]
  NominalType _ arguments -> concatMap openVariables arguments
  AppliedType applied arguments -> concatMap openVariables (applied : arguments)
  TupleTypeValue members -> concatMap openVariables members
  FunctionTypeRequiring _ inputs _ result -> concatMap openVariables (result : inputs)
  ReferenceTypeValue _ target -> openVariables target
  RestrictedType _ inner -> openVariables inner
  _ -> []

literalCreation :: IntegerConstraint -> Int
literalCreation constraint =
  let TypeVar identity = integerConstraintVariable constraint
   in identity

{-| What a variable stands for, remembering it for every link on the way.

    The companion to the compression in [[Type Unify]]'s `shallow`, and needed
    with it rather than instead of it: one walks chains through the checker's
    state and the other through `resolveFinal`, which is an ordinary function
    and cannot write anything back. Shortening either alone leaves the other
    walking the same chains, which is why neither showed a gain on its own. -}
resolveRemembering :: TypeVar -> Checker Type
resolveRemembering variable = do
  solved <- resolveVariable variable
  case solved of
    Nothing -> pure (VariableType variable)
    Just (VariableType next) -> do
      endpoint <- resolveRemembering next
      case endpoint of
        VariableType other | other == variable -> pure endpoint
        _ -> do
          setVariable variable endpoint
          pure endpoint
    Just found -> pure found


negateMatching :: TypeVar -> [IntegerConstraint] -> (Bool, [IntegerConstraint])
negateMatching variable@(TypeVar requested) constraints = case constraints of
  [] -> (False, [])
  constraint : rest
    | literalCreation constraint < requested -> (False, constraints)
    | integerConstraintVariable constraint == variable ->
        (True, constraint{integerConstraintValue = negate (integerConstraintValue constraint)} : rest)
    | otherwise ->
        let (found, updated) = negateMatching variable rest
         in (found, constraint : updated)

resolveFinal :: IntMap Type -> Type -> Type
resolveFinal substitutions typeValue = case typeValue of
  VariableType (TypeVar identity) -> case IntMap.lookup identity substitutions of
    Nothing -> typeValue
    Just found -> resolveFinal substitutions found
  NominalType name arguments -> NominalType name (map (resolveFinal substitutions) arguments)
  TupleTypeValue members -> TupleTypeValue (map (resolveFinal substitutions) members)
  FunctionTypeRequiring asynchronous inputs required result ->
    FunctionTypeRequiring asynchronous
      (map (resolveFinal substitutions) inputs)
      required
      (resolveFinal substitutions result)
  ReferenceTypeValue mutable target ->
    ReferenceTypeValue mutable (resolveFinal substitutions target)
  other -> other

{-| Read what an inference variable has been solved to, if anything. -}
resolveVariable :: TypeVar -> Checker (Maybe Type)
resolveVariable (TypeVar identity) =
  Checker $ \state -> (IntMap.lookup identity (stateSubstitution state), state)

setVariable :: TypeVar -> Type -> Checker ()
setVariable (TypeVar identity) typeValue =
  Checker $ \state ->
    ((), state{stateSubstitution = IntMap.insert identity typeValue (stateSubstitution state)})

{-| Whether a variable can only become an integer type. -}
standsForLiteral :: TypeVar -> Checker Bool
standsForLiteral (TypeVar identity) =
  Checker $ \state -> (IntSet.member identity (stateLiteralVariables state), state)

{-| A variable joined with a literal's is held to what the literal is. -}
joinLiteral :: TypeVar -> TypeVar -> Checker ()
joinLiteral (TypeVar joined) (TypeVar kept) = Checker $ \state ->
  ( ()
  , if IntSet.member joined (stateLiteralVariables state)
      then state{stateLiteralVariables = IntSet.insert kept (stateLiteralVariables state)}
      else state
  )

setEntryFunction :: Maybe Text -> Checker ()
setEntryFunction name = Checker $ \state -> ((), state{stateEntryFunction = name})

{-| Keep the result of the function being checked when a prompt's entries are
    its statements. -}
noteEntryResult :: Text -> Type -> Checker ()
noteEntryResult name result = Checker $ \state ->
  ((), if stateEntryFunction state == Just name then state{stateEntryResult = Just result} else state)

isEntryResult :: Type -> Checker Bool
isEntryResult result = Checker $ \state -> (stateEntryResult state == Just result, state)

bindName :: Text -> Scheme -> Checker ()
bindName name = bindBinding name . ValueBinding

bindConstructorName :: NominalId -> Text -> Scheme -> Checker ()
bindConstructorName owner label = bindBinding label . ConstructorBinding owner label

aliasName :: Text -> Text -> Checker ()
aliasName original alias = do
  found <- lookupBinding original
  maybe (pure ()) (bindBinding alias) found

bindBinding :: Text -> NameBinding -> Checker ()
bindBinding name binding =
  Checker $ \state -> case stateFrames state of
    [] -> ((), state{stateFrames = [Map.singleton name binding]})
    current : rest -> ((), state{stateFrames = Map.insert name binding current : rest})

bindImportedMethod :: Text -> Scheme -> Checker ()
bindImportedMethod name scheme = do
  bindName name scheme
  Checker $ \state ->
    ((), state{stateImportedMethods = Set.insert name (stateImportedMethods state)})

{-| Whether a qualified key names a method: one an imported module's impl
    provided, or one this module's impls or trait members declared. A
    built-in type's key is its bare name, so `Option.map` is also where a
    module imported as `Option` keeps its `map` function; only this table tells
    the two apart. -}
isMethodKey :: Text -> Checker Bool
isMethodKey key =
  Checker $ \state ->
    ( Set.member key (stateImportedMethods state)
        || Set.member key (stateDeclaredMethodKeys state)
    , state
    )

isImportedMethod :: Text -> Checker Bool
isImportedMethod name =
  Checker $ \state -> (Set.member name (stateImportedMethods state), state)

lookupName :: Text -> Checker (Maybe Scheme)
lookupName name = fmap schemeOf <$> lookupBinding name

lookupBinding :: Text -> Checker (Maybe NameBinding)
lookupBinding name = Checker $ \state -> (searchName name (stateFrames state), state)

{-| The final frame holds shared module signatures, not lexical locals. -}
lookupLocalName :: Text -> Checker (Maybe Scheme)
lookupLocalName name = Checker $ \state -> (schemeOf <$> searchLocal (stateFrames state), state)
 where
  searchLocal (current : rest@(_ : _)) = case Map.lookup name current of
    Just found -> Just found
    Nothing -> searchLocal rest
  searchLocal _ = Nothing

searchName :: Text -> [Map Text NameBinding] -> Maybe NameBinding
searchName name frames = case frames of
  [] -> Nothing
  current : rest -> case Map.lookup name current of
    Just found -> Just found
    Nothing -> searchName name rest

{-| Whether any name is bound beneath this qualifier.

    A module alias has no type of its own, so the only way to tell
    `Std.Text.thing` — a member that does not exist — from `value.thing` on an
    unresolved value is to ask whether anything at all is bound under the
    qualifier. If something is, the qualifier names a module and the member is
    the mistake. -}
qualifiesSomething :: Text -> Checker Bool
qualifiesSomething qualifier =
  Checker $ \state -> (any covered (stateFrames state), state)
 where
  prefix = qualifier <> "."
  {-| A frame's keys are ordered, so every name under the qualifier sits
      together, starting at the first key not below the prefix. -}
  covered frame = case Map.lookupGE prefix frame of
    Just (key, _) -> Text.isPrefixOf prefix key
    Nothing -> False

{-| Run an action as the body of a closure, remembering how deep the name
    frames were when it began. -}
insideClosure :: Checker a -> Checker a
insideClosure action = do
  push
  value <- action
  pop
  pure value
 where
  push =
    Checker $ \state ->
      ((), state{stateClosureDepths = length (stateFrames state) : stateClosureDepths state})
  pop =
    Checker $ \state -> case stateClosureDepths state of
      _ : rest -> ((), state{stateClosureDepths = rest})
      [] -> ((), state)

{-| Whether this name was declared outside the closure now being checked.

    Frames are innermost first, so the frames belonging to everything outside
    the closure are the last ones — as many as there were when it began. A name
    found among those was captured rather than declared here. -}
capturedFromOutside :: Text -> Checker Bool
capturedFromOutside name = Checker $ \state ->
  case stateClosureDepths state of
    [] -> (False, state)
    depth : _ ->
      let frames = stateFrames state
          found = [index | (index, frame) <- zip [0 ..] frames, Map.member name frame]
       in case found of
            [] -> (False, state)
            index : _ -> (index >= length frames - depth, state)

{-| Run an action in a fresh name frame; the frame is discarded on exit. -}
inTypeScope :: Checker a -> Checker ()
inTypeScope action = () <$ inTypeScopeWith action

{-| A scope that answers with what its action produced.

    A function literal needs this: its type is computed inside the scope its
    parameters live in, and discarding the answer would mean recomputing it
    outside where the parameters are gone. -}
inTypeScopeWith :: Checker a -> Checker a
inTypeScopeWith action = do
  push
  value <- action
  pop
  pure value
 where
  push = Checker $ \state -> ((), state{stateFrames = Map.empty : stateFrames state})
  pop =
    Checker $ \state -> case stateFrames state of
      _ : rest@(_ : _) -> ((), state{stateFrames = rest})
      _ -> ((), state)

withDeclared :: DeclaredTypes -> Checker ()
withDeclared declared = Checker $ \state -> ((), state{stateDeclared = declared})

lookupField :: NominalId -> Checker (Maybe [(Text, Type)])
lookupField name =
  Checker $ \state -> (Map.lookup name (declaredFields (stateDeclared state)), state)

{-| The declaration a bare type name resolves to in the module being checked. -}
lookupDeclaredName :: Text -> Checker (Maybe NominalId)
lookupDeclaredName name =
  Checker $ \state -> (Map.lookup name (declaredNames (stateDeclared state)), state)

{-| Every recorded expression type with inference settled, by span; a later
    recording of a span replaces an earlier one. -}
finalExpressionTypes :: Checker (Map.Map Span Type)
finalExpressionTypes =
  Checker $ \state ->
    ( Map.fromList
        [(at, resolveFinal (stateSubstitution state) value) | (at, value) <- reverse (stateTypes state)]
    , state
    )

{-| Every recorded instantiation with inference settled, in checking order. -}
finalInstantiations :: Checker [(Span, [Type])]
finalInstantiations =
  Checker $ \state ->
    ( [(at, map (resolveFinal (stateSubstitution state)) chosen) | (at, chosen) <- reverse (stateInstantiationsRev state)]
    , state
    )

{-| The generic parameters a nominal declaration introduced, so a structural
    walk can substitute a use's arguments into its declared components. -}
lookupTypeParams :: NominalId -> Checker (Maybe [Text])
lookupTypeParams owner =
  Checker $ \state -> (Map.lookup owner (declaredParams (stateDeclared state)), state)

{-| Every variant a sum declares, in declaration order. Exhaustiveness reads it
    to know what a match must still cover. -}
lookupOwnerVariants :: NominalId -> Checker (Maybe [Text])
lookupOwnerVariants owner =
  Checker $ \state -> (Map.lookup owner (declaredOwners (stateDeclared state)), state)

lookupVariant :: Text -> Checker (Maybe (NominalId, [Text], [Type]))
lookupVariant name =
  Checker $ \state -> (Map.lookup name (declaredVariants (stateDeclared state)), state)

{-| A variant of one named type.

    Asked when the type is already known, which is the case wherever the
    constructor was reached through a name that was in scope. Two modules
    declaring a variant of the same name are then two different questions with
    two different answers rather than one question whose answer depends on load
    order. -}
lookupVariantIn :: NominalId -> Text -> Checker (Maybe (NominalId, [Text], [Type]))
lookupVariantIn owner name =
  Checker $ \state ->
    (Map.lookup (owner, name) (declaredOwnedVariants (stateDeclared state)), state)

{-| The names a variant declared for its payload, when it declared any.

    A variant written `Circle{ r: Int }` carries the same positional payload a
    variant written `Circle(Int)` does; the names are how a construction and a
    pattern may say which element they mean. A variant with no names is absent
    here rather than present and empty, because writing `Circle{}` for a
    positional variant is a different mistake from leaving a field out. -}
lookupVariantFields :: NominalId -> Text -> Checker (Maybe [Text])
lookupVariantFields owner name =
  Checker $ \state -> (Map.lookup (owner, name) (declaredVariantFields (stateDeclared state)), state)

{-| Record the type an expression was given, so tooling can report it. -}
recordExpression :: Span -> Type -> Checker ()
recordExpression spanValue typeValue =
  Checker $ \state ->
    ((), state{stateTypes = (keyOf spanValue, typeValue) : stateTypes state})

{-| Read the type recorded for an expression while inference is still live.
    Deferred collection checks use the original type variable here, then
    `zonk` it after the surrounding expression has supplied its context. -}
lookupRecordedExpression :: Span -> Checker (Maybe Type)
lookupRecordedExpression spanValue =
  Checker $ \state -> (lookup (keyOf spanValue) (stateTypes state), state)

keyOf :: Span -> SpanKey
keyOf = id

setWritableNames :: Set SpanKey -> Checker ()
setWritableNames names = Checker $ \state -> ((), state{stateWritableNames = names})

{-| Whether the name used at this span reaches a binding declared with `var`. -}
isWritableName :: Span -> Checker Bool
isWritableName spanValue =
  Checker $ \state -> (Set.member (keyOf spanValue) (stateWritableNames state), state)

admitLentArgument :: Span -> Checker ()
admitLentArgument spanValue =
  Checker $ \state ->
    ((), state{stateLentArguments = Set.insert (keyOf spanValue) (stateLentArguments state)})

isLentArgument :: Span -> Checker Bool
isLentArgument spanValue =
  Checker $ \state -> (Set.member (keyOf spanValue) (stateLentArguments state), state)

isMutableField :: NominalId -> Text -> Checker Bool
isMutableField owner field =
  Checker $ \state ->
    (Set.member (owner, field) (declaredMutableFields (stateDeclared state)), state)

recordUnwrittenParameter :: Span -> Type -> Checker ()
recordUnwrittenParameter spanValue typeValue =
  Checker $ \state ->
    ((), state{stateUnwrittenParameters = (spanValue, typeValue) : stateUnwrittenParameters state})

takeUnwrittenParameters :: Checker [(Span, Type)]
takeUnwrittenParameters =
  Checker $ \state -> (reverse (stateUnwrittenParameters state), state{stateUnwrittenParameters = []})

{-| Record that a type must implement a trait. Obligations are proved after the
    body is checked, when inference has solved what the argument types are. -}
addObligation :: Span -> Type -> Type -> Checker ()
addObligation = queueObligation CallBound

addDynamicObligation :: Span -> Type -> NominalId -> Checker ()
addDynamicObligation at target owner = queueObligation DynamicWidening at target (NominalType owner [])

queueObligation :: ObligationKind -> Span -> Type -> Type -> Checker ()
queueObligation kind spanValue typeValue traitText =
  Checker $ \state ->
    ((), state{stateObligations = TraitObligation kind spanValue typeValue traitText : stateObligations state})

{-| Queue a read, answering the type its use is given meanwhile. A member read
    inside an unsafe region counts as using it, because whether it needs the
    region is not known when the region ends. -}
addWait :: WaitKind -> Span -> Type -> Checker Type
addWait kind spanValue receiver = do
  result <- freshVariable
  case kind of
    MemberWait _ _ -> useUnsafeRegion
    _ -> pure ()
  Checker $ \state ->
    (result, state{stateWaits = TypeWait kind spanValue receiver result (scopeOf state) : stateWaits state})

keepOperand :: OperandUse -> Checker ()
keepOperand use = Checker $ \state -> ((), state{stateOperandsRev = use : stateOperandsRev state})

takeOperands :: Checker [OperandUse]
takeOperands = Checker $ \state -> (reverse (stateOperandsRev state), state{stateOperandsRev = []})

requeueWait :: TypeWait -> Checker ()
requeueWait wait = Checker $ \state -> ((), state{stateWaits = wait : stateWaits state})

takeWaits :: Checker [TypeWait]
takeWaits = Checker $ \state -> (reverse (stateWaits state), state{stateWaits = []})

{-| Run an action on each queued read, with the ones after it kept in sight. -}
forWaits :: (TypeWait -> Checker a) -> [TypeWait] -> Checker [a]
forWaits action waits = case waits of
  [] -> pure []
  wait : behind -> do
    Checker $ \state -> ((), state{stateWaitsBehind = behind})
    result <- action wait
    (result :) <$> forWaits action behind

{-| Run a check where a read was written. -}
inScopeOf :: TypeWait -> Checker a -> Checker a
inScopeOf wait action = do
  current <- Checker $ \state -> (scopeOf state, within (waitScope wait) state)
  result <- action
  Checker $ \state -> (result, within current state)
 where
  within scope state = state
    { stateFrames = scopeFrames scope
    , stateClosureDepths = scopeClosureDepths scope
    , stateUnsafeFrames = scopeRegions scope
    }

scopeOf :: CheckerState -> WaitScope
scopeOf state = WaitScope (stateFrames state) (stateClosureDepths state) (stateUnsafeFrames state)

withInputHints :: [(Type, Type)] -> Checker a -> Checker a
withInputHints hints action = do
  outer <- Checker $ \state -> (stateInputHints state, state{stateInputHints = hints <> stateInputHints state})
  result <- action
  Checker $ \state -> (result, state{stateInputHints = outer})

inputHints :: Checker [(Type, Type)]
inputHints = Checker $ \state -> (stateInputHints state, state)

{-| Whether this module already has an error. -}
hasErrorReport :: Checker Bool
hasErrorReport = Checker $ \state -> (any ((== Error) . diagnosticSeverity) (stateDiagnosticsRev state), state)

takeObligations :: Checker [TraitObligation]
takeObligations =
  Checker $ \state -> (reverse (stateObligations state), state{stateObligations = []})

{-| Keep enclosing obligations pending while a nested rigid scope checks and
    discharges its own. Remaining obligations retain their original order. -}
withLocalObligations :: Checker a -> Checker a
withLocalObligations (Checker action) = Checker $ \state ->
  let (result, next) = action state{stateObligations = []}
   in (result, next{stateObligations = stateObligations next <> stateObligations state})

{-| The bounds the enclosing declaration's own parameters carry, which is how a
    generic body may call another generic that demands the same trait. Bounds
    from the parameter list and the `where` clause are merged with `(<>`) so a
    parameter that carries bounds in both places keeps all of them rather than
    the last entry overwriting the first. -}
withRigidBounds :: [(Text, [Type])] -> Checker a -> Checker a
withRigidBounds bounds action = do
  previous <- currentRigidBounds
  setRigidBounds (Map.fromListWith (<>) bounds)
  result <- action
  setRigidBounds previous
  pure result

withAdditionalRigidBounds :: [(Text, [Type])] -> Checker a -> Checker a
withAdditionalRigidBounds bounds action = do
  previous <- currentRigidBounds
  setRigidBounds (Map.unionWith (<>) previous (Map.fromListWith (<>) bounds))
  result <- action
  setRigidBounds previous
  pure result

currentRigidBounds :: Checker (Map Text [Type])
currentRigidBounds = Checker $ \state -> (stateRigidBounds state, state)

setRigidBounds :: Map Text [Type] -> Checker ()
setRigidBounds bounds = Checker $ \state -> ((), state{stateRigidBounds = bounds})

{-| The traits a rigid parameter was declared to satisfy. A method call on it
    is answered by those traits, which is what a bound is for. -}
rigidBoundsOf :: Text -> Checker [Type]
rigidBoundsOf name =
  Checker $ \state -> (maybe [] id (Map.lookup name (stateRigidBounds state)), state)

rigidSatisfies :: Text -> NominalId -> Checker Bool
rigidSatisfies name traitText =
  Checker $ \state ->
    (maybe False (any owns) (Map.lookup name (stateRigidBounds state)), state)
 where
  owns (NominalType owner _) = owner == traitText
  owns _ = False

{-| Which trait supplied a method binding. Two traits providing the same member
    for one type is an ambiguity the reader must resolve, and this is what lets
    the second binding notice the first. -}
setProviderNames :: Map Text NominalId -> Checker ()
setProviderNames names = Checker $ \state ->
  ((), state{stateVisibleProviderNames = names,
    stateProviderNames = Map.fromListWith prefer [(owner, name) | (name, owner) <- Map.toList names]})
 where
  prefer left right
    | (Text.length left, left) <= (Text.length right, right) = left
    | otherwise = right

lookupProviderName :: Text -> Checker (Maybe NominalId)
lookupProviderName name = Checker $ \state ->
  (Map.lookup name (stateVisibleProviderNames state), state)

providerSpelling :: NominalId -> Checker Text
providerSpelling owner = Checker $ \state ->
  (Map.findWithDefault (nominalName owner) owner (stateProviderNames state), state)

recordMethodProvider :: Text -> NominalId -> Checker ()
recordMethodProvider key traitIdentity =
  Checker $ \state ->
    ((), state{stateMethodProviders = Map.insert key traitIdentity (stateMethodProviders state)})

methodProvider :: Text -> Checker (Maybe NominalId)
methodProvider key =
  Checker $ \state -> (Map.lookup key (stateMethodProviders state), state)

{-| @Type.Env.UnsafeFrame — one unsafe region and what it has actually used.

    Granting a capability nothing needs is worth reporting, so a frame records
    both what it offered and what the region reached for. -}
data UnsafeFrame = UnsafeFrame
  { frameGranted :: ![Capability]
  , frameUsed :: ![Capability]
  }
  deriving stock (Eq, Show)

{-| @Type.Env.LoopFrame — one enclosing loop, as `break` sees it.

    `frameResult` is the type the loop produces, which every `break` that
    leaves it must agree on. `frameCarries` says whether a value may be carried
    at all: `loop` produces what its breaks carry, while `while` and `for` can
    finish without reaching a `break` and so have nothing to produce. -}
data LoopFrame = LoopFrame
  { frameLabel :: !(Maybe Text)
  , frameResult :: !Type
  , frameCarries :: !Bool
  , frameBroken :: !Bool
  }
  deriving stock (Eq, Show)

{-| Enter a loop, and leave it reporting whether anything broke out of it. -}
enterLoop :: Maybe Text -> Type -> Bool -> Checker ()
enterLoop label result carries =
  Checker $ \state ->
    ( ()
    , state
        { stateLoopFrames =
            LoopFrame{frameLabel = label, frameResult = result, frameCarries = carries, frameBroken = False}
              : stateLoopFrames state
        }
    )

leaveLoop :: Checker Bool
leaveLoop =
  Checker $ \state -> case stateLoopFrames state of
    [] -> (False, state)
    frame : rest -> (frameBroken frame, state{stateLoopFrames = rest})

{-| The loop a `break` or `continue` acts on: the one its label names, or the
    innermost when it names none. -}
loopTarget :: Maybe Text -> Checker (Maybe LoopFrame)
loopTarget label =
  Checker $ \state -> (pick (stateLoopFrames state), state)
 where
  pick frames = case label of
    Nothing -> case frames of
      [] -> Nothing
      frame : _ -> Just frame
    Just name -> case filter ((== Just name) . frameLabel) frames of
      [] -> Nothing
      frame : _ -> Just frame

{-| Record that some `break` left the loop a label names, so a `loop` whose
    body never breaks can be told apart from one that does. -}
markLoopBroken :: Maybe Text -> Checker ()
markLoopBroken label =
  Checker $ \state -> ((), state{stateLoopFrames = map mark (stateLoopFrames state)})
 where
  mark frame
    | matches frame = frame{frameBroken = True}
    | otherwise = frame
  matches frame = case label of
    Nothing -> True
    Just name -> frameLabel frame == Just name

{-| Type-check an action as though no loop encloses it.

    A function body written inside a loop is not inside it: the closure may
    outlive the loop entirely, so a `break` in one leaves nothing. -}
withoutLoops :: Checker a -> Checker a
withoutLoops action = do
  saved <- Checker $ \state -> (stateLoopFrames state, state{stateLoopFrames = []})
  result <- action
  Checker $ \state -> ((), state{stateLoopFrames = saved})
  pure result

{-| Enter an unsafe region. An empty grant list is the blanket form and offers
    every capability; naming some offers exactly those. -}
enterUnsafe :: [Capability] -> Checker ()
enterUnsafe granted =
  Checker $ \state ->
    ( ()
    , state
        { stateUnsafeFrames =
            UnsafeFrame{frameGranted = granted, frameUsed = []} : stateUnsafeFrames state
        }
    )

{-| Leave the innermost unsafe region, reporting what it granted and used. -}
leaveUnsafe :: Checker (Maybe UnsafeFrame)
leaveUnsafe =
  Checker $ \state -> case stateUnsafeFrames state of
    [] -> (Nothing, state)
    frame : rest -> (Just frame, state{stateUnsafeFrames = rest})

{-| Whether any enclosing region grants the capability, marking it used in the
    innermost region that offers it. -}
useCapability :: Capability -> Checker Bool
useCapability capability =
  Checker $ \state ->
    let (found, frames) = markFirst (stateUnsafeFrames state)
     in (found, state{stateUnsafeFrames = frames})
 where
  markFirst frames = case frames of
    [] -> (False, [])
    frame : rest
      | grants frame ->
          (True, frame{frameUsed = capability : frameUsed frame} : rest)
      | otherwise ->
          let (found, marked) = markFirst rest in (found, frame : marked)
  grants frame = null (frameGranted frame) || capability `elem` frameGranted frame

{-| Whether any unsafe region is open at all, which is what a blanket unsafe
    function requires of its caller. -}
insideUnsafe :: Checker Bool
insideUnsafe = Checker $ \state -> (not (null (stateUnsafeFrames state)), state)

{-| Mark the innermost region as exercised, which is what a blanket unsafe call
    does: it uses the region without naming a capability. A blanket region
    grants everything, so everything counts as used. -}
useUnsafeRegion :: Checker ()
useUnsafeRegion =
  Checker $ \state -> case stateUnsafeFrames state of
    [] -> ((), state)
    frame : rest ->
      let exercised
            | null (frameGranted frame) = [minBound .. maxBound]
            | otherwise = frameGranted frame
       in ((), state{stateUnsafeFrames = frame{frameUsed = exercised <> frameUsed frame} : rest})

{-| Which functions may run at compile time. A compile-time body may call only
    these, which is what makes the guarantee transitive rather than a promise
    each function makes about itself. -}
{-| Record a declared function and whether it may run at compile time. -}
recordComptimeFunction :: Text -> Bool -> Checker ()
recordComptimeFunction name folds =
  Checker $ \state ->
    ((), state{stateComptimeFunctions = Map.insert name folds (stateComptimeFunctions state)})

{-| What is known about calling this name from a compile-time body.

    `Nothing` means nothing is known, which is the answer for a parameter or a
    local and is not the same as "no". -}
isComptimeFunction :: Text -> Checker (Maybe Bool)
isComptimeFunction name =
  Checker $ \state -> (Map.lookup name (stateComptimeFunctions state), state)

{-| Run an action while checking a compile-time body, restoring the previous
    setting on exit so a nested ordinary declaration is unaffected. -}
withComptime :: Bool -> Checker a -> Checker ()
withComptime inside action = do
  previous <- inComptime
  setComptime inside
  _ <- action
  setComptime previous

inComptime :: Checker Bool
inComptime = Checker $ \state -> (stateInComptime state, state)

{-| Run an action while checking a derive definition, restoring the previous
    setting on exit so a nested ordinary declaration is unaffected. A
    compile-time loop met inside checks rigidly under its `where` bounds;
    anywhere else it is refused because instantiation has not run. -}
withDeriveChecking :: Bool -> Checker a -> Checker ()
withDeriveChecking inside action = do
  previous <- inDeriveChecking
  setDeriveChecking inside
  _ <- action
  setDeriveChecking previous

inDeriveChecking :: Checker Bool
inDeriveChecking = Checker $ \state -> (stateInDeriveChecking state, state)

setDeriveChecking :: Bool -> Checker ()
setDeriveChecking inside = Checker $ \state -> ((), state{stateInDeriveChecking = inside})

setComptime :: Bool -> Checker ()
setComptime inside = Checker $ \state -> ((), state{stateInComptime = inside})

recordUnsafeFunction :: Text -> [Capability] -> Checker ()
recordUnsafeFunction name capabilities =
  Checker $ \state ->
    ((), state{stateUnsafeFunctions = Map.insert name capabilities (stateUnsafeFunctions state)})

unsafeFunctionCapabilities :: Text -> Checker (Maybe [Capability])
unsafeFunctionCapabilities name =
  Checker $ \state -> (Map.lookup name (stateUnsafeFunctions state), state)

{-| Give a second name for a function the restrictions the first one carries.

    A name reached through its module is the same function as the name reached
    directly, and what it is allowed to do cannot depend on how it was spelled.
    Without this, an unsafe function stopped being unsafe the moment it was
    imported, and a compile-time one stopped being compile-time — the boundary
    held inside a module and dissolved at its edge, which is the edge that
    matters. -}
inheritRestrictions :: Text -> Text -> Checker ()
inheritRestrictions from to =
  Checker $ \state ->
    let carried = case Map.lookup from (stateUnsafeFunctions state) of
          Just capabilities -> Map.insert to capabilities (stateUnsafeFunctions state)
          Nothing -> stateUnsafeFunctions state
        folded = case Map.lookup from (stateComptimeFunctions state) of
          Just known -> Map.insert to known (stateComptimeFunctions state)
          Nothing -> stateComptimeFunctions state
     in ((), state{stateUnsafeFunctions = carried, stateComptimeFunctions = folded})

{-| Run an action that binds a name, then give the name back what it meant
    before: its scheme in the current frame, or its absence, and its
    restrictions. An imported value is declared under its bare name only long
    enough to publish it under its qualifier; without the restore that bare
    binding outlived the import and replaced a prelude value of the same name. -}
preservingName :: Text -> Checker a -> Checker a
preservingName name action = do
  saved <- Checker $ \state ->
    ( ( case stateFrames state of
          current : _ -> Map.lookup name current
          [] -> Nothing
      , Map.lookup name (stateUnsafeFunctions state)
      , Map.lookup name (stateComptimeFunctions state)
      )
    , state
    )
  result <- action
  Checker $ \state ->
    let (scheme, capabilities, folds) = saved
        frames = case stateFrames state of
          current : rest -> Map.alter (const scheme) name current : rest
          [] -> []
     in ( ()
        , state
            { stateFrames = frames
            , stateUnsafeFunctions = Map.alter (const capabilities) name (stateUnsafeFunctions state)
            , stateComptimeFunctions = Map.alter (const folds) name (stateComptimeFunctions state)
            }
        )
  pure result

{-| Whether this span has already carried a diagnostic of its own.

    A signature is formed twice — once when the module declares it, once when
    the body is checked against it — and a mistake written in a signature is
    one mistake however many times the checker walks it.

    Keyed by code as well as span, so suppressing a repeat of one diagnostic
    never hides a different one that happens to point at the same text. -}
reportedAt :: Span -> Text -> Checker Bool
reportedAt spanValue code =
  Checker $ \state ->
    let key = (spanValue, code)
        seen = Set.member key (stateReportedSpans state)
     in (seen, state{stateReportedSpans = Set.insert key (stateReportedSpans state)})

{-| Record that two traits provide the same member for one type. Declaring both
    is legal; only an unqualified call has to choose, so the ambiguity is stored
    here and reported where it is used. -}
markAmbiguousMethod :: Text -> [NominalId] -> Checker ()
markAmbiguousMethod key providers =
  Checker $ \state ->
    ( ()
    , state
        { stateAmbiguousMethods =
            Map.insertWith union' key providers (stateAmbiguousMethods state)
        }
    )
 where
  union' new existing = existing <> filter (`notElem` existing) new

ambiguousProviders :: Text -> Checker [NominalId]
ambiguousProviders key =
  Checker $ \state -> (Map.findWithDefault [] key (stateAmbiguousMethods state), state)

lookupImplementations :: NominalId -> NominalId -> Checker [ImplementationRule]
lookupImplementations owner trait =
  Checker $ \state ->
    ( Map.findWithDefault [] (owner, trait) (declaredImpls (stateDeclared state))
    , state
    )

report :: Text -> Span -> Text -> Maybe Text -> Checker ()
report = emitWith Error

{-| A warning does not gate compilation; it is how a rule that is advisory
    rather than prohibitive reaches the reader. -}
warn :: Text -> Span -> Text -> Maybe Text -> Checker ()
warn = emitWith Warning

emitWith :: Severity -> Text -> Span -> Text -> Maybe Text -> Checker ()
emitWith severity code spanValue message help =
  case build severity code spanValue message help of
    Nothing -> pure ()
    Just value ->
      Checker $ \state ->
        ((), state{stateDiagnosticsRev = value : stateDiagnosticsRev state})

build :: Severity -> Text -> Span -> Text -> Maybe Text -> Maybe Diagnostic
build severity code spanValue message help = do
  validCode <- mkDiagnosticCode code
  value <- diagnostic validCode severity spanValue message
  pure (maybe value (`withHelp` value) help)

{-| Record expressions whose value is the enclosing function's result. -}
markResultSpans :: [Span] -> Checker ()
markResultSpans spans = Checker $ \state ->
  ((), state {stateResultSpans = foldr Set.insert (stateResultSpans state) spans})

{-| Whether an expression's value is the enclosing function's result. -}
isResultSpan :: Span -> Checker Bool
isResultSpan spanValue = Checker $ \state -> (Set.member spanValue (stateResultSpans state), state)

{-| Note that the receiver at this span called a declared method, and whether
    that method takes `self` by value. -}
recordMethodReceiver :: Span -> Bool -> Checker ()
recordMethodReceiver spanValue byValue = Checker $ \state ->
  ((), state {stateMethodReceivers = Map.insert spanValue byValue (stateMethodReceivers state)})

recordMoves :: (Set Span, Set Span) -> Checker ()
recordMoves (moved, owned) = Checker $ \state ->
  ((), state {stateMoves = Set.union moved (stateMoves state), stateOwned = Set.union owned (stateOwned state)})

methodReceivers :: Checker (Map.Map Span Bool)
methodReceivers = Checker $ \state -> (stateMethodReceivers state, state)
