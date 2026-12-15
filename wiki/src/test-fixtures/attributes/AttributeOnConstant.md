---
type: module
path: "@root/test-fixtures/attributes/AttributeOnConstant.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, attributes]
aliases: [Attribute On Constant]
---

# Attribute On Constant

## Purpose and interface

Fixture for a lifecycle attribute placed before an exported constant. `LIMIT` is an exported `Int` constant with
`@since("0.1.4")`, and `main` returns it. A correct program returns 3.

## Grill Log

- **Q:** Does a lifecycle attribute apply to a constant as well as a function? **A:** Yes. The constant form is
  the accepted case, and the function form is covered by the lifecycle declarations fixture.

## Referenced by

attributes/LifecycleDeclarations · attributes/AttributeAfterExport
