---
type: module
path: "@root/test-fixtures/attributes/TypeAttributeOnConstant.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, attributes, json]
aliases: [Type Attribute On Constant]
---

# Type Attribute On Constant

## Purpose and interface

Negative fixture. A type-level attribute `@json("limit")` is placed on the exported constant `LIMIT`. Type-level
attributes apply to type declarations only, so the checker must refuse this placement.

## Grill Log

- **Q:** Why is a JSON name refused on a constant? **A:** The attribute renames a record field in encoded output,
  and a constant has no fields, so the placement would have no meaning.

## Referenced by

attributes/TypeAttributeOnFunction
