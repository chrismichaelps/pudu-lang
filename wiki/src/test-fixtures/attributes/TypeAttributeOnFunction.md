---
type: module
path: "@root/test-fixtures/attributes/TypeAttributeOnFunction.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, attributes, json]
aliases: [Type Attribute On Function]
---

# Type Attribute On Function

## Purpose and interface

Negative fixture. A type-level attribute `@json("name")` is placed on the exported function `main`. The checker
must refuse it, since the attribute applies only to type declarations.

## Grill Log

- **Q:** Why is the attribute refused on a function? **A:** Encoding names belong to types. A function has no
  encoded form for the name to change.

## Referenced by

attributes/TypeAttributeOnConstant
