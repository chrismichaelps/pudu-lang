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

Resolved 2026-12-25.

- **Q:** Why are the arguments of a self call borrowed after it when the call answers one of them? **A:** The answer may be the argument's own storage. The caller then holds it twice, so an argument the answer may share stays borrowed after the call and a later write copies first.

## Float functions (#1418)

`emitArgs` is now exported. [[Eval Vm Tagged Numeric]] uses it to lower the arguments of a kernel or a method with the same rules as an inlined call.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[src/Pudu/Eval/_MOC]] · [[Eval Vm Tagged Numeric]]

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

An aggregate argument of an inlined call shares the caller's register. `entering` pins each such register through
[[Eval Vm Tagged State]] while the body is lowered, and `leaving` releases the pins. The inlined call and `emitCallInto`,
whose answer goes back to its own argument, both go through `entering` and `leaving`. A write inside the body to a
pinned argument declines, because the caller's name reads the same storage.

Resolved 2026-12-15, refs #1216: the pins end on leave, so the caller's later writes are planned as before.

## Lowered call trace (#1336)

When a call is lowered in place, `tWithin` gains the callee's name and call site for the instructions of its body, and the list is restored on return. A faulting instruction in that body therefore reports the calls around it.

## Carried sums (#1351)

- A carried sum passed to or returned from a call uses its one slot, as the other scalar kinds do.
- A method of a carried sum is lowered in place unless it takes a parameter exclusively. The sum is copied into its slot, so a method that changes it would change the copy, and such a method is not lowered.

## Body scope (#1353)

- A called body lowered in place reads each of its names in the scope where the function was declared, not in the scope of the loop that calls it.
- A self-calling function is planned in its declaring scope as well.
- A kept plan records each inlined name with the names its body calls, and checks each of those names in its own scope when the plan is reused.
- A name equal to the function being planned counts as a self call only when it means the same body in that scope.

Resolved 2026-12-25, refs #1353.

- **Q:** Why check nested names in their own scope rather than drop them from the check? **A:** Two closures can share a body and capture different functions, so the body alone does not settle what it calls.

## Constants of a called body (#1356)

- A name in a called body that is neither a parameter nor a local is read in the scope where the function was declared. When it holds a `Bool`, an integer of 64 bits or fewer, a 64-bit `Float`, or a text, it becomes a constant of the plan.
- The rule applies only when the body has a declaring scope of its own (`tScoped` in [[Eval Vm Tagged State]]). Without one, the name could be a binding that the enclosing loop itself changes, so it is read as a binding and never as a constant.
- Each such name is recorded with its value as a `Held` entry of `Inlined`. `inlinedStill` compares the entry with what the name holds on a later entry. A `Float` is compared by its bits, so a not-a-number and a negative zero are compared as the values they are. A different value fails the check, and the plan is made again.
- A function that calls itself is planned with the same rule, in its declaring scope.

Resolved 2026-12-25, refs #1356.

- **Q:** Why record the value and not only the name? **A:** A name can hold a different value on a later entry of the same loop, for example after the declaring scope rebinds it. A plan that embedded the first value would then answer with it. The recorded value lets the check see the change and replan.
- **Q:** Why compare floats by their bits? **A:** Equality on `Float` treats a not-a-number as unequal to itself and two zeros of different sign as equal. Comparing bits keeps the check exact, so a changed constant is always seen.

## Answers that share storage

- An inlined body whose answer is an array or record marks the answer register and its source register as shared
  through `borrow`, because the answer may be the argument itself. A scalar or text answer is copied and marks nothing.
- The aggregate arguments of the call are lent with `lend` on entry, so they are shared only while the body is lowered.
- Leaving the call gives back the lent registers that were not shared since. An argument that the answer now shares
  therefore stays borrowed after the call. [[Eval Vm Tagged State]] describes both sets.
- A self call answers its result held twice. Unless the answer is a copied kind, each argument of a kind that shares
  storage is borrowed after the call, because the answer may be one of them.

Resolved 2026-12-25.

- **Q:** Why not give back every lent register on leave? **A:** The answer may be a value that a caller name now
  holds. Returning its storage to the caller's writes would let a later write change the answer the caller reads.

## Variant parts

- The answers of a body are joined with `joinKind` as they are met. A body that answers a variant with a pending part on one path and a known part on another takes the known kind.
- A self call checks each argument by `joinKind` against its parameter's kind. An argument may leave pending a part that its parameter was planned with, but not the other way round.
- A declared sum's constructor takes any number of arguments through `emitVariant`.

## Relying on inlined callees (#1406)

A called body's record of the names it read is added with `relying`, so a name read more than once is recorded once.
A bare `return` is never lowered inside a called body: the lowering records bare returns only for the loop, not for the
calls it is within.

## Recorded names and body spans (#1421)

`bodySpan` is exported, so [[Eval Vm Tagged Aggregate]] can record an in-place lowering of an array writer with the same span the call path uses. `recorded` now adds the body's entry through `relying`, so a body inlined twice adds one entry. A constructor held by a name, such as `make(i)` where `make` is `Left` or `Right`, is recorded as `Held` when the variant is emitted through [[Eval Vm Tagged Emit]]'s variant path.

Resolved 2026-12-26, refs #1421: the reuse check must see every name a cached plan depends on, including a constructor passed as a function value, because a loop that calls `run(Left)` and later `run(Right)` shares one plan shape.

## Assignment into the same name (#1424)

`emitCallInto` lowers `nm = f(…, nm, …)` for an array or map `nm` with the parameter that receives `nm` standing for `nm`
itself. The body is planned into the caller's register, and its answer is assigned to `nm` in each branch. A branch that
answers the parameter leaves `nm` as it is. What `nm` held is not read after the call, so the body may change it where it
stands. The lowering is refused, and the call is lowered as any other, when the body returns early, when a block of the
body declares the parameter's name again, when another argument assigns, when `nm` appears more than once among the
arguments, or when the function is the one being planned.

Resolved 2026-12-26, refs #1424.

- **Q:** Why must a body with an early return be lowered as any other call? **A:** An early return leaves the body before the
  assignment in each branch is reached, so the answer would not be written back to `nm`.
- **Q:** Why refuse a redeclared parameter name? **A:** A later `let` of the same name means another value, and assigning the
  answer to `nm` would then write a value the program does not name.
