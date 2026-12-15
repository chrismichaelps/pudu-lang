---
type: module
path: "@root/test-fixtures/language/RejectsTupleSlice.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Rejects Tuple Slice]
---

# Rejects Tuple Slice

## Purpose and interface

Rejection fixture for slicing a tuple. `main` writes `mixed[0..2]` on a tuple of an integer, text, and integer. The members of a tuple may differ, so the type of a stretch depends on which stretch is taken, and the fixture expects the slice to be refused.

## Grill Log

- **Q:** Why is slicing a tuple refused? **A:** The doc comment states the type of a stretch would depend on which stretch, a number the checker does not have.

## Referenced by

[[architecture/SEMANTICS]]
