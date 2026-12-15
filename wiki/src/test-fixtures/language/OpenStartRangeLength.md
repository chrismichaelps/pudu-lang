---
type: module
path: "@root/test-fixtures/language/OpenStartRangeLength.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Open Start Range Length]
---

# Open Start Range Length

## Purpose and interface

Refusal fixture for `length` on a range with no start. `main` binds `..5` and calls `length()`. Outside a slice a missing start has no implicit zero, so the range has no finite extent and the fixture expects the call to be refused.

## Grill Log

- **Q:** Does a missing start default to zero outside a slice? **A:** No. The doc comment states there is no finite extent until a value supplies the lower boundary.

## Referenced by

[[architecture/SEMANTICS]]
