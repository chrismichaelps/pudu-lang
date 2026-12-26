---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Reason.hs"
fidelity: Active
layer: 5
grammar: "[[grammar/haskell]]"
tags: [module, runtime, diagnostics, vm]
aliases: [Eval Vm Tagged Reason]
---

# Eval Vm Tagged Reason

## Purpose and interface

Layer 5 syntactic scan that names the reason a region fell back to the evaluator. It is consulted only
while `pudu explain` is counting, so ordinary runs pay nothing for it. It imports [[Eval Vm Tagged Kind]].

## Reasons

When a region falls back, the kernel tallies `vm fallback: <reason>`. The reason is one of two:

| Reason | Source |
|---|---|
| a named binding whose value does not classify | the binding's kind, from classification |
| the first construct outside the region grammar | a syntactic scan of the loop body |

The scan returns the first construct found in source order. It does not change the planner's result.

A labelled `while let` is the one `while let` form the scan names, as `labelled loop`. An unlabelled `while let`
is lowered and is not a reason.

## Assignment scan

`expressionAssigns` is exported. It reports whether an expression assigns a name anywhere inside it. It
covers every subexpression: calls, members, indices, tuples, arrays, records, branches, loops (`while let` included), and ranges.
[[Eval Vm Tagged State]] uses it to decide whether an earlier operand must be held in a fresh register. [[Eval Vm Tagged Aggregate]] uses it through `settled` to leave a write in place to the evaluator when its index, key or value assigns a name.

## Walk and aliasing

Assignment and read scans share one generic walk, `walkBlock` and `walkExpression`, driven by a `Visit`
record. The record holds two collectors: what an assignment contributes, and what a binding's value contributes.
`assignedNames` and `expressionAssigns` are that walk with the assigning visit. Only a plain `=` is an assignment here: a compound assignment is written as `=` by [[Syntax Compound]] before the engine sees it, so the walk has no compound operator to match.

`aliasedNames :: Located Block -> Set (Text, Text)` returns the (holder, source) pairs a block may make share
storage. It covers a whole `=` assignment of a name, field, or element to a name, and a binding that copies a
whole name. [[Eval Vm Tagged Loops]] borrows these pairs for the body of each loop.

## Read sets

`readsOf` and `readsOfBlock` are defined in this module. They were moved here from [[Eval Loop Kernel]], which
imports them through the [[Eval Vm Tagged]] facade that re-exports them. They return the names an expression
or block reads, which the kernel snapshots before a region runs.

They cover:

| Construct | Reads counted |
|---|---|
| tuples and arrays | each element expression |
| records | each field expression in a construction, and the base name of a field read |
| `if let` | the subject expression, the then block, and the else branch when one is present |
| `match` | the scrutinee, and each arm's guard and body |
| `while let` | the subject expression, and the body's reads minus the pattern's binders |
| `return` | the returned expression |

A pattern's own binders are not reads in either case. A name introduced by a pattern is not an outer name,
so it is left out of the snapshot.

## Invariants

- The scan is a pure function of the syntax. It reads no runtime state.
- The planner's `Maybe` result is the same with or without the scan.

## Dependencies and consumers

Requires [[Eval Vm Tagged Kind]]. Consumed by [[Eval Loop Kernel]], [[Eval Vm Tagged]], [[Eval Vm Tagged Emit]], and [[Eval Vm Tagged Convert]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why a syntactic reason scan instead of threading reasons through every emitter? **A:** It keeps
  the emitters' contract (`Maybe`) and costs nothing outside `pudu explain`. Threading reasons through
  each emitter would change every return type for a diagnostic that most runs never read.

## Tuple parts and array items (#1408, #1409)

The lowered array methods list `first` and `last` as well as `at`, so a fallback that names an array read names the same methods the lowering accepts (#1408).

## Float functions (#1418)

A call to a lowered name is not named as a fallback reason, and only its arguments are scanned. The lowered names are the built-in constructors, `charFromCode`, every float kernel except the fused multiply-add, and every numeric method except `IntPow`, `IntToTextRadix` and `FloatToTextFixed`. See [[Eval Vm Tagged Numeric]].

## Referenced by

[[Eval Vm Tagged]] · [[Eval Loop Kernel]] · [[src/Pudu/Eval/_MOC]] · [[Eval Vm Tagged Numeric]]

## Resolved Grill Log (#1216)

- **Q:** Why one generic walk for assignments and aliasing? **A:** The assignment scan and the alias scan visit the
  same subexpressions. A single walk parameterised by a `Visit` record keeps them from drifting, and the
  assignment scan is the walk with the assigning visit.
  **Status:** resolved, refs #1216.

## Array methods (#1212)

`pop` joins the lowered array methods. The assignment shape it accepts is described in
[[Eval Vm Tagged Aggregate]].

## Carried sums (#1351)

- A binding whose sum is not carried records a reason. `pudu explain` names that binding and says it is not carried.

## Bytes at an index (#1354)

`at` joins the lowered method names, so a `bytes.at(i)` call is not a reason for fallback.

## Variant parts

- `value?` gives no reason of its own. Its reason is the reason of its operand.
- A `let` with a pattern is walked like a `let`: its right-hand side is read first, and the names its pattern binds are bound for the rest of the block.

## Conversion call (#1405)

`convertName` is the name `convertInteger`, and `convertedTo` returns the integer kind of a callee written as
`convertInteger[T]`, or `Nothing` for any other callee. Both are exported. [[Eval Vm Tagged Emit]] uses `convertedTo` to
choose the conversion lowering in [[Eval Vm Tagged Convert]]. The scan of this module uses the same pair, so a
fallback that the conversion causes names the call the lowering declined.

Resolved 2026-12-25, refs #1405. The recognition lives here, not in the lowering, so that the lowering and the
reason scan name the same calls (see [[Eval Vm Tagged Convert]]).

## Root name

`rootName` is exported. It returns the name at the root of a chain of field and element steps, and `Nothing` for any other
expression. [[Eval Vm Tagged Aggregate]] uses it to tell whether a read starts from a name in the layout, and the
assignment scan of this module uses it for the holder of each assignment.

## Characters (#1413)

A call to a function named `charFromCode` is not a fallback reason of its own. Only its argument is scanned. The check is
by name, so it applies whatever the name is bound to. The method name `code` joins the lowered method names, so a
`.code()` call is not a reason whatever its receiver is.

## Characters (#1413)

A call to a function named `charFromCode` is not a fallback reason of its own. Only its argument is scanned. The check is
by name, so it applies whatever the name is bound to. The method name `code` joins the lowered method names, so a
`.code()` call is not a reason whatever its receiver is; [[Eval Vm Tagged Aggregate]] lowers it only for a character.

## Returns and `?` in loops (#1406)

A `return` is no longer a fallback reason of its own. `ReturnStatement answer` gives the reason of its answer expression,
or none for a bare return, so a loop that returns is lowered for the return and a fallback names only what the
returned expression needs. A `?` keeps the reason of its operand. The return lowering is in [[Eval Vm Tagged Emit]].
