---
type: module
path: "@root/test-fixtures/interfacegraph/Cycle.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, imports, cycle]
aliases: [Interface Graph Cycle]
grammar: "[[grammar/pudu]]"
---

# Interface Graph Cycle

## Purpose and interface

Fixture that builds a three-node parent chain through the mutually importing modules [[Interface Graph Node]]
and [[Interface Graph Wrap]]. `main` returns `depth(grandchild) * 10 + label`, which is `23` for a
chain of depth two ending at label `3`.

## Grill Log

- **Q:** Why do the two modules import each other through their types? **A:** The fixture exercises
  a type that refers to a wrapper which refers back to the type, so cross-module resolution must
  terminate on a cyclic type graph.

## Referenced by

[[Testing]]
