---
type: module
path: "@root/website/playground/examples/12-generics.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Generics]
---

# Playground Example Generics

## Purpose and interface

Covers type parameters on a record (`Pair[A, B]`) and functions (`swap`), a trait bound
`T: Scored` on `best`, a `where T: Ord` clause on `middle`, a type alias `Scores`, and a
higher-kinded trait `Container[F[_]]` implemented for `Both` and `Array` so that `lengths` works
over either container.

## Grill Log

- **Q:** Why does `middle` use a `where` clause rather than a bound in the brackets? **A:** The
  constraint `Ord` is needed only for sorting, and the `where` form keeps the parameter list to the
  type names.
- **Q:** Why is `Container` parameterised over a type constructor? **A:** `lengths` must map over
  both an `Array` and a `Both` record, and a type constructor parameter is the only way to state
  that both have a `transformed` operation.

## Referenced by

website/playground/examples/11-traits · website/playground/examples/13-compile-time
