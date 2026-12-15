---
type: module
path: "@root/test/Pudu/Type/Check/NeverSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, never]
aliases: [Type Check Never Spec]
---

# Type Check Never Spec

## Purpose and interface

Tests for the `Never` type. A declared `Never` admits only a value that never arrives, while a `Never` value fits any expected type. The spec checks that:

- a declared `Never` refuses a value in a top-level constant, a local binding, a block body, an expression body, a return with or without a value, a record field, a call argument, a variable or field assignment, and a default parameter (E3001)
- a nested `Never` refuses inhabited values: `Array[Never]`, `Option[Never]`, and tuples refuse populated values, a function returning `Never` refuses one returning `Int`, and a parameter of type `Never` accepts a function taking `Int` in the contravariant position
- empty arrays and `None` are accepted at `Array[Never]` and `Option[Never]`
- a diverging body, a call to a `Never` function, a diverging branch in an `if`, and a value that diverges into `Int` all type-check
- a refused `Never` reports both the expected and found types at the value, with a help line

Exports `neverProperties`.

## Grill Log

- **Q:** Why is `Never` refused as a declared type of a value? **A:** A value of type `Never` cannot exist, so a binding, field, or argument of that type is unsatisfiable at run time. Refusing the declaration gives the author the error at the point they wrote it.
- **Q:** Why does a `Never` value fit any type? **A:** Code after a diverging expression is unreachable, so no type is needed there. Letting `Never` fit everything lets `if` and `match` join a diverging branch with a value branch without a cast.

## Referenced by

[[00-INDEX]]
