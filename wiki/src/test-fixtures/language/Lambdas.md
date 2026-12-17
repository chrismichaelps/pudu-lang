---
type: module
path: "@root/test-fixtures/language/Lambdas.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, closures]
aliases: [Lambdas]
---

# Lambdas

## Purpose and interface

Executable fixture for the function literal as a value in every admitted position: stored in a
record, held in an array, returned from a function, and called where it was made. `twice` and
`adder` return literals that hold their inputs after the call that made them returns. `main` adds
all results, so one wrong answer moves the total.

## Grill Log

- **Q:** Does a returned literal keep the values it captured after the call that built it has
  returned? **A:** Yes. `twice(|x| x + 3)(1)` and `adder(10)(5)` depend on the held `f` and `n`, and
  `reads` keeps a module-level binding `captured` of 7.

## Referenced by

[[architecture/SEMANTICS]]
