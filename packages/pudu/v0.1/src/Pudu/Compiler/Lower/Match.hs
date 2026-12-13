{-| @Pudu.Compiler.Lower.Match — `match`: the subject, then each arm's
    pattern, guard and body in a scope of its own. -}
module Pudu.Compiler.Lower.Match
  ( lowerMatch, lowerLetElse, lowerLetSequence, hasSequencePattern, lowerPattern, impossiblePattern, ifLetArms, whileLetLoop ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.List (find, mapAccumL)
import Data.List.NonEmpty (NonEmpty (..))
import Pudu.Compiler.Lower.Control (ConditionUse (MatchGuard), expressionIsPrintValued, joinBranchValues, lowerCondition)
import Pudu.Compiler.Lower.Drop (adoptLocal, closingScope, dropValue, ownedAt)
import Pudu.Compiler.Lower.Place (declareLocal)
import Pudu.Compiler.Lower.State (LowerContext (..), LowerState (..), bindLocal, halt, refused)
import Pudu.Compiler.Lower.Types (ownerKeyOf, recordFields, sumVariants, typeForSpan, writtenLabel)
import Pudu.Core
import Pudu.Compiler.Lower.Dynamic (isDynamic, mapRuntimeChoice, normalizeAggregateValue, preserveRuntimeResult, projectRuntimeValue, storageCarrier)
import Pudu.Frontend.Syntax
  ( ArrayRest (..), BindingKind (Immutable, Mutable), Block (..), Expression (..), FieldPattern (..), Literal (..), Located (..), MatchArm (..), Pattern (..)
  , Statement (..) )
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.IntegerLiteral (ParsedInteger (..), integerKindBounds, integerKindFits, parseIntegerLiteral)
import Pudu.Source (Span)
import Data.Text (Text)
import qualified Data.Text as Text

type LowerExpression = LowerState -> Located Expression -> (LowerState, Maybe (CoreExpression, CoreType))

lowerMatchSubject :: LowerExpression -> LowerExpression
lowerMatchSubject lower state subject = case lower state subject of
  (after, Just (value, _)) ->
    let types = contextTypes (lowerContext after)
        (ready, held) = normalizeAggregateValue types (typeForSpan types (locatedSpan subject)) after value
     in (ready, Just (held, coreExpressionType held))
  (after, Nothing) -> refused after

{-| When `discarded`, the match is a statement: each arm's value is evaluated
    and dropped, so an arm may end in `print(...)`. -}
lowerMatch :: LowerExpression -> Bool -> LowerState -> Span -> Located Expression -> [Located MatchArm]
  -> (LowerState, Maybe (CoreExpression, CoreType))
lowerMatch lower discarded state at subject arms = case lowerMatchSubject lower state subject of
  (after, Nothing) -> refused after
  (after, Just (core, CoreNeverType)) -> (after, Just (core, CoreNeverType))
  (after, Just (core, _))
    | expressionIsPrintValued core -> halt (locatedSpan subject) "matching a Result[(), Str] value" after
    | otherwise -> fmap (fmap preserve) (select after core)
 where
  preserve answer | discarded = answer
  preserve (value, _) =
    let checked = typeForSpan (contextTypes (lowerContext state)) at
        carried = maybe value (\expected -> preserveRuntimeResult expected value) checked
     in (carried, coreExpressionType carried)
  select current held
    | Just selected <- mapRuntimeChoice current at CoreNeverType held
        (\ready payload -> fmap (fmap fst) (select ready payload)) = selected
    | otherwise = compileArms current held
  compileArms initial core = go initial (coreExpressionType core) [] arms
     where
      go prior _ done [] =
        let lowered = reverse done
            checked = typeForSpan (contextTypes (lowerContext prior)) at
         in case joinBranchValues prior checked (map coreArmBody lowered) of
              Just (ready, result, values) ->
                let projected = zipWith (\arm value -> arm{coreArmBody = value}) lowered values
                 in (ready, Just (CoreExpression at result (CoreMatch core projected), result))
              Nothing -> halt at "a match whose arms have incompatible native layouts" prior
      go prior subjectKind done (Located armSpan (MatchArm pattern' guard' body) : rest) =
        let opened = prior{lowerScopes = [] : lowerScopes prior}
            close next = next{lowerScopes = drop 1 (lowerScopes next)}
         in case lowerPattern lower opened subjectKind Map.empty pattern' of
              (afterPattern, Nothing) -> refused (close afterPattern)
              (afterPattern, Just (corePattern, _))
                | impossiblePattern corePattern -> go (close afterPattern) subjectKind done rest
              (afterPattern, Just (corePattern, _)) -> case maybe (afterPattern, Just Nothing) (fmap (fmap Just) . guardOf afterPattern) guard' of
                (afterGuard, Nothing) -> refused (close afterGuard)
                (afterGuard, Just (Just coreGuard))
                  | coreExpressionType coreGuard == CoreNeverType ->
                      go (close afterGuard) subjectKind (CoreArm armSpan corePattern Nothing coreGuard : done) rest
                (afterGuard, Just coreGuard) ->
                  let (armPattern', armStart, unmatchedDrop) = case corePattern of
                        CoreWildcardPattern | ownedAt prior (locatedSpan subject) ->
                          let (withUnmatched, unmatched) = bindLocal afterGuard "" subjectKind
                              (afterDrop, droppedStmt) = dropValue withUnmatched armSpan
                                (CoreExpression armSpan subjectKind (CoreTakeLocal unmatched))
                           in (CoreBindPattern unmatched, afterDrop, droppedStmt)
                        _ -> (corePattern, afterGuard, Nothing)
                   in case closeArm (lower armStart body) of
                    (afterBody, Nothing) -> refused (close afterBody)
                    (afterBody, Just (coreBody, bodyKind))
                      | discarded ->
                          let statements = maybe [] (: []) unmatchedDrop <> [CoreStatement (locatedSpan body) (CoreEvaluate coreBody)]
                              dropped = CoreExpression (locatedSpan body) (if bodyKind == CoreNeverType then CoreNeverType else CoreUnitType)
                                (CoreBlockValue (CoreBlock statements Nothing))
                           in go (close afterBody) subjectKind (CoreArm armSpan armPattern' coreGuard dropped : done) rest
                      | expressionIsPrintValued coreBody -> halt (locatedSpan body) "a match arm returning Result[(), Str]" (close afterBody)
                      | otherwise ->
                          let finalBody = case unmatchedDrop of
                                Nothing -> coreBody
                                Just stmt -> CoreExpression (locatedSpan body) bodyKind (CoreBlockValue (CoreBlock [stmt] (Just coreBody)))
                           in go (close afterBody) subjectKind (CoreArm armSpan armPattern' coreGuard finalBody : done) rest
      guardOf current test =
        fmap (fmap fst) (lowerCondition MatchGuard (locatedSpan test) lower current test)
      -- What the arm's bindings own is dropped when the arm's body is done.
      closeArm lowered = case lowered of
        (afterBody, Just (coreBody, bodyKind)) ->
          let (closedState, closed) = closingScope (coreExpressionSpan coreBody) afterBody (CoreBlock [] (Just coreBody))
           in case closed of
                CoreBlock [] (Just same) -> (closedState, Just (same, bodyKind))
                _ -> (closedState, Just (CoreExpression (coreExpressionSpan coreBody) bodyKind (CoreBlockValue closed), bodyKind))
        other -> other

{-| Only a successful arm publishes locals into the enclosing block. -}
lowerLetElse :: LowerExpression -> LowerState -> Span -> Located Pattern -> Located Expression -> Located Block
  -> (LowerState, Maybe [CoreStatement])
lowerLetElse lower state at pattern' subject fallback = case lowerMatchSubject lower state subject of
  (after, Nothing) -> refused after
  (after, Just (core, CoreNeverType)) -> (after, Just [CoreStatement at (CoreEvaluate core)])
  (after, Just (core, _))
    | expressionIsPrintValued core -> halt (locatedSpan subject) "matching a Result[(), Str] value" after
    | otherwise -> case lower after (Located (locatedSpan fallback) (BlockExpression fallback)) of
        (ready, Just (otherwise', CoreNeverType)) ->
          lowerEscaping lower ready at Immutable pattern' core (ownedAt ready (locatedSpan subject)) (const otherwise')
        (ready, Just _) -> halt (locatedSpan fallback) "a let else fallback that does not diverge" ready
        (ready, Nothing) -> refused ready

lowerLetSequence :: LowerExpression -> LowerState -> Span -> BindingKind -> Located Pattern -> Located Expression
  -> (LowerState, Maybe [CoreStatement])
lowerLetSequence lower state at binding pattern' subject = case lowerMatchSubject lower state subject of
  (after, Nothing) -> refused after
  (after, Just (core, CoreNeverType)) -> (after, Just [CoreStatement at (CoreEvaluate core)])
  (after, Just (core, _))
    | expressionIsPrintValued core -> halt (locatedSpan subject) "matching a Result[(), Str] value" after
    | otherwise -> lowerEscaping lower after at binding pattern' core False failure
 where
  failure value =
    let here = CoreExpression (locatedSpan pattern')
        text = here CoreTextType
        append left right = text (CoreBinary CoreAdd left right)
        named = text (CoreRuntimeKind value)
        message = append (text (CoreTextLiteral "this pattern does not match the "))
          (append named (text (CoreTextLiteral " it was given")))
     in here CoreNeverType (CoreFailText "E7013" (Just "check the number of elements the pattern names against the value") message Nothing)

lowerEscaping :: LowerExpression -> LowerState -> Span -> BindingKind -> Located Pattern -> CoreExpression
  -> Bool -> (CoreExpression -> CoreExpression) -> (LowerState, Maybe [CoreStatement])
lowerEscaping lower state at binding written subject dropUnmatched failure =
  case lowerPattern lower state subjectKind Map.empty written of
    (after, Nothing) -> refused after
    (after, Just (matched, captures)) ->
      let (withFailed, failedSubject) = bindLocal after "" subjectKind
          (ready, fallbackBody) = if dropUnmatched
            then case dropValue withFailed at (CoreExpression at subjectKind (CoreTakeLocal failedSubject)) of
              (dropped, Just stmt) ->
                (dropped, CoreExpression at CoreNeverType (CoreBlockValue (CoreBlock [stmt] (Just (failure (CoreExpression at subjectKind (CoreReadLocal failedSubject)))))))
              (dropped, Nothing) -> (dropped, failure (CoreExpression at subjectKind (CoreReadLocal failedSubject)))
            else (withFailed, failure (CoreExpression at subjectKind (CoreReadLocal failedSubject)))
          unit = CoreExpression at CoreUnitType (CoreBlockValue (CoreBlock [] Nothing))
          success = [CoreArm at matched Nothing unit | not (impossiblePattern matched)]
          fallback = CoreArm at (CoreBindPattern failedSubject) Nothing fallbackBody
          result = if null success then CoreNeverType else CoreUnitType
          value = CoreExpression at result (CoreMatch subject (success <> [fallback]))
          check = CoreStatement at (CoreEvaluate value)
       in if binding == Mutable && result /= CoreNeverType
            then
              let publish current (name, source) = declareLocal binding current at name
                    (CoreExpression at (coreLocalType source) (CoreReadLocal source))
                  beforePublication = ready{lowerScopes = lowerScopes state}
                  (final, declarations) = mapAccumL publish beforePublication (Map.toAscList captures)
               in (final, (check :) <$> sequence declarations)
            else (ready, Just [check])
 where
  subjectKind = coreExpressionType subject

{-| Whether a pattern tests a sequence's length anywhere inside it. -}
hasSequencePattern :: Located Pattern -> Bool
hasSequencePattern (Located _ shape) = case shape of
  ArrayPattern{} -> True
  TuplePattern members -> any hasSequencePattern members
  RecordPattern _ fields _ -> or [maybe False hasSequencePattern inner | Located _ (FieldPattern _ inner) <- fields]
  _ -> False

{-| `if let` as match arms: the pattern takes the block, anything else takes
    the `else` branch or unit. -}
ifLetArms :: Span -> Located Pattern -> Located Block -> Maybe (Located Expression) -> [Located MatchArm]
ifLetArms at pattern' taken otherwise' =
  [ Located at (MatchArm pattern' Nothing (Located (locatedSpan taken) (BlockExpression taken)))
  , Located at (MatchArm (Located at WildcardPattern) Nothing (maybe (Located at (TupleExpression [])) id otherwise'))
  ]

{-| `while let` as a `loop` whose body matches the subject afresh each turn
    and breaks on the first value the pattern refuses. -}
whileLetLoop :: Span -> Maybe (Located Text) -> Located Pattern -> Located Expression -> Located Block -> Located Expression
whileLetLoop at label pattern' subject body =
  let stop = Located at (BlockExpression (Located at (Block [Located at (BreakStatement Nothing Nothing)] Nothing)))
      arms =
        [ Located at (MatchArm pattern' Nothing (Located (locatedSpan body) (BlockExpression body)))
        , Located at (MatchArm (Located at WildcardPattern) Nothing stop)
        ]
      turn = Located at (ExpressionStatement (Located at (MatchExpression subject arms)))
   in Located at (LoopExpression label (Located at (Block [turn] Nothing)))

{-| A pattern against a value of the given type. Names already bound by an
    earlier alternative of the same pattern reuse their locals. -}
lowerPattern :: LowerExpression -> LowerState -> CoreType -> Map Text CoreLocal -> Located Pattern
  -> (LowerState, Maybe (CorePattern, Map Text CoreLocal))
lowerPattern lower state kind bound (Located at shape) = case shape of
  WildcardPattern -> done state CoreWildcardPattern bound
  BindingPattern (Located nameSpan name) -> case Map.lookup name bound of
    Just local
      | coreLocalType local == kind -> done state (CoreBindPattern local) bound
      | otherwise -> halt at "a pattern binding with incompatible native carriers" state
    Nothing ->
      let (after, local) = bindLocal state name kind
       in done (adoptLocal nameSpan local after) (CoreBindPattern local) (Map.insert name local bound)
  _ | Just variants <- runtimeChoiceAlternatives kind ->
        narrowed variants
    | isDynamic kind ->
        narrowed [(coreVariantName variant, payload) | variant <- variantsOfKind, [(_, payload)] <- [coreVariantFields variant]]
  -- Integer patterns compare at the held width without narrowing the literal.
  LiteralPattern literal
    | CoreIntegerType integerKind <- kind, Just number <- integerOf literal ->
        if integerKindFits integerKind number
          then done state (CoreLiteralPattern (integer integerKind number)) bound
          else done state never bound
  LiteralPattern literal -> case lower state (Located at (LiteralExpression literal)) of
    (after, Just (core, literalKind))
      | literalKind == kind -> done after (CoreLiteralPattern core) bound
      | otherwise -> done after never bound
    (after, Nothing) -> refused after
  RangePattern low inclusive high
    | CoreIntegerType integerKind <- kind, Just from <- integerOf low, Just to <- integerOf high
    , Just (smallest, largest) <- integerKindBounds integerKind ->
        let start = max from smallest
            (end, closed) = if to > largest then (largest, True) else (to, inclusive)
         in if start > largest || end < smallest || start > end || (start == end && not closed)
              then done state never bound
              else done state (CoreRangePattern (integer integerKind start) closed (integer integerKind end)) bound
  RangePattern low inclusive high
    | CoreIntegerType integerKind <- kind, Just from <- integerOf low, Just to <- integerOf high
    , Nothing <- integerKindBounds integerKind ->
        done state (CoreRangePattern (integer integerKind from) inclusive (integer integerKind to)) bound
  RangePattern low inclusive high -> case (lower state (Located at (LiteralExpression low)), lower state (Located at (LiteralExpression high))) of
    ((_, Just (lower', lowKind)), (after, Just (upper', highKind)))
      | lowKind == kind && highKind == kind -> done after (CoreRangePattern lower' inclusive upper') bound
      | otherwise -> done after never bound
    ((after, Nothing), _) -> refused after
    (_, (after, Nothing)) -> refused after
  TuplePattern [] | kind == CoreUnitType -> done state CoreWildcardPattern bound
  TuplePattern members -> case kind of
    CoreTupleType kinds | length kinds == length members -> sequenceOf CoreTuplePattern state bound (zip kinds members)
    _ -> done state never bound
  ConstructorPattern written members
    | not (matchesOwner (constructorOwner written)) -> done state never bound
    | otherwise -> case variantOf (writtenLabel written) of
        Just variant
          | not (coreVariantRecord variant), length (coreVariantFields variant) == length members ->
              sequenceOf (CoreVariantPattern (coreVariantName variant)) state bound (zip (map snd (coreVariantFields variant)) members)
        _ -> done state never bound
  RecordPattern path fields _ -> case (path, recordFields types kind) of
    (Nothing, Just declared) -> recordMembers state CoreRecordPattern declared fields
    (Nothing, Nothing) -> lowerPatternChoices state at bound
      [ \current -> recordMembers current (CoreVariantPattern (coreVariantName variant)) (coreVariantFields variant) fields
      | variant <- variantsOfKind
      , coreVariantRecord variant
      ]
    (Just written, Just declared)
      | CoreRecordType name _ <- kind, matchesRecord written name -> recordMembers state CoreRecordPattern declared fields
    (Just written, Nothing)
      | matchesNamedVariant written
      , Just variant <- variantOf (writtenLabel written), coreVariantRecord variant ->
          recordMembers state (CoreVariantPattern (coreVariantName variant)) (coreVariantFields variant) fields
    _ -> done state never bound
  AlternativePattern alternatives ->
    lowerPatternChoices state at bound [\current -> lowerPattern lower current kind bound choice | choice <- alternatives]
  ArrayPattern front rest back -> case kind of
    CoreArrayType element -> case sequenceOf CoreTuplePattern state bound [(element, member) | member <- front] of
      (afterFront, Just (CoreTuplePattern fronts, withFront)) ->
        let (afterRest, restPattern, withRest) = case rest of
              Nothing -> (afterFront, Nothing, withFront)
              Just (IgnoredRest _) -> (afterFront, Just Nothing, withFront)
              Just (BoundRest (Located _ name)) -> case Map.lookup name withFront of
                Just local -> (afterFront, Just (Just local), withFront)
                Nothing ->
                  let (next, local) = bindLocal afterFront name kind
                   in (next, Just (Just local), Map.insert name local withFront)
         in case lowerSequence afterRest withRest [(element, member) | member <- back] of
              (afterBack, Just (backs, withBack)) -> done afterBack (CoreArrayPattern fronts restPattern backs) withBack
              (afterBack, Nothing) -> (afterBack, Nothing)
      (afterFront, _) -> (afterFront, Nothing)
    _ -> done state never bound
  _ -> halt at "this pattern" state
 where
  types = contextTypes (lowerContext state)
  done current pattern' names = (current, Just (pattern', names))
  never = CoreAlternativePattern []
  integer integerKind number = CoreExpression at (CoreIntegerType integerKind) (CoreIntegerLiteral integerKind number)
  integerOf literal = case literal of
    ResolvedInteger _ number -> Just number
    IntegerValue text -> parsedIntegerValue <$> parseIntegerLiteral text
    _ -> Nothing
  variantsOfKind = maybe [] id (sumVariants types kind)
  variantOf name = find ((== name) . coreVariantName) variantsOfKind
  matchesOwner = maybe True (\owner -> ownerKeyOf kind == Just owner)
  matchesRecord written owner = case written of
    ModuleName ("::sum::" :| _) -> False
    _ | Just canonical <- canonicalPatternName written -> canonical == owner
      | otherwise -> writtenLabel written == displayName owner
  matchesNamedVariant written = case written of
    ModuleName ("::sum::" :| [owner, _]) -> matchesOwner (Just owner)
    ModuleName ("::sum::" :| _) -> False
    _ -> canonicalPatternName written == Nothing
  narrowed variants = lowerPatternChoices state at bound
    [ \current -> fmap (fmap (\(inner, names) -> (CoreVariantPattern tag [inner], names)))
        (lowerPattern lower current payload bound (Located at shape))
    | (tag, payload) <- variants
    ]
  lowerSequence current names pairs = case sequenceOf CoreTuplePattern current names pairs of
    (after, Just (CoreTuplePattern members, names')) -> (after, Just (members, names'))
    (after, _) -> (after, Nothing)
  sequenceOf build current names [] = done current (build []) names
  sequenceOf build current names pairs = go current names [] pairs
   where
    go state' names' collected [] = done state' (build (reverse collected)) names'
    go state' names' collected ((memberKind, member) : rest) = case lowerPattern lower state' memberKind names' member of
      (next, Just (pattern', after)) -> go next after (pattern' : collected) rest
      (next, Nothing) -> (next, Nothing)
  -- Declared order, a wildcard for every field the pattern leaves out; `{x}`
  -- is `{x: x}`.
  recordMembers current build declared fields =
    let written = [(locatedValue name, (nameSpan, inner)) | Located _ (FieldPattern name@(Located nameSpan _) inner) <- fields]
        member (name, fieldKind) = case lookup name written of
          Nothing -> (fieldKind, Located at WildcardPattern)
          Just (nameSpan, inner) -> (fieldKind, maybe (Located nameSpan (BindingPattern (Located nameSpan name))) id inner)
     in if all ((`elem` map fst declared) . fst) written
          then sequenceOf build current bound (map member declared)
          else done current never bound

lowerPatternChoices :: LowerState -> Span -> Map Text CoreLocal
  -> [LowerState -> (LowerState, Maybe (CorePattern, Map Text CoreLocal))]
  -> (LowerState, Maybe (CorePattern, Map Text CoreLocal))
lowerPatternChoices state at bound cases = case foldl' collect (state, Just []) cases of
  (after, Nothing) -> refused after
  (after, Just []) -> (after, Just (CoreAlternativePattern [], bound))
  (after, Just [(pattern', bindings)]) ->
    (after{lowerScopes = expose (Map.toList bindings) (lowerScopes after)}, Just (pattern', Map.union bindings bound))
  (after, Just collected) ->
    let successes = reverse collected
        layouts = Map.unionsWith (<>) [Map.map (pure . coreLocalType) bindings | (_, bindings) <- successes]
        types = contextTypes (lowerContext after)
        allocate current (name, kinds) =
          let kind = case kinds of
                first : _ -> storageCarrier types first kinds
                [] -> CoreUnitType
              (allocated, local) = bindLocal current name kind
           in (allocated, (name, local))
        (opened, locals) = mapAccumL allocate after (Map.toAscList layouts)
        (ready, projected) = mapAccumL (projectArm types locals) opened successes
     in case sequence projected of
          Just patterns -> (ready, Just (CoreAlternativePattern patterns, Map.union (Map.fromList locals) bound))
          Nothing -> halt at "incompatible layouts in alternative pattern bindings" ready
 where
  expose names (frame : rest) = (names <> frame) : rest
  expose names [] = [names]
  collect prior@(_, Nothing) _ = prior
  collect (current, Just done) lowerChoice =
    let opened = current{lowerScopes = [] : lowerScopes current}
        (after, matched) = lowerChoice opened
        closed = after{lowerScopes = lowerScopes current}
        add (pattern', bindings)
          | impossiblePattern pattern' = done
          | otherwise = (pattern', Map.difference bindings bound) : done
     in (closed, add <$> matched)
  projectArm types locals current (pattern', bindings) =
    let copy prior (name, local) = case Map.lookup name bindings of
          Nothing -> (prior, Nothing)
          Just source ->
            let reading = CoreExpression at (coreLocalType source) (CoreReadLocal source)
                (projected, value) = projectRuntimeValue types prior (coreLocalType local) reading
             in if coreExpressionType value == coreLocalType local
                  then (projected, Just (local, value))
                  else (projected, Nothing)
        (ready, copies) = mapAccumL copy current locals
        withCopies [] = pattern'
        withCopies stores = CoreProjectPattern pattern' stores
     in (ready, withCopies <$> sequence copies)

impossiblePattern :: CorePattern -> Bool
impossiblePattern shape = case shape of
  CoreAlternativePattern alternatives -> all impossiblePattern alternatives
  CoreProjectPattern inner _ -> impossiblePattern inner
  CoreTuplePattern members -> any impossiblePattern members
  CoreRecordPattern fields -> any impossiblePattern fields
  CoreVariantPattern _ fields -> any impossiblePattern fields
  CoreArrayPattern front _ back -> any impossiblePattern (front <> back)
  _ -> False

canonicalPatternName :: ModuleName -> Maybe Text
canonicalPatternName (ModuleName (symbol :| []))
  | Text.isInfixOf "." symbol = Just symbol
canonicalPatternName _ = Nothing

constructorOwner :: ModuleName -> Maybe Text
constructorOwner written =
  Text.dropEnd 1 . fst . Text.breakOnEnd "." <$> canonicalPatternName written
