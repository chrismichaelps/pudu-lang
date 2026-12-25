---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Call.hs"
fidelity: Active
layer: 3
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Call]
---

# Eval Vm Tagged Call

## Purpose and interface

Layer 3 inlining of pure free-function and nominal-method calls inside a tagged region. The call body is
planned into the caller's register file, so no call frame is allocated. It imports
[[Eval Vm Tagged State]], [[Eval Vm Tagged Arith]], and [[Eval Vm Tagged Kind]].

## Behavior

- Inlining is bounded by `maxInlineDepth = 4`.
- An inlined call may return any kind, including a record. Before #1212 an inlined call could return only
  a scalar.
- Inlined call arguments go through `holdAcross` ([[Eval Vm Tagged State]]).
- The result is joined with the destination's kind through `joinKind`.
- Early `return expr` statements in the body become moves into the result register followed by jumps to
  the end of the inlined body.
- A call whose argument kinds do not classify is refused and the region falls back.

## Invariants

- An inlined body reads only its parameters and the region's registers, so it has no effects.
- The depth bound is the same as the boxed kernel's, so a deeper call is refused rather than run partly.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]], [[Eval Vm Tagged Arith]], and [[Eval Vm Tagged Kind]]. Consumed by
[[Eval Vm Tagged Emit]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212. No design Grill Log entry is specific to this module; the result-kind
rule follows from the record-result rule in [[Eval Vm Tagged Aggregate]].

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[src/Pudu/Eval/_MOC]]

## Recording and revalidating inlined callees (#1212)

`emitInlinedCall` records an `Inlined` entry in `tInlined` when it inlines a call. The entry holds `Reached`, which
is `ByName` for a call through a name in scope or `ByMethod` for a method reached by its key, then the body's span,
then the names that body calls, which are recorded in its own scope. `inlinedStill` checks that each recorded
reach still resolves to the same non-recursive closure body, reading the nested names in the scope of that body. It runs when a cached
plan is about to be reused, through [[Eval Vm Tagged]] `taggedPlanHolds`. A name that now resolves to another
body fails the check, so the plan is rebuilt. See [[Eval Loop Plan Cache]].

## Self calls (#1212)

`emitSelfCall` lowers a call to the function being planned. It checks that each argument's kind equals the
kind of the frame's parameter, and refuses the call otherwise. It then allocates the answer register and emits
placeholders: one move per argument, one move per shared constant, and the CALL. [[Eval Vm Tagged Function]]
fills the placeholders once the frame width is known, so the callee's window starts at that width. The
call's answer kind is the kind the plan assumed for the result.

Resolved 2026-12-15, refs #1212: the arguments and the shared constants are moved in before the CALL, because
the callee reads its parameters from the first registers of its own window and the constants from the same
registers in each frame.

## Pinned call arguments (#1216)

An aggregate argument of an inlined call shares the caller's register. `emitInlinedCall` pins each such register
through [[Eval Vm Tagged State]] while the body is lowered, and releases the pins on leave. A write inside the body to
a pinned argument declines, because the caller's name reads the same storage.

Resolved 2026-12-15, refs #1216: the pins end on leave, so the caller's later writes are planned as before.

## Body scope (#1353)

- A called body lowered in place reads each of its names in the scope where the function was declared, not in the scope of the loop that calls it.
- A self-calling function is planned in its declaring scope as well.
- A kept plan records each inlined name with the names its body calls, and checks each of those names in its own scope when the plan is reused.
- A name equal to the function being planned counts as a self call only when it means the same body in that scope.

Resolved 2026-12-25, refs #1353.

- **Q:** Why check nested names in their own scope rather than drop them from the check? **A:** Two closures can share a body and capture different functions, so the body alone does not settle what it calls.
