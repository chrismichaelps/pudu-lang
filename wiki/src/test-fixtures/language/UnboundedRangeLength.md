---
type: module
path: "@root/test-fixtures/language/UnboundedRangeLength.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Unbounded Range Length]
---

# Unbounded Range Length

## Purpose and interface

Refusal fixture for `length` on a range with no end. `main` binds `1..` and calls `length()`. The range has no finite extent, so the fixture expects the call to be refused.

## Grill Log

- **Q:** Why is an unbounded range not given a length of zero? **A:** The doc comment states zero would make it indistinguishable from an empty range, although `isEmpty` reports that it is not empty.

## Referenced by

[[architecture/SEMANTICS]]
