{-| @Pudu.Compiler.Lower.State — program context, lexical scopes and typed refusals. -}
module Pudu.Compiler.Lower.State
  ( CallableTemplate (..), CallableSource (..), callableTemplateLayout
  , CoreSignature (..), ForeignTarget (..), Head (..), Instance (..), LowerContext (..), LowerState (..), LoopFrame (..), ModuleScope (..)
  , MutableSite (MutableParameterSite, MutableReceiverSite), mutableSite, bindMutable, observeMutableLayout
  , emptyContext, startFunction, refuse, refused, halt, lookupLocal, bindLocal, intType
  , resolveFunction, lookupConstant, constantOwner, lookupForeign, lookupQualifiedForeign, lookupCallback, lookupCallbackGroup, lookupDelegate, lookupInitializer, inModule, withTypeBindings, isModuleQualifier
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import Pudu.Compiler.Lower.Types (LowerTypes, emptyTypes, typeBindings, withBindings)
import Pudu.Core
import Pudu.Diagnostic (Diagnostic)
import Pudu.Diagnostic.Native (nativeRefusal)
import Pudu.Frontend.Syntax (Expression, Function, Located)
import Pudu.Type.Value (Scheme, Type)
import Pudu.IntegerLiteral (IntegerKind (..))
import Pudu.Eval.Frozen (Frozen)
import Pudu.Foreign.Crossing (ObjectiveCMethod)
import Pudu.Foreign.Extent (ForeignBound)
import Pudu.Source (Span)

{-| @Compiler.Lower.Context — program-global lowering state: the entry name,
    the top-level function table in declaration order, the signature memo, the
    reachability worklist, the visited set, the refusals collected so far, and
    the functions collected so far. -}
data LowerContext = LowerContext
  { contextTypes :: !LowerTypes
  , contextEntry :: !Text
  {-| Every module's functions by canonical name (`Module.function`), each
      beside the module it belongs to. -}
  , contextTable :: [(Text, (Text, Located Function))]
  , contextModules :: !(Map Text ModuleScope)
  {-| Bodies lowered under a key of their own rather than a module's
      function name: implementation members and trait defaults copied for
      the type they serve. -}
  , contextInstances :: !(Map Text Instance)
  {-| `(owner key, member)` to the instance a method call on that owner runs. -}
  , contextMethods :: !(Map (Text, Text) Text)
  {-| `(trait, owner key, member)` for `Trait.member(value)`; the trait by the
      name it was written under, as the evaluator files it. -}
  , contextTraitMethods :: !(Map (Text, Text, Text) Text)
  {-| `(trait, owner key)` to the implementation head that provides the
      trait for the owner. -}
  , contextHeads :: !(Map (Text, Text) Head)
  {-| The module whose function is being lowered; names resolve in it. -}
  , contextModule :: !Text
  , contextSignatures :: !(Map Text (Maybe CoreSignature))
  , contextRuntimeResults :: !(Map Text (Set CoreType))
  , contextObservedResults :: !(Map Text (Set CoreType))
  , contextTaskFailures :: !(Map CoreType (Set CoreType))
  , contextObservedTaskFailures :: !(Map CoreType (Set CoreType))
  , contextMutableLayouts :: !(Map MutableSite (Set CoreType))
  , contextObservedMutableLayouts :: !(Map MutableSite (Set CoreType))
  , contextQueue :: ![Text]
  , contextVisited :: !(Set Text)
  , contextRefusals :: ![Diagnostic]
  , contextFunctions :: ![CoreFunction]
  {-| Lifted lambdas and function-value forwarders made so far. -}
  , contextClosures :: !(Map Text CoreClosureInfo)
  {-| The drop glue functions made so far, by key. -}
  , contextDrops :: !(Set Text)
  {-| Each function's owned locals with the glue that drops them, in the
      order they were bound, so a runtime stop drops what is still held. -}
  , contextOwnedLocals :: !(Map Text [(Int, Text)])
  , contextKnownCallables :: !(Map Text CallableTemplate)
  , contextObservedCallables :: !(Map Text CallableTemplate)
  , contextActiveCallables :: !(Set Text)
  , contextNeedsCallableReplay :: !Bool
  }

data CallableTemplate = CallableTemplate
  { callableTemplateType :: !CoreType
  , callableTemplateSource :: !CallableSource
  }

data CallableSource
  = NamedCallable !(Text, Located Function) !CoreSignature !(Maybe Instance)
  | LiftedCallable !LowerTypes !Text !Text !Span !Function !CoreType ![CoreType] ![CoreLocal]
  | MethodCallable !LowerTypes !Text !Span !(Located Expression) !Text !(Maybe CoreType) !CoreType !Type
  | IntrinsicCallable !Span !Text !CoreType
  | ConstructorCallable !Text !Text !CoreType

callableTemplateLayout :: CallableTemplate -> (CoreType, [CoreType])
callableTemplateLayout template =
  (callableTemplateType template, case callableTemplateSource template of
    NamedCallable{} -> []
    LiftedCallable _ _ _ _ _ _ _ captures -> map coreLocalType captures
    MethodCallable _ _ _ _ _ bound _ _ -> foldMap pure bound
    IntrinsicCallable{} -> []
    ConstructorCallable{} -> [])

{-| An implementation's head: its own parameters and their bounds, the type
    it is for, and the trait's arguments, all in those parameters. A
    parameter met only in a bound, as `S` in `Q: Sequence[S, A]`, is settled
    through the head that provides the bound. -}
data Head = Head
  { headTarget :: !Type
  , headArguments :: ![Type]
  , headBounds :: ![(Text, [Type])]
  }

{-| One body under its own key: the module its names resolve in, its
    declaration, the scheme checking gave it, and what each rigid parameter of
    that scheme stands for in this copy. -}
data Instance = Instance
  { instanceModule :: !Text
  , instanceFunction :: !(Located Function)
  , instanceScheme :: !Scheme
  , instanceBindings :: !(Map Text CoreType)
  {-| An inherited default of a generic owner: `Self` is the receiver's type,
      known only at the call. -}
  , instanceSelfAtCall :: !Bool
  {-| A default body's rigid names mapped into its implementation's scheme.
      Form these after the implementation's parameters settle, then overlay
      them for the body; same-spelling parameters may mean different types. -}
  , instanceDerived :: !(Map Text Type)
  }

{-| What one module's names mean: its checked facts, the functions it
    declares, the names it imports selectively, and the qualifiers it reaches
    other modules through. -}
data ModuleScope = ModuleScope
  { scopeTypes :: !LowerTypes
  , scopeFunctions :: !(Set Text)
  {-| The binders and statements whose value needs drop, by span. -}
  , scopeOwned :: !(Set Span)
  , scopeConstants :: !(Map Text (Maybe Frozen))
  {-| Each constant's written initializer, lowered where it is read when
      folding left no portable product. -}
  , scopeInitializers :: !(Map Text (Located Expression))
  {-| A selectively imported name and the module it comes from. -}
  , scopeSelected :: !(Map Text Text)
  {-| A qualifier (an alias, or the module path's last segment) and its module. -}
  , scopeQualifiers :: !(Map Text Text)
  {-| Each foreign function the module declares and what it calls. -}
  , scopeForeign :: !(Map Text ForeignTarget)
  , scopeCallbacks :: !(Map Text CoreCallbackSignature)
  , scopeCallbackGroups :: !(Map Text (CoreCallbackSignature, [Text]))
  , scopeDelegates :: !(Map Text CoreDelegate)
  }

{-| The library, version and symbol a foreign declaration calls. -}
data ForeignTarget = ForeignTarget
  { targetLibrary :: !Text
  , targetVersion :: !(Maybe Text)
  , targetSymbol :: !Text
  , targetObjectiveC :: !(Maybe ObjectiveCMethod)
  , targetClaim :: !(Maybe CoreClaim)
  , targetReleases :: !Bool
  , targetSlotPositions :: ![Int]
  , targetSlotClaims :: ![Maybe CoreClaim]
  , targetCallbackSlots :: ![CoreCallbackSlot]
  , targetCanReenter :: !Bool
  , targetLoans :: ![(Int, Bool)]
  , targetNullableLoans :: ![Int]
  , targetBounds :: ![ForeignBound]
  , targetReturnedRun :: !(Maybe (Int, CoreType))
  }

{-| @Compiler.Lower.State — one function's lowering state on top of the
    program context: local numbering, the scope stack, and the declared result
    type. The entry starts with no result and records its first explicit
    return; an empty outer block must not erase that return's type. -}
data LowerState = LowerState
  { lowerContext :: !LowerContext
  , lowerNextLocal :: !Int
  , lowerScopes :: ![[(Text, CoreLocal)]]
  , lowerMutableSites :: !(Map Int MutableSite)
  , lowerNextLoop :: !Int
  , lowerLoops :: ![LoopFrame]
  , lowerFunctionResult :: !(Maybe CoreType)
  , lowerFlexibleResult :: !Bool
  , lowerObservedReturns :: !(Set CoreType)
  {-| The entry's checked result, which only `?` reads: the entry's own
      result handling still starts from nothing, so a body ending in print's
      Result keeps refusing. -}
  , lowerDeclaredResult :: !(Maybe CoreType)
  {-| The key of the body being lowered, which names the lambdas written in it. -}
  , lowerCurrentKey :: !Text
  {-| The `&mut` parameters of the function being lowered, whose final values
      every way out returns beside its result. -}
  , lowerLoaned :: ![CoreLocal]
  {-| The task scopes open in the function being lowered, innermost first,
      each by how many loops were open around it. -}
  , lowerOpenScopes :: ![Int]
  {-| The locals of the function being lowered that own a value needing
      drop, by id; each is dropped where its scope ends unless it moved. -}
  , lowerOwned :: !(Set Int)
  {-| The type arguments written on the function call being lowered, read
      once by the admission of its callee. -}
  , lowerTypeArguments :: ![CoreType]
  }

data MutableSite
  = MutableBindingSite !Text !Span !Text
  | MutableParameterSite !Text !Int
  | MutableReceiverSite !Text
  deriving stock (Eq, Ord)

mutableSite :: LowerState -> Span -> Text -> MutableSite
mutableSite state at name = MutableBindingSite (lowerCurrentKey state) at name

bindMutable :: LowerState -> MutableSite -> Text -> CoreType -> (LowerState, CoreLocal)
bindMutable state site name kind =
  let (bound, local) = bindLocal state name kind
   in (bound{lowerMutableSites = Map.insert (coreLocalId local) site (lowerMutableSites bound)}, local)

observeMutableLayout :: LowerState -> CoreLocal -> CoreType -> LowerState
observeMutableLayout state local required = case Map.lookup (coreLocalId local) (lowerMutableSites state) of
  Just site | required /= coreLocalType local ->
    let context = lowerContext state
     in state{lowerContext = context{contextObservedMutableLayouts =
          Map.insertWith Set.union site (Set.singleton required) (contextObservedMutableLayouts context)}}
  _ -> state

{-| The checked loop result guides widening. Only an observed break supplies
    a result, so a divergent operand cannot make the loop return. -}
data LoopFrame = LoopFrame
  { loopIdentity :: !CoreLoopId
  , loopLabel :: !(Maybe Text)
  , loopExpectedBreakType :: !(Maybe CoreType)
  , loopBreakTypes :: !(Set CoreType)
  {-| How many scopes were open around the loop: a transfer to it drops what
      the scopes inside own. -}
  , loopScopeDepth :: !Int
  }

{-| @Compiler.Lower.Signature — a validated non-entry function: its parameter
    locals (numbered `0..n-1`), its declared result type, and the positions
    of the parameters written `&mut`. -}
data CoreSignature = CoreSignature
  { signatureParameters :: ![CoreParameter]
  , signatureResult :: !CoreType
  , signatureLoaned :: ![Int]
  }
  deriving stock (Eq, Show)

emptyContext
  :: Text -> Text -> Map Text ModuleScope -> [(Text, (Text, Located Function))]
  -> Map Text Instance -> Map (Text, Text) Text -> Map (Text, Text, Text) Text -> Map (Text, Text) Head -> LowerContext
emptyContext root entryName modules table instances methods traitMethods heads =
  LowerContext
    { contextTypes = maybe emptyTypes scopeTypes (Map.lookup root modules)
    , contextEntry = entryName
    , contextTable = table
    , contextModules = modules
    , contextInstances = instances
    , contextMethods = methods
    , contextTraitMethods = traitMethods
    , contextHeads = heads
    , contextModule = root
    , contextSignatures = Map.empty
    , contextRuntimeResults = Map.empty
    , contextObservedResults = Map.empty
    , contextTaskFailures = Map.empty
    , contextObservedTaskFailures = Map.empty
    , contextMutableLayouts = Map.empty
    , contextObservedMutableLayouts = Map.empty
    , contextKnownCallables = Map.empty
    , contextObservedCallables = Map.empty
    , contextActiveCallables = Set.empty
    , contextNeedsCallableReplay = False
    , contextQueue = []
    , contextVisited = Set.empty
    , contextRefusals = []
    , contextFunctions = []
    , contextClosures = Map.empty
    , contextDrops = Set.empty
    , contextOwnedLocals = Map.empty
    }

{-| Begin a function: a fresh scope stack with its parameters bound by name,
    local numbering continuing after them, and its declared result type. -}
startFunction :: LowerState -> [CoreParameter] -> Maybe CoreType -> LowerState
startFunction state parameters resultType =
  state
    { lowerNextLoop = 0
    , lowerLoops = []
    , lowerNextLocal = length parameters
    , lowerMutableSites = Map.empty
    , lowerScopes =
        [ [ (coreLocalName local, local)
          | parameter <- reverse parameters
          , let local = coreParameterLocal parameter
          ]
        ]
    , lowerFunctionResult = resultType
    , lowerFlexibleResult = False
    , lowerObservedReturns = Set.empty
    , lowerDeclaredResult = Nothing
    , lowerLoaned = []
    , lowerOpenScopes = []
    , lowerOwned = Set.empty
    , lowerTypeArguments = []
    }

refuse :: Span -> Text -> LowerState -> LowerState
refuse spanValue construct state =
  state
    { lowerContext =
        context
          { contextRefusals = nativeRefusal spanValue construct : contextRefusals context
          }
    }
  where
    context = lowerContext state

refused :: LowerState -> (LowerState, Maybe a)
refused state = (state, Nothing)

{-| Refuse one construct and stop lowering this subtree, keeping the refusals
    already collected. -}
halt :: Span -> Text -> LowerState -> (LowerState, Maybe a)
halt spanValue construct state = (refuse spanValue construct state, Nothing)

{-| The canonical function a written callee names in the current module, as
    the evaluator links it: the module's own function, a selectively imported
    one, or `Qualifier.name` through an import without a list. -}
resolveFunction :: LowerState -> [Text] -> Maybe Text
resolveFunction state segments = do
  let context = lowerContext state
      current = contextModule context
  scope <- Map.lookup current (contextModules context)
  target <- case segments of
    [name]
      | Set.member name (scopeFunctions scope) -> Just (current <> "." <> name)
      | otherwise -> (<> ("." <> name)) <$> Map.lookup name (scopeSelected scope)
    [qualifier, name] -> (<> ("." <> name)) <$> Map.lookup qualifier (scopeQualifiers scope)
    _ -> Nothing
  _ <- lookup target (contextTable context)
  pure target

{-| Nothing is a nonconstant; Just Nothing is a declared constant whose
    portable folded product was not supplied. Imported names never re-export. -}
lookupConstant :: LowerState -> [Text] -> Maybe (Maybe Frozen)
lookupConstant state segments = do
  (owner, name) <- constantOwner state segments
  target <- Map.lookup owner (contextModules (lowerContext state))
  Map.lookup name (scopeConstants target)

{-| A foreign function a bare name reaches: one the module declares, or one
    it imports selectively, unless a local shadows it. -}
lookupForeign :: LowerState -> Text -> Maybe ForeignTarget
lookupForeign state name = do
  let context = lowerContext state
  scope <- Map.lookup (contextModule context) (contextModules context)
  case (lookupLocal state name, Map.lookup name (scopeForeign scope)) of
    (Just _, _) -> Nothing
    (Nothing, Just target) -> Just target
    (Nothing, Nothing) -> do
      owner <- Map.lookup name (scopeSelected scope)
      Map.lookup owner (contextModules context) >>= Map.lookup name . scopeForeign

{-| A foreign function `Qualifier.name` reaches: one the qualifier's module
    declares, unless a local shadows the qualifier. -}
lookupQualifiedForeign :: LowerState -> Text -> Text -> Maybe ForeignTarget
lookupQualifiedForeign state qualifier name = do
  let context = lowerContext state
  Nothing <- Just (lookupLocal state qualifier)
  scope <- Map.lookup (contextModule context) (contextModules context)
  owner <- Map.lookup qualifier (scopeQualifiers scope)
  Map.lookup owner (contextModules context) >>= Map.lookup name . scopeForeign

lookupCallback :: LowerState -> [Text] -> Maybe CoreCallbackSignature
lookupCallback = lookupCallbackBinding scopeCallbacks

lookupCallbackGroup :: LowerState -> [Text] -> Maybe (CoreCallbackSignature, [Text])
lookupCallbackGroup = lookupCallbackBinding scopeCallbackGroups

lookupDelegate :: LowerState -> [Text] -> Maybe CoreDelegate
lookupDelegate = lookupCallbackBinding scopeDelegates

lookupCallbackBinding :: (ModuleScope -> Map Text a) -> LowerState -> [Text] -> Maybe a
lookupCallbackBinding bindings state segments = do
  let context = lowerContext state
      modules = contextModules context
  scope <- Map.lookup (contextModule context) modules
  case segments of
    [name] -> case lookupLocal state name of
      Just _ -> Nothing
      Nothing -> case Map.lookup name (bindings scope) of
        Just callback -> Just callback
        Nothing -> do
          owner <- Map.lookup name (scopeSelected scope)
          Map.lookup owner modules >>= Map.lookup name . bindings
    [qualifier, name] -> do
      Nothing <- Just (lookupLocal state qualifier)
      owner <- Map.lookup qualifier (scopeQualifiers scope)
      Map.lookup owner modules >>= Map.lookup name . bindings
    _ -> Nothing

{-| The module a constant belongs to and what it was written as. -}
lookupInitializer :: LowerState -> [Text] -> Maybe (Text, Located Expression)
lookupInitializer state segments = do
  (owner, name) <- constantOwner state segments
  target <- Map.lookup owner (contextModules (lowerContext state))
  (,) owner <$> Map.lookup name (scopeInitializers target)

constantOwner :: LowerState -> [Text] -> Maybe (Text, Text)
constantOwner state segments = do
  let context = lowerContext state
      current = contextModule context
  scope <- Map.lookup current (contextModules context)
  case segments of
    [name] | lookupLocal state name == Nothing ->
      if Map.member name (scopeConstants scope) then Just (current, name)
      else (\owner -> (owner, name)) <$> Map.lookup name (scopeSelected scope)
    [qualifier, name] | lookupLocal state qualifier == Nothing ->
      (\owner -> (owner, name)) <$> Map.lookup qualifier (scopeQualifiers scope)
    _ -> Nothing

{-| Whether a name is a module qualifier in the current module and not a local. -}
isModuleQualifier :: LowerState -> Text -> Bool
isModuleQualifier state name =
  lookupLocal state name == Nothing
    && maybe False (Map.member name . scopeQualifiers) (Map.lookup (contextModule context) (contextModules context))
 where
  context = lowerContext state

{-| Lower in another module: its facts and its names. The bindings of the
    body being lowered come along; a caller entering a callee's own copy sets
    that copy's bindings with `withTypeBindings`. -}
inModule :: Text -> LowerState -> LowerState
inModule name state = case Map.lookup name (contextModules context) of
  Just scope -> state{lowerContext = context
    { contextModule = name
    , contextTypes = withBindings (typeBindings (contextTypes context)) (scopeTypes scope) }}
  Nothing -> state
 where
  context = lowerContext state

withTypeBindings :: Map Text CoreType -> LowerState -> LowerState
withTypeBindings bindings state =
  state{lowerContext = context{contextTypes = withBindings bindings (contextTypes context)}}
 where
  context = lowerContext state

lookupLocal :: LowerState -> Text -> Maybe CoreLocal
lookupLocal state name =
  case [local | frame <- lowerScopes state, (bound, local) <- frame, bound == name] of
    found : _ -> Just found
    [] -> Nothing

bindLocal :: LowerState -> Text -> CoreType -> (LowerState, CoreLocal)
bindLocal state name coreType =
  let local =
        CoreLocal
          { coreLocalId = lowerNextLocal state
          , coreLocalName = name
          , coreLocalType = coreType
          }
   in ( state
          { lowerNextLocal = lowerNextLocal state + 1
          , lowerScopes = case lowerScopes state of
              frame : rest -> ((name, local) : frame) : rest
              [] -> [[(name, local)]]
          }
      , local
      )

intType :: CoreType
intType = CoreIntegerType PlatformSigned
