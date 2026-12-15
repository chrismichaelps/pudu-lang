---
type: module
path: "@root/test-fixtures/language/Slices.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Slices]
---

# Slices

## Purpose and interface

Executable fixture for indexing by a range on arrays and text. Each end may be left off, and an absent end is answered by the sliced value. The file covers inclusive and exclusive ends, open ends, an empty slice, computed ends, and reads of single elements from a slice. `main` returns one total of their lengths and elements.

## Grill Log

- **Q:** Does a slice copy its source? **A:** The doc comment states a slice of an array shares the array's own storage rather than copying it, which is what keeps reading a stretch of a large array affordable.

## Referenced by

[[architecture/SEMANTICS]]
