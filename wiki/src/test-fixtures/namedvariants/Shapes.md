---
type: module
path: "@root/test-fixtures/namedvariants/Shapes.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, namedvariants]
aliases: [Named Variants Shapes]
---

# Named Variants Shapes

## Purpose and interface

Provider fixture. Exports the `Shape` sum whose variants carry named payloads (`Circle{radius}`, `Rect{width, height}`) and a payload-less `Point`, for the importer in [[Named Variants Main]] to construct and match across the boundary.

## Grill Log

- **Q:** Why export a sum whose variants name their payloads? **A:** So that another module can construct and match each variant, field names included, across the module boundary.

## Referenced by

[[Named Variants Main]]
