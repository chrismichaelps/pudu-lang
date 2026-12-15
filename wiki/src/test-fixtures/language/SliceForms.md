---
type: module
path: "@root/test-fixtures/language/SliceForms.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language]
aliases: [Slice Forms]
---

# Slice Forms

## Purpose and interface

Executable fixture for slicing arrays, text, and bytes. Each end may be written, omitted, or computed, and an omitted end is supplied by the sliced value. The file covers an inclusive end, the open forms `..2`, `..=2`, `..`, `3..`, a slice of a slice, an index into a slice, computed ends, text and byte slices, and empty values. `main` returns one total of their lengths and elements.

## Grill Log

- **Q:** Does an omitted slice end come from the sliced value? **A:** Yes. The doc comment states the value being sliced supplies whatever end is missing, and `values[..]` and `values[0..values.length()]` both feed the total, so a wrong end changes the sum.

## Referenced by

[[architecture/SEMANTICS]]
