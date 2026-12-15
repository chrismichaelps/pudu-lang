---
type: module
path: "@root/test-fixtures/stdlib/UsesNumIterAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Num Iter All]
---

# Uses Num Iter All

## Purpose and interface

A total built through the numeric traits rather than through `+`.

The bound is what is being checked: a caller writing this over their own numeric type gets it, and a function that quietly reached for the built-in operator would work here and nowhere else.

Imports:

- `import Std.Iter as Iter`
- `import Std.Num as Num`
- `import Std.Option as Option`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Adding a collection up. Nothing rather than nought for an empty one: a caller wanting nought says so, and one needing to know it was empty cannot get that back out of a nought.

## Referenced by

[[Std Iter]] · [[Std Num]] · [[Std Option]]
