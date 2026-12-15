---
type: module
path: "@root/test-fixtures/program29/B.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 B]
---

# Program29 B

## Purpose and interface

Importer fixture. Imports `User` and `Show` from [[Program29 A]] and calls `user.show()` in `display`. Both names are imported, so the method call is in scope.

## Grill Log

- **Q:** What does this fixture establish beside [[Program29 C]]? **A:** It is the accepting counterpart: the same method call succeeds once the `Show` trait is imported.

## Referenced by

[[Program29 A]]
