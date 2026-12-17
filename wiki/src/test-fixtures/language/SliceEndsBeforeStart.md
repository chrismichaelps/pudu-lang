---
type: module
path: "@root/test-fixtures/language/SliceEndsBeforeStart.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Slice Ends Before Start]
---

# Slice Ends Before Start

## Purpose and interface

Rejection fixture for a slice whose end precedes its start. `main` indexes `values[3..1]`. A slice names one forward stretch, so reversed bounds name none and must not be read as an empty slice.

## Grill Log

- **Q:** Is a reversed slice treated as an empty one? **A:** No. The doc comment states reversing the bounds names no forward stretch and must not be treated as an empty or reversed slice.

## Referenced by

[[architecture/SEMANTICS]]
