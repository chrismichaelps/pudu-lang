---
type: module
path: "@root/test-fixtures/typealias/Root.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, typealias, import]
aliases: [Root]
---

# Root

## Purpose and interface

Entry fixture for the alias pair [[Layered]] and [[Layered Lifecycle]]. Its exported `main` returns the sum of
the two name lengths: a `Stage` built through the alias `Layered.Stage` holding `"one"`, plus a `Stage` built
by `Lifecycle.create` holding `"two"` and then assigned to a `Layered.Stage` binding. The result is 6.

The point of the fixture is that both spellings name one type, so a value made through either can be used as
the other, including as an argument and as a binding annotated with the other spelling.

## Grill Log

- **Q:** Should a value built through the owning module be assignable to the alias name? **A:** Yes. Both
  spellings name one type, so the assignment `let carried: Layered.Stage = throughOwner` must check.

## Referenced by

[[Layered]] · [[Layered Lifecycle]]
