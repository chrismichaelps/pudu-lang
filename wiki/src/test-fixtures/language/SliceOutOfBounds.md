---
type: module
path: "@root/test-fixtures/language/SliceOutOfBounds.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Slice Out Of Bounds]
---

# Slice Out Of Bounds

## Purpose and interface

Refusal fixture for a slice that reaches past the end. `main` indexes `values[1..9]` on a three element array. The fixture expects the out-of-range end to be reported rather than clamped.

## Grill Log

- **Q:** Why is an out-of-range slice reported rather than clamped? **A:** The doc comment states a clamped slice would return a different sequence than the one asked for and would hide the arithmetic that produced the bounds.

## Referenced by

[[architecture/SEMANTICS]]
