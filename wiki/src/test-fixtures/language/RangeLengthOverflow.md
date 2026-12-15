---
type: module
path: "@root/test-fixtures/language/RangeLengthOverflow.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, ranges, refusal]
aliases: [Range Length Overflow]
---

# Range Length Overflow

## Purpose and interface

Refusal fixture for `length` on an inclusive range whose count of values does not fit in `Int`.
`main` calls `length()` on `0..=9223372036854775807`. Both endpoints fit `Int`, but the number of
included values does not, so the method is expected to refuse rather than build an out-of-range
result.

## Grill Log

- **Q:** When both ends fit `Int`, can the count still overflow? **A:** Yes. The doc comment states
  the method must not construct an `Int` outside its declared interval, and the fixture pins the
  largest `Int` as the inclusive end.

## Referenced by

[[architecture/SEMANTICS]]
