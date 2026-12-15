---
type: module
path: "@root/test-fixtures/language/RangeMethods.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, ranges, methods]
aliases: [Range Methods]
---

# Range Methods

## Purpose and interface

Executable fixture for the methods a range answers. The arithmetic methods `length`, `contains`,
`isEmpty`, `isBounded`, and `isInclusive` answer without walking the range. `start` and `end`
return optional values, `toArray`, `reverse`, and `step` build sequences, and `map`, `filter`,
`reduce`, and `sum` consume them. `main` returns one total over all answers.

## Grill Log

- **Q:** Do the arithmetic methods depend on the size of the range? **A:** No. The doc comment
  states they answer the same way for four values as for four billion, which is why the fixture
  checks them on open and bounded ranges alike.

## Referenced by

[[architecture/SEMANTICS]]
