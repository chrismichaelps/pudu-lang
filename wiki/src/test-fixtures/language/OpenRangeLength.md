---
type: module
path: "@root/test-fixtures/language/OpenRangeLength.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, ranges, refusal]
aliases: [Open Range Length]
---

# Open Range Length

## Purpose and interface

Refusal fixture for `length` on a range with neither end. `main` binds `endless = ..` and calls
`length()`. A range with no ends has no finite extent, so the call is expected to be refused.

## Grill Log

- **Q:** Can a range with no bounds report a length? **A:** No. The doc comment states such a range
  has no finite extent and cannot answer `length`, and the fixture exists to hold that refusal.

## Referenced by

[[architecture/SEMANTICS]]
