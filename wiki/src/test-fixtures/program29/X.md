---
type: module
path: "@root/test-fixtures/program29/X.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 X]
---

# Program29 X

## Purpose and interface

Provider fixture. Exports the record `User` with an `Int` field named `id`, the trait `Show` whose method returns `Int`, and an impl of `Show` for `User`. It is the second module in [[Program29 Collision]].

## Grill Log

- **Q:** How does its `Show` differ from the one in [[Program29 A]]? **A:** It returns `Int` where the other returns `Str`, so the same trait name carries a different signature across the two modules.

## Referenced by

[[Program29 Collision]]
