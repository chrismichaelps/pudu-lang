---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Emit.hs"
fidelity: Active
layer: 4
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Emit]
---

# Eval Vm Tagged Emit

## Purpose and interface

Layer 4 expression and statement emission. It dispatches each construct to the layer-2 and layer-3
modules and ties the `Emitter` knot described in [[Eval Vm Tagged State]]. It imports every layer below it.

## Entry points

| Function | Role |
|---|---|
| `emitExpr` | one expression to a register and kind |
| `emitStmtExpr` | an expression used as a statement |
| `emitBlock` | a block, including its return value and declarations |

Binary operands, index receivers, method receivers, and inlined call arguments go through `holdAcross`
([[Eval Vm Tagged State]]).

A non-empty `TupleExpression` lowers through `emitTuple` in [[Eval Vm Tagged Aggregate]]. An empty tuple
does not lower here and the region is refused.

`emitBlock` returns any kind for an inlined call, not only scalars. A `let` whose value is an aggregate name
that is not freshly built takes its own register, filled with a MOV from the source. Both registers are
borrowed, so neither name mutates the shared storage in place (see [[Eval Vm Tagged Aggregate]]).

An unlabelled `while let` statement inside a region lowers through `whileLetBody` and `emitLoop`, both from
[[Eval Vm Tagged Loops]]. A labelled `while let` has no lowering here, so the region is refused.

## Calls to the function being planned (#1212)

A call whose single-segment name equals `selfName` in `tSelf`, and that does not shadow a layout name, lowers
through `emitSelfCall` in [[Eval Vm Tagged Call]]. That check runs before inlining is tried, so the recursive
call is never inlined into its own body. Other calls keep the order described above.

Resolved 2026-12-15, refs #1212: the self-call case comes first so that a recursive call becomes a new frame
of the region, not a copy of the body inlined into it.

## Conversion calls (#1405)

A call with one argument whose callee `convertedTo` reads as `convertInteger[T]`, and whose name is not in the layout,
lowers through `emitConvert` in [[Eval Vm Tagged Convert]]. The case runs before the self-call case. A call that
the conversion lowering declines is not retried as an inlined call, so it falls back as a whole.

## Assignment

An assignment to a record-kinded name joins the assigned kind with the name's kind. Record assignment is
accepted when the joined kind is a record.

`isFresh` marks a record literal, a tuple literal, and an array that is `[]` or has a computed item as fresh aggregates.
A `let` or an assignment of a fresh aggregate takes its register without a borrow mark, because the value is built anew
on every run. An array literal whose items are all constants lowers as a constant. Any other array literal lowers through
`emitArray` in [[Eval Vm Tagged Aggregate]]. A `return` of a nested kind is held twice before it moves into the result register.

## Invariants

- The emitters are the only place where constructs are dispatched. A construct outside the region grammar
  returns `Nothing` and the planner reports it.
- Every emitted expression has a kind, so a register's kind is known when it is read.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]], [[Eval Vm Tagged Arith]], [[Eval Vm Tagged Call]],
[[Eval Vm Tagged Branch]], [[Eval Vm Tagged Aggregate]], [[Eval Vm Tagged Path]], [[Eval Vm Tagged Convert]], and [[Eval Vm Tagged Kind]].
Consumed by [[Eval Vm Tagged]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212. No design Grill Log entry is specific to this module. The aliasing rule
it enforces is recorded in [[Eval Vm Tagged Aggregate]].

- **Q:** Why does a `let` of an aggregate name get its own register instead of reusing the source's?
  **A:** A shared register made the new name change when the source was reassigned, so arrays rotated through
  a `let` shared writes. The copy gives each name a register, and both are borrowed so neither writes in place.
  Loop bodies borrow the same pairs for the whole body (see [[Eval Vm Tagged Loops]]).
  **Status:** resolved, refs #1216.

Resolved 2026-12-25.

- **Q:** Why does an array literal with a computed item get its own register rather than the constant path? **A:** A constant array is loaded as one value. An array built from computed items is built anew on every run, so the planner may change its storage in place without touching any other holder.

## Float functions (#1418)

A call whose name is a float kernel, and which the layout does not hold, is passed to `emitKernel` in [[Eval Vm Tagged Numeric]] before the inlined-call branch is tried. A kernel that declines falls back as before. Its instruction is named by [[Eval Vm Tagged State]] `tNumbered`.

## Referenced by

[[Eval Vm Tagged]] · [[src/Pudu/Eval/_MOC]] · [[Eval Vm Tagged Numeric]]

## Carried sums (#1351)

- A constructor lowers to the variant instruction.
- A bare variant name and a constructor call are resolved when the plan is made, to the constructor they name at that time. A kept plan does not resolve them again.

## Comparisons of variants (#1354)

- A binary operator whose two operands join to a kind that `comparesByBits` accepts is emitted by the arithmetic layer, which lowers `==` and `!=` to VARIANT_EQ (71). Operands of different kinds that do not join take no lowering.

## Constants of called bodies (#1356)

- A name read from a called body's declaring scope is emitted as a constant load of its value, not as a register read, when [[Eval Vm Tagged State]] `tScoped` is set and the value is a `Bool`, an integer of 64 bits or fewer, a 64-bit `Float`, or a text.
- The emitter records the value with the name as a `Held` entry, so [[Eval Vm Tagged Call]] can check it on reuse.

Resolved 2026-12-25, refs #1356.

## Qualified names (#1358)

- A member read `Owner.name` whose owner is a capitalized name that holds nothing, and that is not a layout name, is
  looked up through [[Eval Vm Tagged Qualified]]. A scalar constant found there is emitted as a constant load and
  recorded as a `Held` entry under the path.
- A call `Owner.f(args)` inside an inlined body is lowered through [[Eval Vm Tagged Call]] under the path `Owner.f`,
  with the same owner rule. Outside an inlined body it keeps the order described above.

Resolved 2026-12-25, refs #1358.

## display and show (#1360)

A call to `display` or `show` whose argument is a value of the tagged engine is passed to `emitShown` in [[Eval Vm Tagged Text]]. Any other call stays with the evaluator, as before.

A single-argument call to `charFromCode`, whose name is not in the layout, is passed to `emitCharFromCode` in
[[Eval Vm Tagged Character]] (#1413). This arm is matched before the inlined-call arm, so a user-defined `charFromCode`
in an inlined body is not inlined; it gets `Nothing` and falls back.

## Joins to text (#1414)

A `+` whose left operand is a text is passed to `emitTextAfter` in [[Eval Vm Tagged Text]] before the general binary arm.
The right operand is written after the left text, so a shown value is one STR_PUT instruction and a right-side join is
written part by part. Any other `+` keeps the general arm.

## Variant parts

- `value?` lowers through `emitTry` in [[Eval Vm Tagged Branch]], and a `let` with a pattern lowers through `emitLetPattern`. If either does not lower, the block is refused.
- A `Char` literal is an integer constant of kind `KindChar`.
- `None`, `Some(e)`, and a declared sum's constructors, with or without parts, are built by [[Eval Vm Tagged Variant]].

## Writes into a nested place

An `=` whose target is a chain of fields and elements is handled first. When the target is two or more steps from its
name, `emitPathGrow` is tried for a push or pop of the same place, then `emitPathAssign` for a plain store, both from
[[Eval Vm Tagged Path]]. A one-step field or element target tries `emitPathGrow` first and falls back to the one-step
writes of [[Eval Vm Tagged Aggregate]]. A compound assignment never reaches this module: the parser has already written it as a plain `=` ([[Syntax Compound]]), so only the plain form is planned here.

Indexes of a nested place are evaluated before the value, as in [[Eval Vm Tagged Path]]. A write the planner declines
returns `Nothing`, and the statement falls back as any other construct does.

## Returns in loops (#1406)

- A bare `return` is recorded as a jump out of the loop when the state has no `tWithin` calls and no `tSelf`, and no
  answer kind has been recorded yet. A bare return inside a called body, inside a self-calling function, or after a valued
  return is not lowered and falls back as a whole.
- A `return e` copies the value of `e` into the answer register and records a jump out. The kind of the value is joined
  with the kind of the earlier returns. The lowering declines when the value's kind is a map or is still pending: the test that admits a
  returned kind is false for those two kinds and true for every other kind, scalars included.
- `?` on an `Option` or a `Result` is lowered by [[Eval Vm Tagged Branch]] through the same answer register. See
  [[Eval Vm Tagged]].


## Left-out parts (#1411)

- `emitBlock` reads each statement through `one`. A statement that does not lower is left out through `skipPart` from [[Eval Vm Tagged State]], and the block goes on with the state the statement began in. The block's result expression is left out in the same way.
- The right side of `&&` or `||` that does not lower is left out. The value of the expression is then the left operand's register, with kind `KindBool`.
- A statement left out has no instructions. The state records that it was left out, so the region is refused unless a later lowering fills the gap.

Resolved 2026-12-25, refs #1411.

- **Q:** Why does a left-out statement let the block go on rather than stop it? **A:** What follows the statement may read the kind it would have made. A later statement that shows the kind lets the loop be lowered again with it, so the rest of the block is planned now and checked on the next lowering.

## Variant read by a name (#1421)

A name read as a variant without parts is recorded as a `Held` entry through `relying` before the variant is emitted. Without the record, a loop that captured a variant by a closure would keep a plan that answers for the variant it first read. See [[Eval Vm Tagged State]] and [[Eval Vm Tagged Call]].

Resolved 2026-12-26, refs #1421.

## Call assigned to its own name (#1424)

An assignment `nm = f(…)` whose right side is a call to a function that is not a local name first tries
`emitCallInto` in [[Eval Vm Tagged Call]]. When that declines, the assignment is lowered as before. The call is tried only
after the map and aggregate writes, so their lowering is unchanged.

Resolved 2026-12-26, refs #1424.

- **Q:** Why try the call only after the special writes? **A:** A map write or an aggregate write has its own lowering that
  already handles its shape, so the call form is a fallback for the names those do not take.
