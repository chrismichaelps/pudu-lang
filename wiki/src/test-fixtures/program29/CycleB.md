---
type: module
path: "@root/test-fixtures/program29/CycleB.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Cycle B]
---

# Program29 Cycle B

## Purpose and interface

Fixture for a cyclic type import. Imports `AType` from [[Program29 Cycle A]] and exports `BType`, a record with an `Int` field named `value`.

## Grill Log

- **Q:** Why does `BType` not refer back to `AType`? **A:** The file holds only the `Int` field, so the cycle is closed through the import list rather than through a field.

## Referenced by

[[Program29 Cycle A]]
