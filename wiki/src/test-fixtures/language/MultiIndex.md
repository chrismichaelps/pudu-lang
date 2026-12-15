---
type: module
path: "@root/test-fixtures/language/MultiIndex.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, indexing]
aliases: [Multi Index]
---

# Multi Index

## Purpose and interface

Executable fixture for the `Index` and `IndexMut` protocols with tuple keys, mixed-type keys,
twelve-element keys, and array keys of any length. It checks reads, writes, evaluation order, nested
indexing, generic use, `Span` and `MdSpan` views, and indices computed from other indices. `main`
returns the count of the ten checks that hold.

## Grill Log

- **Q:** In what order are the target, indices, and assigned value evaluated? **A:** Target, then
  indices left to right, then the assigned value, each evaluated once. `evaluationOrder` records the
  labels in a cell and requires the result `"ijrcv"`.

## Referenced by

[[architecture/SEMANTICS]]
