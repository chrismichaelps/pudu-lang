---
type: module
path: "@root/test-fixtures/language/Destructuring.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, patterns]
aliases: [Destructuring]
---

# Destructuring

## Purpose and interface

Executable fixture for `let` binding a value by its shape: a record by field, a tuple by position,
and a sequence by position with a rest pattern. It includes `var` bindings that may be assigned,
nested tuples, an annotated subject, and sequence patterns with a leading rest, a trailing rest, a
wildcard rest, and a full positional match. `main` returns the sum of every bound name.

## Grill Log

- **Q:** Can a sequence pattern name leading elements and gather the remainder? **A:** Yes.
  `[head, next, ..rest]`, `[..front, last]`, and `[only, .._]` are each bound from the same array,
  and the sum checks each part.

## Referenced by

[[architecture/SEMANTICS]]
