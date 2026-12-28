---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/State.hs"
fidelity: Active
layer: 1
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged State]
---

# Eval Vm Tagged State

## Purpose and interface

Layer 1 planner state: the emission buffer, register allocation, jump patching, the region record, and
the `Emitter` record. It holds the state that the emitters share, and it imports [[Eval Vm Tagged Isa]],
[[Eval Vm Tagged Kind]], and [[Eval Vm Tagged Pack]].

## Contents

| Part | Role |
|---|---|
| planner state | emitted instructions, constant slots, register map, loop scopes |
| `tRefined :: Map Text TaggedKind` | refined kinds of outer names, read by every later read and by the writeback |
| register allocation | one 16-byte slot per virtual register |
| jump patching | forward jumps and scoped `break` and `continue` lists |
| region record | the finished program, its packed inputs, and its per-instruction fault records |
| `Emitter` record | the expression and statement emitters, passed as a value |

## Refinement

A push, insert, or assignment that fixes a pending kind of an outer name writes the kind into `tRefined`.
Every later read of that name, and the writeback at region exit, use the refined kind. A name whose kind
is never fixed keeps its pending kind and is written back only if it holds no element.

## Operand holding

`holdAcross` is the entry point for an operand that must survive the evaluation of a later operand. An
operand already evaluated is moved to a fresh register when an operand evaluated after it assigns a name,
so the rebinding does not reach the value as read. For a kind that is not copied, both registers are borrowed, since
they share storage. Callers in [[Eval Vm Tagged Emit]], [[Eval Vm Tagged Aggregate]], and
[[Eval Vm Tagged Call]] use it for binary operands, index receivers, method receivers, and inlined call
arguments. The later-operand check is done by `expressionAssigns` in [[Eval Vm Tagged Reason]].

## Holding twice

`heldTwice` marks an emitted value that something else now holds too. It borrows the register when the kind is one
`sharesStorage` names, and leaves any other kind alone. A read of an aggregate out of another, a store of one into an
array, a tuple or a record, and an answer from a branch, a call or a `return` each pass their result through it. Only a
top-level value held by one name is therefore written in place.

## Emitter record

The expression and statement emitters call each other. Module imports cannot be cyclic, so the record
carries them. [[Eval Vm Tagged Emit]] builds the record and ties the knot. Every other layer sees only
the record's fields.

## Invariants

- Only this module allocates registers and patches jumps, so every instruction has one owner.
- A region record is complete before it is handed to execution.
- `tRefined` is the only place where an outer name's kind changes during planning.

## Dependencies and consumers

Requires [[Eval Vm Tagged Isa]], [[Eval Vm Tagged Kind]], and [[Eval Vm Tagged Pack]]. Consumed by every
module from layer 2 upward, and by [[Eval Vm Tagged]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why a record of emitters rather than mutually importing modules? **A:** The module graph must
  stay acyclic so each layer can be read and tested alone. The record is the single point where the
  expression and statement emitters meet.
- **Q:** Why track refinement in state rather than re-reading kinds from the program? **A:** The writeback
  must use the kind the region actually produced, which is known only after the body has been planned.
- **Q:** Why does `holdAcross` copy an earlier operand to a fresh register when a later operand assigns a name, instead of re-reading the name? **A:** Evaluation is left to right, and a name expression returns its binding's register, not a copy. A later assignment would rewrite that register, so the value already read would change. The fresh register keeps the value as it was read.

Resolved 2026-12-25.

- **Q:** Why mark the register a read lands in, and not only the source? **A:** The read register and the source name the same storage, so a write through either name would show in both. Marking the read register as held twice makes a later write copy first, whichever name the write uses.

## Float functions (#1418)

`tNumbered` rewrites the function number of the last emitted instruction, so the instruction names its function. It changes nothing when no instruction has been emitted.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[Eval Vm Tagged Path]] · [[src/Pudu/Eval/_MOC]]

## Inlined callees (#1212)

`TState` has a field `tInlined` that lists each `Inlined` entry the plan recorded: how the body was reached
(`Reached`, by name or by method key), the span of that body, and the names it calls, checked in its own scope. The finished `TaggedRegion` carries the same list as `trInlined`. [[Eval Vm Tagged Call]] appends
to the list when it inlines a call, and [[Eval Vm Tagged]] checks it when a cached plan is reused. Resolved
2026-12-15, refs #1212: recording the body span, not only the name, lets the check reject a different
closure bound to the same name.

## Function regions (#1212)

Three fields serve a function that calls itself, planned by [[Eval Vm Tagged Function]]:

- `tSelf :: Maybe SelfCall` is set while the body is planned. `SelfCall` holds `selfName` (the function's
  name), `selfParams` (the parameter kinds of the frame), `selfResult` (the answer kind assumed in this
  attempt), and `selfShared` (the registers of the shared constants, in order).
- `tCallSites :: [CallSite]` gathers each self call. A `CallSite` holds the pc of its CALL, the register that
  takes the answer, and the argument registers in order. The moves and the CALL are patched once the stride is
  known.
- `trResult :: Maybe TaggedKind` on the `TaggedRegion` record holds a function's answer kind,
  read from register 0. A loop region has none and sets `Nothing`.

Resolved 2026-12-15, refs #1212. A self call is a placeholder rather than an address because the stride is
only known once the whole body is planned. Recording each call site in the state lets the planner patch every
call after the body is planned, with the stride known.

## Pinned registers (#1216)

`tPinned :: Set Word16` holds the registers that another name or a constant reads directly. `pin` adds a register
to the set, and `isPinned` tests it. A pinned register's storage may not be replaced, so a write to it declines
rather than copying. Array constants are pinned. A `match` binding that names the scrutinee's register is pinned by
[[Eval Vm Tagged Branch]]. The aggregate arguments of an inlined call share the caller's register, so
[[Eval Vm Tagged Call]] pins them while the body is lowered and releases them on leave.

Resolved 2026-12-15, refs #1216. Pinning is a separate set rather than a kind flag, because a register can be borrowed
and still be safe to copy when no other name reads it directly.

## Lowered call trace (#1336)

`tWithin` is the list of calls the planner is inside, and `tSpans` and `trSpans` store each span with that list, so a faulting instruction of a body lowered in place reports the calls around it. Both fields keep the same bounds as the trace in [[Diagnostic Calls]].

## Carried sums (#1351)

- `fixedCarriedSums` in `Fixed` holds the table of carried sums. It is worked out once, when a type's variants are installed, and is read by every classification.
- A carried sum takes one slot. Named fields, several values, text and a type parameter are not carried.

## Declaring scope (#1353)

- The planner state holds the scope in which the body being lowered was declared, so the body's names resolve there and not in the calling loop's scope.
- Each inlined entry keeps the names its body calls, so the reuse check can test them in their own scope. See [[Eval Vm Tagged Call]].

## Declaring scope of constants (#1356)

- `tScoped` records whether the body being lowered has a declaring scope of its own. Constants are read from a called body only when it does.
- `Inlined` entries carry a `Held` form for each constant. The `Held` form stores the name and the value the plan read, and `inlinedStill` checks it on reuse. See [[Eval Vm Tagged Call]].

Resolved 2026-12-25, refs #1356.

## Open turns and text registers (#1360)

The planner state records the reserved instruction of each open turn, so the close of the turn can replace it. See [[Eval Vm Tagged Reclaim]]. A text register built by STR_OF is an ordinary register of the region, and its kind is the text kind. See [[Eval Vm Tagged Text]].
## Program buffer (#1363)

- `trProgram` is the finished program of a region as one buffer. The region record holds it, so an entry of the region does not lay its instructions out again.
- The buffer is written once, when the region is finished. Later entries read it, and no entry writes it.

Resolved 2026-12-25, refs #1363: the instructions are fixed once the plan is complete, so one buffer serves every entry, and a planner that changed them afterward would be a defect of the plan, not a case the buffer covers.

## Shared and lent registers

- `tBorrowed` holds every register whose storage another name may read, so an in-place write to it is declined.
  `tShared` holds the registers of that set whose sharing outlasts the call being lowered.
- `borrow` adds registers to both sets. Sharing made by a `let`, an assignment, or an answer that returns an
  argument lasts for the rest of the plan.
- `lend` adds registers to `tBorrowed` only. [[Eval Vm Tagged Call]] lends the aggregate arguments of an inlined
  body, so they are shared only while that body is lowered. `pin` uses `lend` as well.
- `nextTurn layout start ended` gives the state a loop's next turn begins in, or `Nothing` when one lowering is right
  for every turn. Sharing: a register that `start` had as owned and `ended` leaves shared is borrowed from the start, so
  the next turn copies before it writes. Kinds: a register that `ended` holds with a kind that `start` did not hold as
  the same kind is refined from the start, so instructions before the fill read it with the filled kind. Only
  registers that existed when the loop began are considered. [[Eval Vm Tagged Loops]] uses the result to lower the
  loop again.

Resolved 2026-12-25.

- **Q:** Why keep lent sharing apart from `tShared` instead of one set? **A:** Lent sharing ends when the body is
  left, and sharing made inside the body may not. Keeping the two apart lets the leave of a call restore the first
  kind without touching the second.
- **Q:** Why does `nextTurn` consider only registers that existed when the loop began? **A:** A register the body
  creates is local to one turn. The next turn never reads it, so sharing it or filling its kind does not change how
  the next turn is planned.

Resolved 2026-12-25.

- **Q:** Why compare kinds as well as sharing? **A:** A name that begins empty, such as an empty array or `None`, has
  no element kind at the start. Instructions before its fill read it with the unfilled kind on every turn, so a copy
  holds `()`. Comparing the kind a turn ends with against the kind it began with finds the fill, and the loop is
  lowered again with the filled kind from the start.
- **Q:** Why does the repetition end? **A:** Sharing only grows over the registers the loop began with, and a kind only
  gains parts. Each lowering either adds a register or fills part of a kind, so a lowering that changes neither
  is the last.

## Kept reads of nested storage

`keptField` and `keptItem` choose the opcode that reads a field or an element into a register that keeps it. A kind
that shares storage is read with KEEP_FIELD or KEEP_ITEM, which clears the mark on the slot. Any other kind is read with
the plain read. Each caller in [[Eval Vm Tagged Aggregate]], [[Eval Vm Tagged Branch]] and [[Eval Vm Tagged Loops]] uses
these two functions, so the choice is made in one place.

The finished program passes through `withoutOwning` from [[Eval Vm Tagged Isa]] before it is laid out. A region with no
OWN instruction has no marks to read, so its VIEW and KEEP reads are written as the plain reads.

## Resolved Grill Log (marks in the slot)

Resolved 2026-12-25.

- **Q:** Why does a mark live in the slot and not in the register? **A:** A register holds one reading of a value, and
  several registers may read one slot. The fact that matters is whether anything else points at the storage, and that
  is a fact about the slot, since the slot is the one pointer the program may write. A mark in a register would be
  copied by a move and left behind by a store into the slot, so the register and the slot could disagree. Keeping the
  mark in the slot means a store, a copy or a separation changes the one place the fact is kept. Registers never carry
  the mark, so every read through a register sees the plain kind.

## Loops that return (#1406)

- `tReturnDst` holds the answer register of a loop and the kind joined over its returns so far. `tReturnJumps` holds the
  jumps out of the loop that a return or a `?` recorded, to be patched to the return path when the loop is finished.
- `Returned` is the record a finished region carries in `trReturned`: the flag register, the answer register, and the
  answer kind, which is absent when the loop has only bare returns. [[Eval Vm Tagged]] fills it in `halted`, and
  [[Eval Vm Tagged Run]] reads it after the run.
- `relying` records an inlined name, or a name held for a constant, once per plan. It is idempotent: a name read in
  several places is one entry in `tInlined`, so a kept plan checks each name once when it is reused. The `Inlined` and
  `Reached` types derive equality for this.

## Skipped parts (#1411)

- `tSkipped :: Bool` records that a part was left out while some name held a pending kind. `initTState` sets it to `False`.
- `skipPart layout st` returns the state with `tSkipped` set when some name in the layout holds a kind that `hasPending` in [[Eval Vm Tagged Kind]] reports. Otherwise it returns `Nothing`, so a part that fails for another reason still refuses the plan.
- `finishRegion` refuses a state with `tSkipped` set, as it refuses one that reaches the program limit. A region with a left-out part is never written.
- [[Eval Vm Tagged Loops]] clears the flag before each lowering of a loop and restores the caller's value after it. [[Eval Vm Tagged Emit]] and [[Eval Vm Tagged Branch]] call `skipPart` where a part is left out.

Resolved 2026-12-25, refs #1411.

- **Q:** Why refuse a region that has a left-out part instead of emitting the rest? **A:** A left-out part has no instructions. A program run with the gap would skip work the evaluator does, so the plan is valid only when a later lowering fills the gap and no part remains out.

## Write guards (#1415)

- `tGuards` maps a register to a pair of registers: a guard, which is nonzero while the register has storage of its own, and
  a register that holds zero. `tCopied` holds the registers that `owning` copied with ARRAY_COPY because no guard was present.
- `guardFor st reg` allocates the pair, emits a MOV that sets the guard to zero into the instructions of `st`, and records the
  pair in `tGuards`. When no register is free it returns `st` unchanged, and the register keeps the plain copy at each write.
- `borrow` emits a MOV of the zero register into the guard of each register it shares, so the next write copies again. `lend`
  does not change guards. `pin` and the aggregate arguments of an inlined body use `lend`, so they leave guards as they are.
- `nextTurn` also guards each register in `tCopied` that `ended` copied, that `start` has no guard for, and that outlives the
  loop. The state it returns is `start` with these guards, and the loop is lowered again from it. `nextTurn` returns `Nothing`
  only when no register is borrowed late, no kind is filled, and no guard is added.
- `tCopied` is not restored when a loop ends. [[Eval Vm Tagged Loops]] restores `tGuards` and `tSkipped` only.

Resolved 2026-12-26, refs #1415.

- **Q:** Why a guard rather than a copy at every write? **A:** A copy at every write repeats the copy on each turn, although
  nothing has shared the storage since the last one. The guard records that a copy was made and that nothing has shared the
  storage since, so a loop copies once, and a later write copies again only after a sharing. Rejected: a copy at every write.
- **Q:** Why keep the guard in a register and not mark the value itself? **A:** A plain move copies a mark with the value, so a
  register that receives the value would claim storage of its own while it may share storage with a name still borrowed.
  Rejected: marking the value itself, because a plain move would copy the mark.
- **Q:** Why is the guard set to zero in the state the loop is lowered from? **A:** The zero must hold before the first write
  of the loop. The MOV is emitted into the instructions that precede the body, so every turn starts with the guard at zero,
  until a sharing resets it.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Loops]] · [[Eval Vm Tagged Aggregate]] · [[Eval Vm Tagged Isa]] · [[src/Pudu/Eval/_MOC]]

## Named reads, halt and loop exits (#1416)

- `tNaming kind` applies to the last instruction in the code only. A float kind sets the named float bits, an integer,
  Bool or character kind sets the named scalar bits, and any other kind changes nothing. See [[Eval Vm Tagged Isa]].
- `tHalt readBack more` emits HALT with `dst` set to `readBack` and `src1` set to `more`. The encoding and its meaning
  are in [[pudu_vm_isa]]. A region that returns a value names the registers below `max (Map.size layout) (value + 1)`
  and the register that records whether the region returned. A region that does not return names the registers below
  `max 1 (Map.size layout)`, and `src1` is 0.
- `outOfLoop before ended` is the state after a loop begun in `before`. Its guards are the guards of `before`, so a guard
  made inside the loop ends with it. The registers those guards were for join `tCopied`, so the loop around this one
  guards them itself. [[Eval Vm Tagged Loops]] calls it when a loop ends.

Resolved 2026-12-26, refs #1416.

- **Q:** Why must a halt name the registers it reads back? **A:** A region's result is the registers the caller reads. The
  compiled code stores only those words at the end, so the halt names them and nothing else is written back.
- **Q:** Why do the guards of an inner loop pass to the loop around it? **A:** The inner loop's copy is made once for its
  turns. Passing the registers to the outer loop lets it copy once for all of its turns, instead of once per inner loop.

## Relied-on names (#1421)

`relying` records an `Inlined` entry in `tInlined` once: a second read of the same name by the same body adds nothing. `Inlined` and `Reached` derive `Eq` for this check. A plan reused later is valid only while every recorded name still holds what the plan read, so each lowering that reads a name of the caller's scope must record it through `relying`. See [[Eval Vm Tagged Call]] and [[Eval Vm Tagged Aggregate]].

`Held` now covers a variant as well as a scalar. A variant read by a name, such as a captured sum held in a closure, is recorded this way, and the check on reuse compares the value the plan read.

Resolved 2026-12-26, refs #1421: a name is recorded once, since the reuse check tests the recorded set and a repeated entry would only repeat the same test. The record is the set of names the plan relies on, not the set of names read, so a name read by a body that is never lowered in place is not recorded.
