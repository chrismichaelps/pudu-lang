---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Frontend/Syntax/Dropped.hs"
fidelity: Active
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
tags: [module, syntax]
aliases: [Syntax Dropped]
---

# Syntax Dropped

## Purpose and interface

`dropped`, `droppedResult` and `droppedBody` rewrite the parsed tree so that a value nothing reads is dropped. They are called by the statement parser, the control-flow parsers, and the function parsers.

- `dropped` is applied to an expression in statement position. An `if` with `else`, an `if let` with `else`, a `match` and a block have each branch rewritten.
- `droppedResult` is applied to a block whose value a construct drops: the body of a loop, the taken value of an `if` without `else`, and the body of `comptime for`.
- `droppedBody` is applied to the body of a function, function literal, or short lambda declared `-> ()`.

## Invariant

- A dropped branch ends in a statement, not in a result. Its type is `()`, so the branches of a dropped `if`, `if let`, or `match` need not share one type.
- The rewrite changes only where a value sits. It adds no node, so the checker, the evaluator and the backends see no new form. A plain value in a dropped branch is left in place for the checker to report as `W3004`, and a discarded collection result is reported as `W3002`.
- An arm of a dropped `match` whose body is a plain value is given a block with the arm's span, holding that value as a statement. Types are recorded by span, so the value keeps its own span inside the block.
- A `-> ()` body drops only a call, an `await`, a conditional or a match at its end. Any other final expression is left unchanged, so it must still have type `()`.
- A block with no result, or whose result is already `()` or an invalid expression, is returned unchanged.

## Failures and negative logic

Nothing here reports a diagnostic. Whether a dropped plain value is a warning is decided by the checker, and whether a `-> ()` body disagrees with its declared type is decided by the checker too.

## Grill Log

- **Q:** Why rewrite the tree rather than tell the checker to ignore branch types? **A:** A rewrite is visible to every phase in the same form, so no phase needs a new rule. _Rationale:_ a checker flag would have to be honored by the evaluator, the lowering, and the printer separately. _Rejected:_ a flag on the statement, and requiring a `let _` binding for each discarded value. Resolved 2026-12-25.
- **Q:** Why does an arm's block take the arm's span? **A:** Types are recorded by span, and the block is the one new node that the rewrite adds. _Rationale:_ types are recorded by span, so a block with the value's span would share a key with the value. _Rejected:_ a block with the value's span. Resolved 2026-12-25.
- **Q:** Why does a `-> ()` body drop only some forms? **A:** Those forms are the ones whose answer a unit body commonly discards. _Rationale:_ any other final expression still disagrees with the declared type, and that disagreement must remain visible. _Rejected:_ dropping every final expression, which would hide it. Resolved 2026-12-25.

## References

Referenced by [[Parser Block]] · [[Parser Expression Control]] · [[Parser Function]] · [[Parser Expression]] · [[src/Pudu/Frontend/Syntax/_MOC]].

## Referenced by

[[Parser Block]] · [[Parser Expression Control]] · [[Parser Function]] · [[Parser Expression]] · [[Syntax Internals Map]] · [[Pudu Cabal Manifest]]
