---
type: module
path: "@root/test-fixtures/stdlib/MissingStd.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, diagnostics]
aliases: [Missing Std]
grammar: "[[grammar/pudu]]"
---

# Missing Std

## Purpose and interface

Diagnostic fixture for an unknown standard-library import. It imports `Std.NotAThing` and exports `run`, which returns 1. The expected outcome is a resolution failure that names the standard module path, separate from the own-namespace case in `MissingOwn`.

## Grill Log

- **Q:** What differs from MissingOwn? **A:** Only the import root: this import names the standard library rather than the program own namespace, so the two diagnostics are checked separately.

## Referenced by

[[00-INDEX]]
