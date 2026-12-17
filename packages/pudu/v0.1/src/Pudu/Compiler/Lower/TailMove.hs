{-| @Pudu.Compiler.Lower.TailMove — the final read of a counted local in a
    function's tail becomes a move, so a value the function holds alone
    reaches the next call or update with no extra reference.

    The tail block is read from its result backwards through its statements,
    with the locals read later carried along. A shape not read precisely, such
    as a loop, moves nothing inside it and counts as reading every local it
    mentions. Values are counted boxes with no pointer into a binding, so every
    access to a local names it, and the mentioned set covers the reads. -}
module Pudu.Compiler.Lower.TailMove (mentioned, moveTailReads, movable) where

import Data.Data (Data, gmapQ)
import qualified Data.Set as Set
import Data.Typeable (cast)
import Pudu.Core

-- | The locals read after a point; Nothing when that is not known.
type Later = Maybe (Set.Set Int)

moveTailReads :: CoreFunction -> CoreFunction
moveTailReads function =
  function{coreFunctionBody = fst (block (Just Set.empty) (coreFunctionBody function))}

block :: Later -> CoreBlock -> (CoreBlock, Later)
block later (CoreBlock statements result) =
  let (result', beforeResult) = case result of
        Just value -> let (moved, earlier) = expression later value in (Just moved, earlier)
        Nothing -> (Nothing, later)
      step current (done, after) = let (moved, earlier) = statement after current in (moved : done, earlier)
      (statements', beforeAll) = foldr step ([], beforeResult) statements
   in (CoreBlock statements' result', beforeAll)

statement :: Later -> CoreStatement -> (CoreStatement, Later)
statement later current@(CoreStatement at shape) = case shape of
  CoreDeclare local value -> bound CoreDeclare local value
  CoreAssign local value -> bound CoreAssign local value
  CoreRelease local ->
    (current, Set.insert (coreLocalId local) <$> later)
  CoreEvaluate value -> let (moved, earlier) = expression later value in (CoreStatement at (CoreEvaluate moved), earlier)
  CoreIf condition taken alternative
    | null (jumps current) ->
        let (taken', afterTaken) = block later taken
            (alternative', afterAlternative) = case alternative of
              Just value -> let (moved, branchEarlier) = expression later value in (Just moved, branchEarlier)
              Nothing -> (Nothing, later)
            (condition', earlier) = expression (Set.union <$> afterTaken <*> afterAlternative) condition
         in (CoreStatement at (CoreIf condition' taken' alternative'), earlier)
  _ -> (current, opaque current later)
 where
  -- The binding's earlier value is not read past this point.
  bound build local value =
    let (moved, earlier) = expression (Set.delete (coreLocalId local) <$> later) value
     in (CoreStatement at (build local moved), earlier)

expression :: Later -> CoreExpression -> (CoreExpression, Later)
expression later current = case coreExpressionShape current of
  CoreReadLocal local
    | movable (coreLocalType local), maybe False (Set.notMember (coreLocalId local)) later ->
        (current{coreExpressionShape = CoreTakeLocal local}, Set.insert (coreLocalId local) <$> later)
    | otherwise -> (current, Set.insert (coreLocalId local) <$> later)
  CoreTakeLocal local -> (current, Set.insert (coreLocalId local) <$> later)
  CoreIntegerLiteral{} -> (current, later)
  CoreFloatLiteral{} -> (current, later)
  CoreDecimalLiteral{} -> (current, later)
  CoreBoolLiteral{} -> (current, later)
  CoreTextLiteral{} -> (current, later)
  CoreBytesLiteral{} -> (current, later)
  CoreCharLiteral{} -> (current, later)
  CoreConstant{} -> (current, later)
  CoreCall name arguments -> rebuilt (CoreCall name) (operands later arguments)
  CoreTuple items -> rebuilt CoreTuple (operands later items)
  CoreArray items -> rebuilt CoreArray (operands later items)
  CoreRecord fields -> rebuilt (CoreRecord . zip (map fst fields)) (operands later (map snd fields))
  CoreConstruct tag fields -> rebuilt (CoreConstruct tag . zip (map fst fields)) (operands later (map snd fields))
  CoreField name value -> rebuilt (CoreField name) (expression later value)
  CoreTupleIndex index value -> rebuilt (CoreTupleIndex index) (expression later value)
  CoreBinary operator left right ->
    let (right', afterLeft) = expression later right
     in rebuilt (\left' -> CoreBinary operator left' right') (expression afterLeft left)
  CoreRecordUpdate base fields ->
    let (values, afterBase) = operands later (map snd fields)
     in rebuilt (\base' -> CoreRecordUpdate base' (zip (map fst fields) values)) (expression afterBase base)
  CoreArrayMethod name receiver arguments ->
    let (arguments', afterReceiver) = operands later arguments
     in rebuilt (\receiver' -> CoreArrayMethod name receiver' arguments') (expression afterReceiver receiver)
  CoreKeyedMethod name receiver arguments ->
    let (arguments', afterReceiver) = operands later arguments
     in rebuilt (\receiver' -> CoreKeyedMethod name receiver' arguments') (expression afterReceiver receiver)
  CoreBlockValue inner -> rebuilt CoreBlockValue (block later inner)
  CoreWhileValue loop condition body -> looped loop (CoreWhileValue loop condition) body
  -- One branch runs, so each is walked from what follows the whole branch.
  CoreIfValue condition taken alternative
    | null (jumps current) ->
        let (taken', afterTaken) = block later taken
            (alternative', afterAlternative) = expression later alternative
            (condition', earlier) = expression (Set.union <$> afterTaken <*> afterAlternative) condition
         in (current{coreExpressionShape = CoreIfValue condition' taken' alternative'}, earlier)
  -- One arm body runs, and no guard or body runs after it; a guard moves
  -- nothing, since one that fails hands control to later arms.
  CoreMatch subject arms
    | null (jumps current) ->
        let walked = [ (arm{coreArmBody = moved}, guarded arm <$> armEarlier) | arm <- arms, let (moved, armEarlier) = expression later (coreArmBody arm) ]
            guarded arm armReads = maybe armReads (Set.union armReads . mentioned) (coreArmGuard arm)
            afterArms = foldr (\(_, armEarlier) acc -> Set.union <$> armEarlier <*> acc) (Just Set.empty) walked
            (subject', earlier) = expression afterArms subject
         in (current{coreExpressionShape = CoreMatch subject' (map fst walked)}, earlier)
  CoreLoopValue loop body -> looped loop (CoreLoopValue loop) body
  _ -> (current, opaque current later)
 where
  rebuilt :: (a -> CoreExpressionShape) -> (a, Later) -> (CoreExpression, Later)
  rebuilt build (moved, earlier) = (current{coreExpressionShape = build moved}, earlier)
  -- The body is walked from what the loop reads again or after it, less the
  -- locals each iteration declares or pattern-binds afresh anywhere inside the
  -- body (a `for` loop lowers its user body inside a `match` arm); a jump to
  -- another loop could skip a reassignment, so such a loop moves nothing and
  -- hides what precedes it.
  looped loop build body
    | any (/= loop) (jumps body) = (current, Nothing)
    | otherwise =
        let after = Set.union (mentioned current) <$> later
            fresh = declared body
            (body', _) = block ((`Set.difference` fresh) <$> after) body
         in (current{coreExpressionShape = build body'}, after)

-- | Operands run left to right, so they are read right to left.
operands :: Later -> [CoreExpression] -> ([CoreExpression], Later)
operands later = foldr step ([], later)
 where
  step operand (done, after) = let (moved, earlier) = expression after operand in (moved : done, earlier)

-- | A shape not read precisely: it reads every local it mentions, and one that
--   can jump out of the walk's order hides every move before it.
opaque :: Data shape => shape -> Later -> Later
opaque shape later
  | null (jumps shape) = Set.union (mentioned shape) <$> later
  | otherwise = Nothing

-- | The loops outside a shape that its breaks and continues leave or restart.
--   A jump to a loop the shape itself contains stays inside it.
jumps :: Data shape => shape -> [CoreLoopId]
jumps value = case cast value of
  Just (CoreBreak loop _) -> [loop]
  Just (CoreContinue loop) -> [loop]
  Just other -> concat (gmapQ jumps other)
  Nothing -> case cast value of
    Just (CoreWhileValue loop _ _) -> filter (/= loop) inner
    Just (CoreLoopValue loop _) -> filter (/= loop) inner
    _ -> inner
 where
  inner = concat (gmapQ jumps value)

-- | Every local a shape names, whether it reads, writes or declares it.
mentioned :: Data shape => shape -> Set.Set Int
mentioned value = case cast value of
  Just local -> Set.singleton (coreLocalId local)
  Nothing -> Set.unions (gmapQ mentioned value)

-- | Every local declared or pattern-bound inside a shape; none can carry a
--   value from one loop iteration into the next.
declared :: Data shape => shape -> Set.Set Int
declared value = case cast value of
  Just (CoreDeclare local _) -> Set.insert (coreLocalId local) (Set.unions (gmapQ declared value))
  Just other -> Set.unions (gmapQ declared other)
  Nothing -> case cast value of
    Just (CoreBindPattern local) -> Set.singleton (coreLocalId local)
    Just other -> Set.unions (gmapQ declared other)
    Nothing -> Set.unions (gmapQ declared value)

-- | Only counted aggregates gain from a move; scalars are copied either way.
movable :: CoreType -> Bool
movable kind = case kind of
  CoreArrayType{} -> True
  CoreMapType{} -> True
  CoreSetType{} -> True
  CoreStoreType{} -> True
  CoreRecordType{} -> True
  CoreTupleType{} -> True
  CoreSumType{} -> True
  _ -> False
