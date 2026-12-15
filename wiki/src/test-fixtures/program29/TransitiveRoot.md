---
type: module
path: "@root/test-fixtures/program29/TransitiveRoot.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Transitive Root]
---

# Program29 Transitive Root

## Purpose and interface

Root fixture. Its only line imports [[Program29 Transitive Mid]], starting a two-step chain that ends at [[Program29 Transitive Leaf]].

## Grill Log

- **Q:** Can the root name `Leaf`? **A:** The chain goes through a module that exports nothing, so the fixture is the case where the leaf is not reachable from the root.

## Referenced by

[[Testing]]
