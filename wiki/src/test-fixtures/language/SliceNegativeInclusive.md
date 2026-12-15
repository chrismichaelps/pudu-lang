---
type: module
path: "@root/test-fixtures/language/SliceNegativeInclusive.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Slice Negative Inclusive]
---

# Slice Negative Inclusive

## Purpose and interface

Refusal fixture for an inclusive open-start slice with a negative end. `main` indexes `values[..=-1]` on a three element array. The written index is outside the array, and the fixture expects that to be reported and not converted silently to a half-open end of 0.

## Grill Log

- **Q:** Is an inclusive bound checked as written? **A:** Yes. The doc comment states the bound is validated as the author supplied it, so converting negative one to the half-open end 0 cannot hide that the index is outside.

## Referenced by

[[architecture/SEMANTICS]]
