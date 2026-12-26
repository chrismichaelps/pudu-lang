---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Frontend/Syntax/Compound.hs"
fidelity: Active
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
tags: [module, syntax]
aliases: [Syntax Compound]
---

# Syntax Compound

## Purpose and interface

`compoundAssignment` builds the expression that a compound assignment stands for. Given the span of the whole, the span from the operator to the value, the place, the operator spelling, and the value, it answers the assignment that the written-out form would parse to.

The binary tail of [[Parser Expression]] calls it when the operator is a key of `compoundOperators` in [[Token]]. The operator spelling is the base operator, such as `+` for `+=`.

## Invariant

- The result is the written-out form `place = place op value`, built from the same nodes as the plain forms. No new tree node is added, so the checker, the evaluator and the backends meet only the existing assignment and operator nodes.
- Each index of the place is worked out once and before the value. An index that only reads names and literals, with members, indexes, unary and binary operators other than `=`, and ranges over those, gives one answer however often it is read. Such an index is written twice in the assignment. Any other index, such as a call, is bound first to a fresh name, and the place reads that name.
- When any index is bound, the result is a block. Its statements bind the indexes in order and then run the assignment. The block takes the span of the whole, and each binding takes the span of its index.
- A bound index is named `__puduIndex` followed by the number of indexes already bound in the same
  place, counting from zero. The first is `__puduIndex0`, the next `__puduIndex1`. The name is made
  from that count alone, not from the source text, so it never repeats within one place.
- The bound names are immutable and private.
- The span of the operation runs from the operator to the value. A failure of the operation is reported there.

## Failures and negative logic

Types, overflow checks and errors are those of the written-out form, so the compound form has no diagnostic of its own. `++` and `--` never reach this module, because the operator table has no entry for them.

## Grill Log

- **Q:** Why build the written-out form in the parser rather than add a compound node? **A:** The written-out meaning is already defined, checked and lowered. _Rationale:_ a compound node would need a rule in every phase that matches assignments, and each would have to agree with the plain form. _Rejected:_ a compound node every phase must learn. Resolved 2026-12-25.
- **Q:** Why write a name twice when it reads no call? **A:** A name, a literal or an arithmetic over them gives the same answer on each read, so the copy costs nothing and needs no binding. _Rationale:_ a binding would add a block to every indexed update. _Rejected:_ binding every index, which would change the shape of the common `xs[i] += 1`. Resolved 2026-12-25.
- **Q:** Why bind a call instead of reading it twice? **A:** A call may have an effect, such as advancing a counter, and a second read would run it again. _Rationale:_ the index is worked out once, as the rule states. _Rejected:_ reading the index twice. Resolved 2026-12-25.

## References

Referenced by [[Parser Expression]] · [[Token]] · [[Eval Vm Tagged Emit]] · [[Test Eval Compound Assignment]] · [[src/Pudu/Frontend/Syntax/_MOC]].

## Referenced by

[[Parser Expression]] · [[Token]] · [[Eval Vm Tagged Emit]] · [[Test Eval Compound Assignment]] · [[Syntax Internals Map]] · [[Pudu Cabal Manifest]]
