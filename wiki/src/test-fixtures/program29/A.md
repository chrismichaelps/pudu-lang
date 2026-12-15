---
type: module
path: "@root/test-fixtures/program29/A.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 A]
---

# Program29 A

## Purpose and interface

Provider fixture. Exports the `User` record, the `Show` and `Label` traits, the `displayName` function, and the `ANSWER` constant. `Label` has a default body returning `"user"`, and `impl Label for User` is empty so that the default is used.

## Grill Log

- **Q:** Why does `Label` carry a default body while `Show` does not? **A:** So that importers such as [[Program29 Default]] can check that an empty impl inherits the trait's default method.

## Referenced by

[[Program29 B]] · [[Program29 C]] · [[Program29 Default]] · [[Program29 Values]] · [[Program29 Collision]]
