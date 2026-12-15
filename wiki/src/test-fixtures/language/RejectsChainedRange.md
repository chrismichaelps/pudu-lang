---
type: module
path: "@root/test-fixtures/language/RejectsChainedRange.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, ranges, refusal]
aliases: [Rejects Chained Range]
---

# Rejects Chained Range

## Purpose and interface

Rejection fixture for a chained range expression. `main` binds `1..2..3`, which has two range
operators and names no single range. The fixture expects the program to be rejected at the
expression rather than reported as a type error about a shape nobody wrote.

## Grill Log

- **Q:** Why is `1..2..3` rejected as a syntax problem and not left to the type checker? **A:** The
  doc comment states a range has two ends, so a chained form names no value and reporting it as a
  type error would describe a shape the author did not write.

## Referenced by

[[architecture/SEMANTICS]]
