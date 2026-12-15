---
type: module
path: "@root/test-fixtures/interfacegraph/Node.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, imports, cycle]
aliases: [Interface Graph Node]
grammar: "[[grammar/pudu]]"
---

# Interface Graph Node

## Purpose and interface

Node side of the cycle fixture. It exports the record `Node` with an integer `label` and an optional
`parent` of type `Option[Wrap]`, and the recursive function `depth`, which counts parents through the
wrapper. It imports the `Wrap` type from [[Interface Graph Wrap]], which imports `Node` back.

## Grill Log

- **Q:** Why is `depth` recursive through a wrapper instead of a direct field? **A:** The parent link
  passes through `Wrap`, so the recursion crosses the module cycle that the fixture is meant to test.

## Referenced by

[[Interface Graph Cycle]] · [[Testing]]
