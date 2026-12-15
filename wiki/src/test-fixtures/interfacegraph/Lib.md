---
type: module
path: "@root/test-fixtures/interfacegraph/Lib.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, traits, imports]
aliases: [Interface Graph Lib]
grammar: "[[grammar/pudu]]"
---

# Interface Graph Lib

## Purpose and interface

Shared library module of the interface graph fixture. It exports the trait `Shape` with one method
`area(self: &Self) -> Int`, a record `Holder` whose field `value` has the trait type `Shape`, and the
function `make`, which returns `1`. [[Interface Graph Left]] and [[Interface Graph Right]] both import it.

## Grill Log

- **Q:** Why does a record field take a trait type? **A:** The fixture places a trait-typed field in an
  exported record, so the interface graph includes a type that refers to a trait across modules.

## Referenced by

[[Interface Graph Left]] · [[Interface Graph Right]] · [[Testing]]
