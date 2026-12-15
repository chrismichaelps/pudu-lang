---
type: module
path: "@root/test-fixtures/language/RangeSumOverflow.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, ranges, refusal]
aliases: [Range Sum Overflow]
---

# Range Sum Overflow

## Purpose and interface

Refusal fixture for `sum` on a short range whose total does not fit in `Int`. `main` calls
`sum()` on `9223372036854775806..=9223372036854775807`. The result would exceed the largest `Int`,
so checked arithmetic is expected to refuse the method result as it does an explicit `+`.

## Grill Log

- **Q:** Does checked arithmetic apply to the result of a range method? **A:** Yes. The doc comment
  states the method result is checked the same way an explicit `+` expression is.

## Referenced by

[[architecture/SEMANTICS]]
