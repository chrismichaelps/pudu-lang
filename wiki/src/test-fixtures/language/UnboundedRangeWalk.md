---
type: module
path: "@root/test-fixtures/language/UnboundedRangeWalk.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Unbounded Range Walk]
---

# Unbounded Range Walk

## Purpose and interface

Refusal fixture for a method that returns the values of an unbounded range. `main` binds `1..` and calls `toArray()`. An unbounded range has no last value, so the fixture expects the method to be refused by name rather than run until memory is exhausted.

## Grill Log

- **Q:** Why is `toArray` refused on an unbounded range rather than run? **A:** The doc comment states the method would run out of memory, so it is refused by name.

## Referenced by

[[architecture/SEMANTICS]]
