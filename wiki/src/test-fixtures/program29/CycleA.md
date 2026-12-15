---
type: module
path: "@root/test-fixtures/program29/CycleA.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Cycle A]
---

# Program29 Cycle A

## Purpose and interface

Fixture for a cyclic type import. Imports `BType` from [[Program29 Cycle B]] and exports `AType`, a record with a field of type `BType`.

## Grill Log

- **Q:** Why does this pair import each other? **A:** The two record types refer to each other across the module boundary, so the cycle is the subject under test.

## Referenced by

[[Program29 Cycle B]]
