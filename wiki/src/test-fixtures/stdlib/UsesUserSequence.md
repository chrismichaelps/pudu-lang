---
type: module
path: "@root/test-fixtures/stdlib/UsesUserSequence.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, iteration, sequence]
aliases: [Uses User Sequence]
---

# Uses User Sequence

## Purpose and interface

Fixture for iteration over user-defined sequences, built on [[Std Iter]]. It defines two linked types
with explicit `Sequence` implementations, `List` with record-style cons cells and `Stack` with a
positional push, and one sum type `Boxed` with no implementation. It also iterates an `Option`.

Its exported `main` returns 45: the list `[3, 4, 5]` contributes its sum 12 and count 3, the stack
`[6, 7]` contributes 13, `Two(8)` contributes 8 through the payload fallback, `Some(9)` contributes 9,
and `None` contributes nothing.

## Grill Log

- **Q:** Does a sum type with no `Sequence` implementation iterate its payload? **A:** Yes. `Boxed` is
  walked through the variant it holds, so an `Option` behaves as a sequence of zero or one values.
- **Q:** Does a type with its own `Sequence` implementation keep that meaning? **A:** Yes. `List` and
  `Stack` define `begin` and `advance` themselves, and the explicit implementation is what runs.

## Referenced by

[[Std Iter]] · [[Runtime Evaluation Spec]]
