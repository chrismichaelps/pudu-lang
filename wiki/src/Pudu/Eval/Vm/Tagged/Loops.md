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
- `guardAliases` runs before every loop form as a first guess. For each aliasing pair from `aliasedNames` in
  [[Eval Vm Tagged Reason]] whose holder is an aggregate, the holder and its source are borrowed before the body
  is lowered. `withTurns` finds the sharing and the kinds the guess misses; see the section below.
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

Resolved 2026-12-25.

- **Q:** Why is an element read out of an array marked as held twice? **A:** The element's storage is the array's own. Without the mark, a write to the loop name would change the element inside the array it came from, and the next turn would read that change.

## Left-out parts and the fixed point (#1411)

- `withTurns` clears `tSkipped` before it lowers the loop and restores the caller's value when the loop is done. Each lowering that `nextTurn` asks to repeat is lowered again from the state it gives, even when it left a part out.
- The loop is refused when the last lowering left a part out and `nextTurn` asks for no further lowering. A lowering that left a part out is therefore never the one that runs.

Resolved 2026-12-25, refs #1411.

- **Q:** Why not guess the kind from the declared type? **A:** The engine plans from the values a loop finds, and a declared type is not at hand there. The kind a turn fills is the kind the next lowering reads, so the values already give it.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[VM-COVERAGE]] · [[src/Pudu/Eval/_MOC]]

## Elements read from an array

An element that `for` reads out of an array is held twice: its register and the array's slot share storage. Only an
element whose kind shares storage is marked, and the mark makes a write to the loop name copy first, so the array the
element came from keeps its value.

## Turns and reclaim (#1360)

Each loop turn opens a turn before the loop's head and closes it where the turn ends and where `continue` lands. A turn whose body takes memory and writes no container is given back with ARENA_MARK and ARENA_RESET; any other turn keeps its memory, and its reserved instruction becomes a jump to the next one. See [[Eval Vm Tagged Reclaim]].
## Sharing and kinds a turn leaves

- `withTurns` lowers the loop once, then asks `nextTurn` in [[Eval Vm Tagged State]] how the next turn begins. When the
  turn leaves a register shared that the loop began with owned, or fills a kind the loop began without, the loop is
  lowered again from that state. The shared registers are borrowed for the whole loop, and the filled kinds are known
  from the first instruction. It stops when a lowering changes neither.
- Sharing: a turn begins with the sharing the turn before it left. The first lowering did not assume that sharing, so the
  second lowering starts with those registers shared, and each write in the body is planned as a copy, or as a guarded copy when the second lowering gives the register a guard
  (#1415, see Guards across turns below).
- Kinds: a name that begins empty, such as an empty array or `None`, is filled later in the body. An instruction before
  the fill reads it with the unfilled kind, so a copy taken on a later turn holds `()`. The second lowering starts with
  the filled kind, so that read is planned for the kind the turn fills in.
- Each lowering adds at least one register from the finite set the loop began with, or fills part of a kind. Sharing
  only grows over that set and a kind only gains parts, so the repetition stops.
- `guardAliases` is now only the first guess. It borrows the aliases the body states plainly, which saves the second
  lowering in most loops. The lowering that follows still catches what the guess misses.

Resolved 2026-12-25.

- **Q:** Why lower the loop again rather than borrow every aggregate a loop can reach? **A:** Borrowing every
  aggregate would copy storage that no turn shares, and turn ordinary in-place writes into copies. A second lowering
  adds only what a turn was seen to leave shared.
- **Q:** Why is a loop lowered again rather than trusted after one lowering? **A:** A sharing made late in a body, such
  as a call that returns its argument, is visible only after the body has been lowered. The turn that follows must
  start with it, so the loop is lowered with that sharing from the start.
- **Q:** Why must a kind filled late reach the first instructions of the loop? **A:** The first lowering planned those
  reads with the kind the name began with. Only a second lowering that starts with the filled kind plans them for the
  value the next turn actually holds.

## Element read with its mark

An element that `for` reads out of an array is read with `keptItem`, from [[Eval Vm Tagged State]]. An element whose kind
shares storage is read with KEEP_ITEM, which clears the mark on its slot, and any other element with ARRAY_GET. The
element register is held twice as described above.

## Guards across turns (#1415)

- The second lowering of a loop starts with a guard for each register that the first lowering copied and that the loop began
  with (see `nextTurn` in [[Eval Vm Tagged State]]). Each guard is set to zero before the loop's first turn and holds until the
  loop ends. [[Eval Vm Tagged Aggregate]] emits the guarded write.
- `withTurns` restores the caller's `tGuards` when the loop is finished, so a guard made for a loop is not seen by the code after
  it.
- The repetition stops when a lowering adds no guard, under the same argument as above: each lowering adds a guard for a register
  of the set the loop began with, or changes nothing.

Resolved 2026-12-26, refs #1415.

- **Q:** Why is the guard made in a second lowering and not in the first? **A:** The copies a turn makes are known only once the
  body has been lowered, as the sharing is. The next lowering starts with them, so a write in the next turn is planned with the
  guard from its first instruction. Rejected: a copy at every write.
- **Q:** Why does the guard end with the loop? **A:** A guard follows the storage of one loop. The code after the loop is planned
  from the state the loop began with, so it has no guards.

## Copies of an inner loop across turns (#1416)

- `withTurns` ends a loop with `outOfLoop`. The guards of the loop are dropped, and the registers they guarded are copied
  once for the loop as a whole. A loop around this one sees those registers as copied, so its second lowering guards
  them itself. The array is then copied once for all turns of the outer loop, not once per inner loop. See
  [[Eval Vm Tagged State]].
- The element that `for` reads from an array is named with its element kind through `tNaming`, as in
  [[Eval Vm Tagged Aggregate]].

Resolved 2026-12-26, refs #1416.

- **Q:** Why does the guard of an inner loop move outward and not end with the inner loop? **A:** The registers stay in
  `tCopied` after the inner loop ends, so the next lowering of the outer loop gives each of them a guard. Without that the
  outer loop would copy the array again on every turn of the inner loop.
