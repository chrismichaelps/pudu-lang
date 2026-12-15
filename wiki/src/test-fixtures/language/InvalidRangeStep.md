---
type: module
path: "@root/test-fixtures/language/InvalidRangeStep.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, ranges, refusal]
aliases: [Invalid Range Step]
---

# Invalid Range Step

## Purpose and interface

Refusal fixture for a zero step on a range. `main` calls `step(0)` on `1..5`. The file expects the
call to be refused where it is written, so the program never becomes a walk that does not advance.

## Grill Log

- **Q:** Where is a zero step refused? **A:** At the `step` call site. The doc comment states the
  refusal is made there rather than letting the loop run without end.

## Referenced by

[[architecture/SEMANTICS]]
