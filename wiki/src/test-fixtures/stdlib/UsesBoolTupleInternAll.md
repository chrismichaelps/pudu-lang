---
type: module
path: "@root/test-fixtures/stdlib/UsesBoolTupleInternAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, bool, tuple, intern]
aliases: [Uses Bool Tuple Intern All]
grammar: "[[grammar/pudu]]"
---

# Uses Bool Tuple Intern All

## Purpose and interface

Executable fixture for `Std.Bool`, `Std.Tuple`, and `Std.Intern`. The file header states that each connective is checked on every row of its table, since `and` and `xor` agree on three rows, and that pairing functions use pairs of different types so the side read is visible. It checks the connectives, selection, boolean folds with their empty cases, pair accessors and transformations, curry and uncurry, and a spelling table: interning a repeated spelling returns the same identifier, a different spelling gets a new one, identifiers outside the issued range resolve to nothing, and a batch with a repeat gives the repeat its first identifier.

## Grill Log

- **Q:** Why does every connective row get its own check? **A:** The file header says a connective is only fixed by its whole table. A check of three rows would accept either `and` or `xor` for the fourth, so each row is asked.

## Referenced by

[[00-INDEX]]
