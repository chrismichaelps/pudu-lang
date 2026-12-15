---
type: module
path: "@root/test-fixtures/attributes/LifecycleDeclarations.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, attributes, lifecycle]
aliases: [Lifecycle Declarations]
---

# Lifecycle Declarations

## Purpose and interface

Executable fixture for version lifecycle attributes. It places `@since` on the module, a trait, a trait member, an
implementation, an implementation member, and functions, and places `@deprecated` with `@use_instead` on
`squareArea`. `main` returns `measure(Square{side: 2}) - squareArea(2)`, which is 4 minus 4, so 0.

## Grill Log

- **Q:** Why does a trait member carry a later version than its trait? **A:** The fixture shows a member added
  after the trait was introduced, which the lifecycle attribute must record per member.

## Referenced by

attributes/AttributeOnConstant · attributes/RedeclaredLifecycle
