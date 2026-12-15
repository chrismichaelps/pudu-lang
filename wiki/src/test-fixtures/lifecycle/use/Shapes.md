---
type: module
path: "@root/test-fixtures/lifecycle/use/Shapes.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Use Shapes]
---

# Use Shapes

## Purpose and interface

Lifecycle fixture for the module that the use program imports. It carries `@since("0.1.0")`, a deprecated constant `SIDE`, a deprecated `square` with `@use_instead("Shapes.area")`, an unannotated `area`, and an unstable `Circle` type and `circle` function.

## Grill Log

- **Q:** Does a deprecated function name its replacement by a qualified name? **A:** Yes. `square` carries `@use_instead("Shapes.area")`, which is the qualified name of the unannotated `area`.

## Referenced by

[[architecture/SEMANTICS]]
