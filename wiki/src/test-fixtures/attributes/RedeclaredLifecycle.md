---
type: module
path: "@root/test-fixtures/attributes/RedeclaredLifecycle.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, attributes, lifecycle]
aliases: [Redeclared Lifecycle]
---

# Redeclared Lifecycle

## Purpose and interface

Negative fixture. The module declares `attribute since(Str)` itself, which collides with the built-in lifecycle
attribute of the same name. The checker must refuse the redeclaration.

## Grill Log

- **Q:** Why is a built-in attribute name not reusable? **A:** Lifecycle attributes are read by tooling, so a
  user declaration under the same name would change what tooling reports.

## Referenced by

attributes/LifecycleDeclarations
