---
type: module
path: "@root/test-fixtures/interfacegraph/Left.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, imports]
aliases: [Interface Graph Left]
grammar: "[[grammar/pudu]]"
---

# Interface Graph Left

## Purpose and interface

One side of the shared-import fixture. It imports [[Interface Graph Lib]] and exports `left`, which
returns `Lib.make()`, so `1`. [[Interface Graph Main]] sums it with [[Interface Graph Right]] and a
direct call to `Lib.make`.

## Grill Log

- **Q:** Why do two sibling modules both import the same library module? **A:** The fixture checks
  that a module reached through two importers resolves to one declaration.

## Referenced by

[[Interface Graph Main]] · [[Testing]]
