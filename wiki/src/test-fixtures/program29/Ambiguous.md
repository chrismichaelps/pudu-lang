---
type: module
path: "@root/test-fixtures/program29/Ambiguous.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Ambiguous]
---

# Program29 Ambiguous

## Purpose and interface

Provider fixture. Exports `User` and two traits, `First` and `Second`, that both declare a `label` method, and implements each for `User`. A call to `label` on a `User` has two candidate implementations.

## Grill Log

- **Q:** Why give two traits the same method name for the same type? **A:** To produce a call that cannot be resolved by name alone, which Program29 AmbiguousRoot and Program29 MixedAmbiguity then import.

## Referenced by

Program29 AmbiguousRoot · Program29 MixedAmbiguity
