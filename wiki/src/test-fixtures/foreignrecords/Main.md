---
type: module
path: "@root/test-fixtures/foreignrecords/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, foreign, records]
aliases: [Foreign Records Main]
grammar: "[[grammar/pudu]]"
---

# Foreign Records Main

## Purpose and interface

Fixture that declares three records and three foreign functions taking them, one per refused or
admitted shape. `Camera` nests a `Point` record and is admitted; `Ring` refers to itself and is
refused; `Held` carries a `Str` and an `Array[Int32]` that cannot cross and is refused. `main`
returns `0` and calls none of the foreign functions.

## Grill Log

- **Q:** Why is a nested record admitted at a foreign boundary while a self-referencing record is not?
  **A:** The module comment states that a nested record is described by the leaves it flattens to,
  whereas a record reached from inside itself has no end to its leaves.

## Referenced by

[[Testing]]
