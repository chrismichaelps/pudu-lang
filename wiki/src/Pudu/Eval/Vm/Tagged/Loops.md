---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Loops.hs"
fidelity: Active
layer: 3
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Loops]
---

# Eval Vm Tagged Loops

## Purpose and interface

Layer 3 emitters for the loops nested inside a tagged region: `loop`, `while`, `while let`, `for` over an integer range
(`low..high` and `low..=high`), and `for` over an array. Each emitter takes the [[Eval Vm Tagged State]] planner
state and the [[Eval Vm Tagged Emit|Emitter]] record, so it can emit a body through the same expression and
statement code the region uses, without importing [[Eval Vm Tagged Emit]] itself.

```haskell
emitLoop :: Emitter -> Layout -> Span -> Located Block -> TState -> Evaluator (Maybe TState)
emitWhile :: Emitter -> Layout -> Span -> Located Expression -> Located Block -> TState -> Evaluator (Maybe TState)
emitForRange :: Emitter -> Layout -> Span -> Maybe Text -> Located Expression -> Bool -> Located Expression -> Located Block -> TState -> Evaluator (Maybe TState)
emitForArray :: Emitter -> Layout -> Span -> Maybe Text -> Located Expression -> Located Block -> TState -> Evaluator (Maybe TState)
whileLetBody :: Span -> Located Pattern -> Located Expression -> Located Block -> Located Block
```

`Nothing` means the loop is not emitted and the whole region is refused. The caller then falls back as
described in [[Eval Vm Tagged Reason]].

## Algorithm and invariants

- Every loop runs inside its own loop scope (`withLoopScope`). Its `break` and `continue` patch lists are
  local to it, so an inner loop cannot patch a jump that belongs to an outer one.
- Range loops pick their compare and add opcodes from a const table keyed by the integer kind of the bounds
  (`rangeOps`). Signed kinds use the signed compare and add. `UInt64` uses the unsigned compare and the
  unsigned add, so values above the signed maximum order correctly.
- The bounds must have the same kind. Mixed kinds are refused.
- An exclusive range tests the index against the end before the body and steps after it.
- An inclusive range tests for equality with the end after the body and before the step. The step therefore
  never runs past the last value, so the increment cannot overflow the kind's maximum.
- A `for` over an array reads the array's length once, before the loop, as the evaluator walks the array it
  was given.
- A `for` over an array is refused when its body assigns the iterated name. The check applies to a plain
  name only (a single segment). A body that reassigns the name would make the VM and the evaluator walk
  different arrays.
- The range loop's index is bound to the loop variable in the body layout. The name is shadowed only inside
  the body.
- `guardAliases` runs before every loop form. For each aliasing pair from `aliasedNames` in [[Eval Vm Tagged Reason]]
  whose holder is an aggregate, the holder and its source are borrowed for the whole body. The body runs again
  after the sharing, so an in-place write on the next turn would land in storage the other name still reads.
- `while let P = s { body }` is built by `whileLetBody` as a block holding `if let P = s { body } else { break }`,
  and `emitLoop` lowers that block. Each turn re-tests the subject, `continue` returns to that test, and `break`
  leaves the loop. A labelled `while let` is not built here; the region refuses it (see [[Eval Vm Tagged Reason]]).

## Failures and negative logic

A bound whose kind is not a classified integer, a mixed-kind range, an iterated name assigned in its body,
and any unsupported body statement refuse the loop and, with it, the region. No partial loop is emitted.

## Dependencies and consumers

Requires [[Eval Vm Tagged Isa]] for opcodes, [[Eval Vm Tagged Kind]] for `intSpec` and `TaggedKind`,
[[Eval Vm Tagged State]] for the planner state and `withLoopScope`, and [[Eval Vm Tagged Reason]] for
`assignedNames`. Consumed by [[Eval Vm Tagged Emit]], which dispatches each loop form to the emitter here.

## Resolved Grill Log

- **Q:** Why not emit loops inside [[Eval Vm Tagged Emit]]? **A:** Loops need the statement and expression
  emitters to emit their bodies. Placing them in the layer that imports `Emit` would close a cycle, so they
  sit at layer 3 and receive the `Emitter` record instead. The module graph stays acyclic.
- **Q:** Why is the range compare chosen from a table? **A:** The signed and unsigned forms differ only in the
  opcodes chosen. A table keyed by the integer kind keeps one emitter for every width and avoids a per-kind
  branch chain.
- **Q:** Why test the end before stepping in an inclusive range? **A:** Stepping after the last value of
  `UInt64::MAX` or `Int64::MAX` would overflow. Testing for equality with the end first means the step is
  never executed after the last value.
- **Q:** Why refuse an array loop whose body assigns the iterated name? **A:** The length is read once and the
  elements are read from the array the loop started with. The evaluator walks the array it was given, so a
  reassignment in the body would make the two runs disagree.
- **Q:** Why scope `break` and `continue` per loop? **A:** Each loop owns its patch lists. Nested loops then
  stay inside the region and inside the ARM64 JIT, as described in [[Eval Vm Tagged]].
- **Q:** Why desugar `while let` into `if let` inside a `loop` instead of emitting new VM code? **A:** The `loop`
  and `if let` lowerings already exist and already carry the meaning a `while let` needs. Desugaring keeps one
  meaning for both forms and adds no opcode or branch to the planner, so the VM and the evaluator read one program.

- **Q:** Why borrow aliased aggregates for the whole body of a loop? **A:** A `let` or assignment inside a loop can
  make two names share storage on one turn, and the next turn writes in place. Borrowing the holder and its source
  for the whole body keeps every write on a copy, so the VM and the evaluator agree across turns.
  **Status:** resolved, refs #1216.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[VM-COVERAGE]] · [[src/Pudu/Eval/_MOC]]

## Turns and reclaim (#1360)

Each loop turn opens a turn before the loop's head and closes it where the turn ends and where `continue` lands. A turn whose body takes memory and writes no container is given back with ARENA_MARK and ARENA_RESET; any other turn keeps its memory, and its reserved instruction becomes a jump to the next one. See [[Eval Vm Tagged Reclaim]].