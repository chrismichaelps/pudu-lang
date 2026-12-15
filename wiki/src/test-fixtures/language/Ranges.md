---
type: module
path: "@root/test-fixtures/language/Ranges.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, ranges]
aliases: [Ranges]
---

# Ranges

## Purpose and interface

Executable fixture for ranges as first-class values. A range is bound to a name, passed to the
function `extent`, asked questions, and walked. `main` walks `0..5`, measures and reduces
`1..4` and `1..=4`, checks membership and emptiness, and counts `0..20000000` without building it.
The returned total is the sum of the checked values.

## Grill Log

- **Q:** Is a range stored as its values or as its ends and a rule? **A:** Its ends and a rule. The
  doc comment says `0..20000000` is counted rather than built, which is why a range is two numbers
  rather than the values between them.

## Referenced by

[[architecture/SEMANTICS]]
