---
type: module
path: "@root/test-fixtures/language/RejectsTupleSequencePattern.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Rejects Tuple Sequence Pattern]
---

# Rejects Tuple Sequence Pattern

## Purpose and interface

Rejection fixture for a sequence pattern applied to a tuple. `main` writes `let [first, second] = pair` where `pair` is `(1, 2)`. The file expects the sequence pattern to be refused and a tuple pattern to be used.

## Grill Log

- **Q:** Why is a tuple taken apart with a tuple pattern and not a sequence pattern? **A:** The doc comment states a sequence pattern has one element type, while a tuple may give each position a different type.

## Referenced by

[[architecture/SEMANTICS]]
