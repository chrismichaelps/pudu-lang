{-| @Compiler.Lower.Drop — drops owned values where native scopes end

    A local that owns a value needing drop is dropped where its scope ends,
    on every way out, unless a move left it empty. Dropping calls one glue
    function per type: the type's own `drop` with the value whole, then each
    part that needs drop, in declaration order. -}
module Pudu.Compiler.Lower.Drop
  ( ownedAt
  , adoptLocal
  , adoptLocals
  , adoptOwned
  , ownedLocals
  , ownedResultLocal
  , captureOwnedOperands
  , constructWithOwnedOperands
  , callWithOwnedOperands
  , dropValue
  , droppingBlock
  , closingScope
  , droppingAll
  , droppingLoop
  , needsDropType
  ) where

import qualified Data.Map.Strict as Map
import Data.List (mapAccumL)
import Data.Maybe (fromMaybe)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Core
import Pudu.Compiler.Lower.Generic (instantiationOf, specialize)
import Pudu.Compiler.Lower.Signature (ensureSignature)
import Pudu.Compiler.Lower.State
  ( CoreSignature (..), Instance (..), LowerContext (..), LowerState (..), LoopFrame (..), ModuleScope (..)
  , bindLocal, halt, inModule, startFunction, withTypeBindings )
import Pudu.Compiler.Lower.Types (LowerTypes, ownerKeyOf, recordFields, sumVariants, typeBindings)
import Pudu.Source (Span)
import Pudu.Type.Value (Scheme (..))

{-| Whether checking marked the binder or statement at this span as owning a
    value that needs drop. Spans restart in every module, so only the module
    whose function is being lowered can answer. -}
ownedAt :: LowerState -> Span -> Bool
ownedAt state at = case Map.lookup (contextModule context) (contextModules context) of
  Just scope -> Set.member at (scopeOwned scope)
  Nothing -> False
 where
  context = lowerContext state

{-| The owner local returned by a captured temporary expression. -}
ownedResultLocal :: LowerState -> CoreExpression -> Maybe CoreLocal
ownedResultLocal state value
  | ownedAt state (coreExpressionSpan value)
  , CoreBlockValue block <- coreExpressionShape value
  , Just result <- coreBlockResult block
  , CoreTakeLocal local <- coreExpressionShape result
  , Set.member (coreLocalId local) (lowerOwned state) = Just local
  | otherwise = Nothing

{-| Evaluate operands into held locals only when at least one operand owns a
    temporary. Owned temporary expressions already bound and adopted their
    holding local in the scope before later operands were lowered; unwrapping
    them keeps that local live across later operands so early exits (`?`,
    `return`, `break`, `continue`) in a later operand drop earlier owned
    operands in LIFO order. -}
captureOwnedOperands
  :: LowerState -> [CoreExpression]
  -> (LowerState, [CoreStatement], [CoreExpression], [(Int, CoreLocal)])
captureOwnedOperands state values
  | null ownerPositions = (state, [], values, [])
  | otherwise =
      let (held, entries) = mapAccumL capture state (zip [0 :: Int ..] values)
          declarations = concat [statements | (statements, _, _) <- entries]
          reads' = [operand | (_, operand, _) <- entries]
          owners = [(position, local) | (_, _, Just (position, local)) <- entries]
       in (held, declarations, reads', owners)
 where
  ownerPositions = [position | (position, value) <- zip [0 :: Int ..] values, Just _ <- [ownedResultLocal state value]]
  capture current (position, source) = case ownedResultLocal state source of
    Just local
      | CoreBlockValue block <- coreExpressionShape source ->
          ( current
          , ( coreBlockStatements block
            , CoreExpression (coreExpressionSpan source) (coreLocalType local) (CoreReadLocal local)
            , Just (position, local)
            )
          )
    _ ->
      let (next, local) = bindLocal current "" (coreExpressionType source)
       in ( next
          , ( [CoreStatement (coreExpressionSpan source) (CoreDeclare local source)]
            , CoreExpression (coreExpressionSpan source) (coreLocalType local) (CoreReadLocal local)
            , Nothing
            )
          )

releaseOwnedOperands :: Span -> [(Int, CoreLocal)] -> [CoreStatement]
releaseOwnedOperands at = map $ \(_, local) -> CoreStatement at (CoreRelease local)

{-| Construct a value while its captured operand owners remain live. The
    source locals are emptied only after the result has been stored. -}
constructWithOwnedOperands
  :: LowerState -> Span -> [CoreExpression]
  -> (LowerState -> [CoreExpression] -> (LowerState, Maybe (CoreExpression, CoreType)))
  -> (LowerState, Maybe (CoreExpression, CoreType))
constructWithOwnedOperands state at values build
  | null owners = build state values
  | otherwise = case outcome of
      Nothing -> (after, Nothing)
      Just (answer, CoreNeverType) ->
        ( after
        , Just ( CoreExpression at CoreNeverType
            (CoreBlockValue (CoreBlock (declarations <> [CoreStatement at (CoreEvaluate answer)]) Nothing))
          , CoreNeverType )
        )
      Just (answer, kind) ->
        let (held, result) = bindLocal after "" kind
            resultRead = CoreExpression at kind (CoreTakeLocal result)
            body = CoreBlock (declarations
              <> [CoreStatement at (CoreDeclare result answer)]
              <> releaseOwnedOperands at owners) (Just resultRead)
            value = CoreExpression at kind (CoreBlockValue body)
         in (held, Just (value, kind))
 where
  (captured, declarations, capturedReads, owners) = captureOwnedOperands state values
  (after, outcome) = build captured capturedReads

{-| Project and stage every call operand before disarming its source owner.
    The ordinary path stays allocation-free when no operand owns a value. -}
callWithOwnedOperands
  :: LowerState -> Span -> [CoreStatement] -> [(Int, CoreLocal)] -> [CoreExpression]
  -> ([CoreExpression] -> (CoreExpression, CoreType))
  -> (LowerState, CoreExpression, CoreType)
callWithOwnedOperands state at prefix owners values invoke
  | null owners =
      let (answer, kind) = invoke values
       in (state, answer, kind)
  | otherwise = case stage state 0 [] [] [] values of
      (after, staged, _, copiedOwners, Nothing) ->
        let body = CoreBlock (prefix <> staged <> releaseOwnedOperands at copiedOwners) Nothing
         in (after, CoreExpression at CoreNeverType (CoreBlockValue body), CoreNeverType)
      (after, staged, arguments, copiedOwners, Just ()) ->
        let (answer, kind) = invoke arguments
            body = CoreBlock (prefix <> staged <> releaseOwnedOperands at copiedOwners) (Just answer)
         in (after, CoreExpression at kind (CoreBlockValue body), kind)
 where
  ownerMap = Map.fromList owners
  stage current _ statements arguments copied [] =
    (current, reverse statements, reverse arguments, reverse copied, Just ())
  stage current position statements arguments copied (value : rest)
    | coreExpressionType value == CoreNeverType =
        ( current
        , reverse (CoreStatement (coreExpressionSpan value) (CoreEvaluate value) : statements)
        , reverse arguments
        , reverse copied
        , Nothing
        )
    | Just owner <- Map.lookup position ownerMap
    , CoreReadLocal readLocal <- coreExpressionShape value
    , readLocal == owner
    , coreExpressionType value == coreLocalType owner =
        let argument = CoreExpression (coreExpressionSpan value) (coreLocalType owner) (CoreTakeLocal owner)
         in stage current (position + 1) statements (argument : arguments) copied rest
    | otherwise =
        let (next, local) = bindLocal current "" (coreExpressionType value)
            declaration = CoreStatement (coreExpressionSpan value) (CoreDeclare local value)
            isOwner = Map.member position ownerMap
            held = if isOwner then adoptOwned (coreExpressionSpan value) local next else next
            argument = CoreExpression (coreExpressionSpan value) (coreLocalType local)
              (if isOwner then CoreTakeLocal local else CoreReadLocal local)
            copied' = case Map.lookup position ownerMap of
              Just owner -> (position, owner) : copied
              Nothing -> copied
         in stage held (position + 1) (declaration : statements) (argument : arguments) copied' rest

{-| The local just bound at this span owns its value when checking said so. -}
adoptLocal :: Span -> CoreLocal -> LowerState -> LowerState
adoptLocal at local state
  | ownedAt state at = adoptOwned at local state
  | otherwise = state

{-| The ids of the bound locals whose binders checking marked as owning. -}
ownedLocals :: LowerState -> [(Span, CoreLocal)] -> Set.Set Int
ownedLocals state bound = Set.fromList [coreLocalId local | (at, local) <- bound, ownedAt state at]

{-| The local owns its value from here on, whatever its binder: a task's copy
    of a parameter its async function handed over is one. It is dropped where
    its scope ends unless a move left it empty. -}
adoptOwned :: Span -> CoreLocal -> LowerState -> LowerState
adoptOwned at local state
  | (glued, Just key) <- glueFor state at (coreLocalType local) =
      let context = lowerContext glued
          held = (coreLocalId local, key)
       in glued
            { lowerOwned = Set.insert (coreLocalId local) (lowerOwned glued)
            , lowerContext = context{contextOwnedLocals =
                Map.insertWith (\new old -> old <> new) (lowerCurrentKey glued) [held] (contextOwnedLocals context)}
            }
  | otherwise = state

adoptLocals :: [(Span, CoreLocal)] -> LowerState -> LowerState
adoptLocals bound state = foldl' (\current (at, local) -> adoptLocal at local current) state bound

{-| Drop what the innermost scope owns. -}
droppingBlock :: LowerState -> Span -> (LowerState, [CoreStatement])
droppingBlock state at = dropFrames at (take 1 (lowerScopes state)) state

{-| End the innermost scope of a finished block: its result is kept, what
    the scope owns is dropped, and the kept result is the block's. A result
    that never arrives was left through a transfer that dropped already. -}
closingScope :: Span -> LowerState -> CoreBlock -> (LowerState, CoreBlock)
closingScope at state block
  | not owning = (state, block)
  | otherwise = case coreBlockResult block of
      Just value | coreExpressionType value == CoreNeverType -> (state, block)
      Just value ->
        let (bound, kept) = bindLocal state "" (coreExpressionType value)
            (dropped, drops) = droppingBlock bound at
         in ( dropped
            , CoreBlock (coreBlockStatements block <> [CoreStatement at (CoreDeclare kept value)] <> drops)
                (Just (CoreExpression at (coreExpressionType value) (CoreReadLocal kept))) )
      Nothing ->
        let (dropped, drops) = droppingBlock state at
         in (dropped, CoreBlock (coreBlockStatements block <> drops) Nothing)
 where
  owning = any (\(_, local) -> Set.member (coreLocalId local) (lowerOwned state)) (concat (take 1 (lowerScopes state)))

{-| Drop what every scope of the function owns, its parameters included. -}
droppingAll :: LowerState -> Span -> (LowerState, [CoreStatement])
droppingAll state at = dropFrames at (lowerScopes state) state

{-| Drop what the scopes opened inside a loop own, for a transfer to it. -}
droppingLoop :: LowerState -> Span -> CoreLoopId -> (LowerState, [CoreStatement])
droppingLoop state at identity = case [frame | frame <- lowerLoops state, loopIdentity frame == identity] of
  frame : _ -> dropFrames at (take (length (lowerScopes state) - loopScopeDepth frame) (lowerScopes state)) state
  [] -> (state, [])

{-| Newest first within a scope and innermost scope first, which is reverse
    declaration order. Each local is taken, so a later way out sees it empty. -}
dropFrames :: Span -> [[(Text, CoreLocal)]] -> LowerState -> (LowerState, [CoreStatement])
dropFrames at frames state = foldl' step (state, []) owned
 where
  owned = [local | frame <- frames, (_, local) <- frame, Set.member (coreLocalId local) (lowerOwned state)]
  step (current, done) local =
    case dropValue current at (CoreExpression at (coreLocalType local) (CoreTakeLocal local)) of
      (next, Just statement) -> (next, done <> [statement])
      (next, Nothing) -> (next, done)

{-| A statement dropping this value, when its type needs drop. -}
dropValue :: LowerState -> Span -> CoreExpression -> (LowerState, Maybe CoreStatement)
dropValue state at value = case glueFor state at (coreExpressionType value) of
  (next, Just key) ->
    (next, Just (CoreStatement at (CoreEvaluate (CoreExpression at CoreUnitType (CoreCall key [value])))))
  (next, Nothing) -> (next, Nothing)

{-| A type needs drop when it has its own `drop` or holds a part that does. -}
needsDropType :: LowerState -> CoreType -> Bool
needsDropType state = decide Set.empty
 where
  context = lowerContext state
  types = contextTypes context
  decide visiting kind
    | Set.member kind visiting = False
    | ownDrop context kind = True
    | otherwise = any (decide (Set.insert kind visiting)) (parts types kind)

ownDrop :: LowerContext -> CoreType -> Bool
ownDrop context kind = case ownerKeyOf kind of
  Just owner -> Map.member (dropTraitName, owner, "drop") (contextTraitMethods context)
  Nothing -> False

dropTraitName :: Text
dropTraitName = "Drop"

parts :: LowerTypes -> CoreType -> [CoreType]
parts types kind = case kind of
  CoreTupleType members -> members
  CoreRecordType _ _ -> maybe [] (map snd) (recordFields types kind)
  CoreSumType _ _ -> concatMap (map snd . coreVariantFields) (fromMaybe [] (sumVariants types kind))
  _ -> []

{-| The glue function for a type that needs drop, made once. Its key is
    marked made before its body is built, so a type that holds itself calls
    the glue being built. -}
glueFor :: LowerState -> Span -> CoreType -> (LowerState, Maybe Text)
glueFor state at kind
  | not (needsDropType state kind) = (state, Nothing)
  | Set.member key (contextDrops (lowerContext state)) = (state, Just key)
  | otherwise =
      let marked = state{lowerContext = (lowerContext state){contextDrops = Set.insert key (contextDrops (lowerContext state))}}
          self = CoreLocal 0 "self" kind
          parameter = CoreParameter self at
          entered = (startFunction marked [parameter] (Just CoreUnitType)){lowerCurrentKey = key}
          (built, statements) = glueBody entered at self
          present = CoreExpression at CoreBoolType (CoreKernel KernelPresent [] [reading self])
          body = CoreBlock [CoreStatement at (CoreIf present (CoreBlock statements Nothing) Nothing)] Nothing
          function = CoreFunction key [parameter] CoreUnitType body
          context = lowerContext built
       in (state{lowerContext = context{contextFunctions = function : contextFunctions context}}, Just key)
 where
  key = "::drop::" <> Text.pack (show kind)
  reading local = CoreExpression at (coreLocalType local) (CoreReadLocal local)

{-| The type's own `drop` with the value whole, then its parts in order. -}
glueBody :: LowerState -> Span -> CoreLocal -> (LowerState, [CoreStatement])
glueBody state at self = (afterParts, own <> rest)
 where
  kind = coreLocalType self
  context = lowerContext state
  types = contextTypes context
  reading local = CoreExpression at (coreLocalType local) (CoreReadLocal local)
  (afterOwn, own) = case ownerKeyOf kind >>= \owner -> Map.lookup (dropTraitName, owner, "drop") (contextTraitMethods context) of
    Just instanceKey -> case dropTarget state at instanceKey kind of
      (targeted, Just (target, signature)) ->
        let queued = targeted{lowerContext = (lowerContext targeted){contextQueue = target : contextQueue (lowerContext targeted)}}
            answered = CoreTupleType
              (signatureResult signature
                : [coreLocalType (coreParameterLocal parameter) | (index, parameter) <- zip [0 ..] (signatureParameters signature), index `elem` signatureLoaned signature])
            call = CoreExpression at answered (CoreCall target [reading self])
            (bound, answer) = bindLocal queued "" answered
            final = CoreExpression at kind (CoreTupleIndex 1 (reading answer))
         in (bound, [CoreStatement at (CoreDeclare answer call), CoreStatement at (CoreAssign self final)])
      (targeted, Nothing) -> (targeted, [])
    Nothing -> (state, [])
  (afterParts, rest) = case kind of
    CoreTupleType members ->
      dropAll afterOwn [CoreExpression at member (CoreTupleIndex index (reading self)) | (index, member) <- zip [0 ..] members]
    CoreRecordType _ _ ->
      dropAll afterOwn [CoreExpression at fieldType (CoreField name (reading self)) | (name, fieldType) <- fromMaybe [] (recordFields types kind)]
    CoreSumType _ _ -> case sumVariants types kind of
      Just variants | any (any (needsDropType afterOwn . snd) . coreVariantFields) variants ->
        let (armed, arms) = foldl' arm (afterOwn, []) variants
         in (armed, [CoreStatement at (CoreEvaluate (CoreExpression at CoreUnitType (CoreMatch (reading self) arms)))])
      _ -> (afterOwn, [])
    _ -> (afterOwn, [])
  dropAll current values = foldl' (\(now, done) value -> case dropValue now at value of
    (next, Just statement) -> (next, done <> [statement])
    (next, Nothing) -> (next, done)) (current, []) values
  arm (current, done) variant =
    let (bound, locals) = foldl' (\(now, held) (_, fieldType) ->
          let (next, local) = bindLocal now "" fieldType in (next, held <> [local])) (current, []) (coreVariantFields variant)
        (dropped, statements) = dropAll bound (map reading locals)
        body = CoreExpression at CoreUnitType (CoreBlockValue (CoreBlock statements Nothing))
        pattern = CoreVariantPattern (coreVariantName variant) (map CoreBindPattern locals)
     in (dropped, done <> [CoreArm at pattern Nothing body])

{-| Resolve and specialize a type's `Drop.drop` instance for glue emission. -}
dropTarget :: LowerState -> Span -> Text -> CoreType -> (LowerState, Maybe (Text, CoreSignature))
dropTarget state at key kind = case Map.lookup key (contextInstances context) of
  Nothing -> halt at "this drop method" state
  Just found
    | open found ->
        let instantiated = instantiationOf (instanceScheme found) [kind]
            fixed = if instanceSelfAtCall found then Map.insert "Self" kind (instanceBindings found) else instanceBindings found
         in case instantiated >>= specialize state key (instanceModule found) (instanceFunction found) (instanceScheme found) fixed (instanceDerived found) of
              Just (registered, copy, _) -> dropTarget registered at copy kind
              Nothing -> halt at "a generic drop method without settled type arguments" state
  Just found ->
    let entered = withTypeBindings (instanceBindings found) (inModule (instanceModule found) state)
        (admitted, signature) = ensureSignature key (instanceFunction found) entered
        back = withTypeBindings (typeBindings (contextTypes context)) (inModule (contextModule context) admitted)
     in (back, (,) key <$> signature)
 where
  context = lowerContext state
  open found = instanceSelfAtCall found
    || not (Map.null (instanceDerived found))
    || any ((`Map.notMember` instanceBindings found) . fst) (schemeParams (instanceScheme found))
