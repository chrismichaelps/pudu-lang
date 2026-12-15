---
type: module
path: "@root/test-fixtures/attributes/AttributeAfterExport.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, attributes]
aliases: [Attribute After Export]
---

# Attribute After Export

## Purpose and interface

Negative fixture. An attribute `@since("0.1.4")` is written after the `export` keyword of `main`. The checker must
refuse this placement, because a lifecycle attribute belongs before the visibility keyword.

## Grill Log

- **Q:** Why is the wrong order refused and not accepted? **A:** Attribute position is part of the declaration
  grammar, so a fixed order keeps a declaration's meaning readable from its first token.

## Referenced by

attributes/LifecycleDeclarations
