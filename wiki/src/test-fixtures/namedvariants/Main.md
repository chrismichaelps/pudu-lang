---
type: module
path: "@root/test-fixtures/namedvariants/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, namedvariants]
aliases: [Named Variants Main]
---

# Named Variants Main

## Purpose and interface

Executable fixture for named payload variants across a module boundary. The `main` function builds a circle, a rectangle, and a bare point from `Shapes` and sums their areas through `area`, which matches each variant by its qualified name and its field names. The result is 24.

## Grill Log

- **Q:** Do the field names come from the importing module? **A:** No. The importer writes `Shapes.Circle{radius}` and the field names come with the declaration in `Shapes`, not with the module that imports it.

## Referenced by

[[Named Variants Shapes]]
