---
type: module
path: "@root/test-fixtures/lifecycle/accepted/Shapes.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Accepted Shapes]
---

# Accepted Shapes

## Purpose and interface

Lifecycle fixture for the module imported by the accepted program. It carries `@since("0.1.0")` at module level, a deprecated constant `SIDE`, a deprecated `square` that names `Shapes.area` as its replacement, an unannotated `area`, and an unstable `Circle` type with an unstable `circle` function.

## Grill Log

- **Q:** Does a deprecated function name its replacement in the same module? **A:** Yes. `square` carries `@use_instead("Shapes.area")` and `area` takes the side explicitly, as the deprecation message says.

## Referenced by

[[architecture/SEMANTICS]]
