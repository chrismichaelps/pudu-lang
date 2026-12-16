---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Lower/TailMove.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Tail Move]
---
# Compiler Lower Tail Move

## Purpose and interface

The pass turns the final read of a counted local in a function's tail into a
move. A value the function holds alone then reaches the next call or update
with no extra reference. It runs on each lowered function before frame
lowering. The module owns that pass only; the receiver move of a replaced
binding belongs to [[Compiler Lower Array]].
`mentioned` and `movable` are exported for the loan lowering in [[Compiler Lower Loan]],
which decides from them whether a lent local can be passed by move.

## Contract

- Runs on each lowered function before frame lowering.
- Walks the body's tail block from its result backwards through its
  statements, tracking which locals are read later. A read of an array, map,
  set, store, record, tuple or sum local that nothing later reads becomes a
  move.
- Declarations and assignments end a local's life before their right side.
- A release statement ends a local's life too: the local is read no later,
  so nothing before it moves.
- A statement or expression shape the pass does not model (a match, an if, a
  return) counts as reading every local it mentions, whether it reads or
  writes it. A generic walk over the shape finds those locals. Nothing inside
  the shape moves, but reads before it still can, so the shape blocks only the
  locals it names.
- A loop (`CoreWhileValue`, which `for` lowers to, and `CoreLoopValue`) counts
  as reading every local it mentions. Inside the body the backward walk starts
  from every local the loop mentions and every local read after the loop, minus
  every local declared (`CoreDeclare`) or pattern-bound (`CoreBindPattern`)
  anywhere inside the body, since `for` lowers its user body inside a `match`
  arm and each iteration declares those locals afresh. The ordinary assignment
  rule then applies: an outer local the body reassigns, such as a loop-carried
  `out = f(out, ..)`, may move at a read before that reassignment, because the
  next iteration and the code after the loop only see the new value. An outer
  local the body does not reassign is never moved. A `break` or `continue`
  stops every earlier move in the body only when its target loop lies outside
  the shape that holds it; a jump to a loop inside the body is dropped at that
  loop, so an inner loop's own jumps do not hide the outer body's moves. The
  loop condition is never moved.
- An `if` statement or `if` value walks each branch from what follows the
  whole `if`, then the condition from the union of what the branches read.
  A `match` walks each arm body from what follows the whole `match`. A guard
  moves nothing and counts as reading every local it mentions. What precedes
  the `match` sees the union of every arm's body reads and guard mentions, then
  the subject is walked from that. This is sound because a guard runs before
  its own body, and once a body runs no other arm's guard or body runs. A
  branch or match stays opaque only for a `break` or `continue` whose target
  loop lies outside it; a loop wholly inside the branch is walked precisely.
- Every access to a local names that local. Values are counted boxes with no
  pointer into a binding's slot, so the mentioned set is a superset of the
  reads, which keeps the rule sound.
- Call arguments, record and collection operations, tuples, fields and nested
  tail blocks are read in their evaluation order.

## Resolved Grill Log

- **Q:** Does a move in a typed fast function need its own form? **A:** No. A
  move in a typed fast function is a plain copy, since its slots carry no
  counts. The fast emitter accepts moves, so the pass never removes a
  function's fast form. [[NATIVE-OWNERSHIP]]
- **Q:** Why not a full ownership analysis? **A:** The pass stays a backwards
  walk over what it reads precisely. An unmodeled shape contributes every local
  it mentions, which can only block a move, never add one. (#1104)
- **Q:** Can a read inside a loop ever be a last use? **A:** For a local the
  body declares, yes, since the next iteration declares it again; for an outer
  local, only when the body reassigns it before any further read and no `break`
  or `continue` lies between. (#1104)
- **Q:** Why can an arm move a local another arm reads? **A:** Exactly one arm
  body runs, so a read that is last within its arm is last on that path.
- **Q:** Can a guard move a local? **A:** No; a guard that fails hands control to later arms, which may read the local, so a guard only adds what it mentions. (#1104)

## Grill Log

- **Q:** Why does a jump to a loop inside the shape not count?
  **A:** That loop catches it, so control still leaves the shape normally; only a jump to a loop outside the shape can skip what the walk reads after it.
- **Q:** What did counting every jump cost?
  **A:** Any value-position branch holding a `for` loop moved nothing, so a function that builds an array in an `else` branch it returns copied the array on every call inside the loop. `Std.Bytes.decodeHex` of 200 KB took 12.7 s natively and `decodeBase64` 15.8 s (87 s for 400 KB); with jumps scoped they take 0.02 s, 0.04 s and 0.08 s.
- **Q:** Can a guard hold a move?
  **A:** No. A guard that fails hands control to later arms, so the walk never moves a value out of a guard.
- **Q:** In what order are operands read by the walk?
  **A:** Right to left. Operands run left to right, so the last read of a local is the rightmost operand that mentions it.
- **Q:** Why export `mentioned` and `movable` rather than duplicate them in the loan lowering?
  **A:** One definition is what a move gains and what a shape names. A second copy could name a shape differently, moving a local the tail pass keeps or keeping one it moves.

## Referenced by

[[NATIVE-OWNERSHIP]] · [[Compiler Lower]]
