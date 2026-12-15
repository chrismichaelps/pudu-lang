---
type: module
path: "@root/test-fixtures/stdlib/UsesWide.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, list, math, text]
aliases: [Uses Wide]
---

# Uses Wide

## Purpose and interface

Fixture that calls one function from each of nine standard modules in a single program: [[Std List]],
[[Std Option]], [[Std Math]], [[Std Bool]], [[Std Char]], [[Std Text]], [[Std Tuple]], and [[Std Function]].
Its exported `main` sums the results over the list `[5, 3, 9, 1, 7, 3]` and returns the total.

The fixture is a broad smoke test that the modules link and that their results combine as ordinary
integers. It holds no separate expectation per call.

## Grill Log

- **Q:** Why combine nine module calls into one total rather than assert each? **A:** The purpose is
  that every named module loads and returns an integer in one program. Each call's own behaviour is
  covered by its module's dedicated fixtures.

## Referenced by

[[Std List]] · [[Std Math]] · [[Std Text]] · [[Runtime Evaluation Spec]]
