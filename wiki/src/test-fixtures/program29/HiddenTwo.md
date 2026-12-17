---
type: module
path: "@root/test-fixtures/program29/HiddenTwo.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Hidden Two]
---

# Program29 Hidden Two

## Purpose and interface

Provider fixture. Declares its own private record `Hidden` with an `Int` field, exports the alias `Public`, and exports `keep` and `take`. `take` accepts the private type directly.

## Grill Log

- **Q:** Why does `take` use the private name? **A:** It is the callee that [[Program29 Hidden Collision]] reaches with a `Hidden` value from another module.

## Referenced by

[[Program29 Hidden Collision]]
