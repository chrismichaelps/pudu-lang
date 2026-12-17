---
type: module
path: "@root/test-fixtures/derive/UnknownNames.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, derive, negative]
aliases: [Derive Unknown Names]
---

# Derive Unknown Names

## Purpose and interface

Negative fixture for derives that name nothing declared. `A` derives the trait `Nope`, which is not declared. A
`derive Nope for T: Record` declaration has an empty body, and `derive impl AlsoNope for Line` names an undeclared
trait for the type `Line`, which is declared after the use. The checker must refuse each unknown name.

## Grill Log

- **Q:** Why is a type declared after its use still in scope? **A:** Declaration order does not matter for types in
  a module, so the only error here is the unknown trait name, not the position of `Line`.

## Referenced by

derive/BadClauses
