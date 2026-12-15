---
type: module
path: "@root/test-fixtures/stdlib/UsesOptionResultAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Option Result All]
---

# Uses Option Result All

## Purpose and interface

Every export of `Std.Option` and `Std.Result`, checked on both sides.

Each is asked of a value that is there and one that is not, because these two modules exist for the absent case: a function that only answers for the present one is the half nobody needed.

Imports:

- `import Std.Option as Option`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Changing what is there, leaving what is not.

## Referenced by

[[Std Option]] · [[Std Result]]
