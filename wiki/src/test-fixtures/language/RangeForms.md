---
type: module
path: "@root/test-fixtures/language/RangeForms.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, ranges]
aliases: [Range Forms]
---

# Range Forms

## Purpose and interface

Executable fixture for every written form of a range: exclusive `a..b`, inclusive `a..=b`, open
upper `a..`, open lower `..b` and `..=b`, and fully open `..`. It also covers computed ends,
negative ends, empty and reversed ranges, ranges stored in arrays, records, and tuples, equality,
set membership, and rendering through `display`. `main` returns the sum of all answers.

## Grill Log

- **Q:** How does a negative end parse? **A:** The unary operator applies to the end and not to the
  range. The file's comment states the prefix binds tighter than every binary form, so `-5..5`
  starts at negative five.

## Referenced by

[[architecture/SEMANTICS]]
