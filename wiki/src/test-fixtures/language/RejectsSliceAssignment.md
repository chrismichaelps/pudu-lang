---
type: module
path: "@root/test-fixtures/language/RejectsSliceAssignment.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Rejects Slice Assignment]
---

# Rejects Slice Assignment

## Purpose and interface

Rejection fixture for assigning to a slice. `main` writes `values[1..3] = [9, 9]`. A slice is a new value and not a view of its source, so the assignment is expected to be refused.

## Grill Log

- **Q:** Can a slice be written through to the array it came from? **A:** No. The doc comment states a slice is a new value, so writing to it would change something nothing else can see.

## Referenced by

[[architecture/SEMANTICS]]
