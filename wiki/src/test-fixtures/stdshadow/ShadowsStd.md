---
type: module
path: "@root/test-fixtures/stdshadow/ShadowsStd.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, shadow, import]
aliases: [Shadows Std]
---

# Shadows Std

## Purpose and interface

Fixture that imports one name, `min`, from `Std.Math` and exports `pick`, which returns `min(1, 2)`. It
depends on the companion module at `test-fixtures/stdshadow/Std/Math.pudu`, which declares a module named
`Std.Math` whose `min` returns its left argument.

The program's own module tree is the one whose `min` this import resolves to, so `pick` calls the
companion definition, which returns its left argument.

## Grill Log

- **Q:** Why does `pick` call `min(1, 2)` when the companion returns the left argument? **A:** The
  arguments are in ascending order, so the companion's result `1` is the left value. The standard `min`
  would also return `1`, so the argument order alone does not prove which definition ran. Only the
  companion's behaviour on a descending pair would, and the fixture's own inputs do not exercise it.

## Referenced by

[[Std Math]] · [[Runtime Evaluation Spec]]
