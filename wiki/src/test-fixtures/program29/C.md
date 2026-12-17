---
type: module
path: "@root/test-fixtures/program29/C.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 C]
---

# Program29 C

## Purpose and interface

Importer fixture. Imports only `User` from [[Program29 A]] and calls `user.show()` in `display`. The `Show` trait is not imported, so the method call has no candidate in scope.

## Grill Log

- **Q:** What does this fixture omit, compared with [[Program29 B]]? **A:** The `Show` trait import, so the call is the refusal case.

## Referenced by

[[Program29 A]]
