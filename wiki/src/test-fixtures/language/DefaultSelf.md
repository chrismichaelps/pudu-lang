---
type: module
path: "@root/test-fixtures/language/DefaultSelf.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, traits]
aliases: [Default Self]
---

# Default Self

## Purpose and interface

Executable fixture for trait default methods that select their implementing type through `Self`.
The trait `Named` gives defaults for `twice`, `inferred`, and `shout`, each calling a generic
function on `Self`. `main` implements the trait for `Int`, a generic `Array[A]`, and a record
`Point`, then counts six passing checks. The count is 6 when every default resolves to the type that
implements it.

## Grill Log

- **Q:** Does `Self` inside a trait default resolve to the implementing type rather than the trait?
  **A:** Yes. `Array[Int]` yields the string built from the element impl, which only holds if the
  default selects the implementing type's `label` and not a fixed one.

## Referenced by

[[architecture/SEMANTICS]]
