---
type: module
path: "@root/test-fixtures/stdlib/UsesNestedArrays.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Nested Arrays]
---

# Uses Nested Arrays

## Purpose and interface

A grid of a stated shape, every cell holding the sum of its two positions.

Built rather than written out so the shape is a number the checks can vary, and so the value in a cell says where it came from: a builder that filled rows in the wrong order answers the same shape and the wrong contents.

Imports:

- `import Std.List as List`
- `import Std.Num {Add, Zero}`
- `import Std.Option as Option`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A grid written out, annotated with the nested type it has.

## Referenced by

[[Std List]] · [[Std Num]] · [[Std Option]]
