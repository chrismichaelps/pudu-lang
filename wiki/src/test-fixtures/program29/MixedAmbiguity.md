---
type: module
path: "@root/test-fixtures/program29/MixedAmbiguity.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Mixed Ambiguity]
---

# Program29 Mixed Ambiguity

## Purpose and interface

Importer fixture. Imports `User` and `First` from [[Program29 Ambiguous]], declares a local trait `LocalLabel` with a `label` method, implements it for `User`, and calls `user.label()` in `label`.

## Grill Log

- **Q:** What does the local trait add to the ambiguity? **A:** A third `label` candidate beside the imported `First`, so the call mixes a local source with an imported one.

## Referenced by

[[Program29 Ambiguous]]
