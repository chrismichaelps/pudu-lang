---
type: module
path: "@root/test-fixtures/program29/ForeignTarget.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Foreign Target]
---

# Program29 Foreign Target

## Purpose and interface

Provider fixture. Exports the `User` record with an `Int` field named `value`, and implements the foreign trait `Label` from [[Program29 Trait Source]] for it with an empty body.

## Grill Log

- **Q:** Why implement a trait this module does not declare? **A:** So that [[Program29 Foreign Default]] can check which module's default body a call reaches.

## Referenced by

[[Program29 Foreign Default]]
