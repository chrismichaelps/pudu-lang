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
so the rebinding does not reach the value as read. For an aggregate, both registers are borrowed, since
they share storage. Callers in [[Eval Vm Tagged Emit]], [[Eval Vm Tagged Aggregate]], and
[[Eval Vm Tagged Call]] use it for binary operands, index receivers, method receivers, and inlined call
arguments. The later-operand check is done by `expressionAssigns` in [[Eval Vm Tagged Reason]].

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

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[src/Pudu/Eval/_MOC]]

## Inlined callees (#1212)

`TState` has a field `tInlined` that lists each called name the plan inlined, paired with that closure's
body span. The finished `TaggedRegion` carries the same list as `trInlined`. [[Eval Vm Tagged Call]] appends
to the list when it inlines a call, and [[Eval Vm Tagged]] checks it when a cached plan is reused. Resolved
2026-12-15, refs #1212: recording the body span, not only the name, lets the check reject a different
closure bound to the same name.
