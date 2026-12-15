---
type: module
path: "@root/test-fixtures/stdlib/MissingOwn.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, diagnostics]
aliases: [Missing Own]
grammar: "[[grammar/pudu]]"
---

# Missing Own

## Purpose and interface

Diagnostic fixture for an unresolved import from the program's own namespace. It imports `Local.NotAThing` and exports a `run` function that returns 1. The import is the subject of the check; the body exists so the module is otherwise well formed, and the expected outcome is a resolution failure naming the missing own module.

## Grill Log

- **Q:** Why is the body of `run` trivial? **A:** The check targets only the unresolved import. A constant body keeps any other diagnostic out of the result.

## Referenced by

[[00-INDEX]]
