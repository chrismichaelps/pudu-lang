---
type: module
path: "@root/test-fixtures/program29/Collision.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Collision]
---

# Program29 Collision

## Purpose and interface

Importer fixture. Imports [[Program29 A]] as `First` and [[Program29 X]] as `Second`, then uses `First.User` and `Second.User` in separate functions. Two modules export a type named `User`, and the aliases keep them apart.

## Grill Log

- **Q:** Why alias two modules that both export `User`? **A:** To check that qualified type names from different modules are not merged when their short names match.

## Referenced by

[[Program29 A]] · [[Program29 X]]
