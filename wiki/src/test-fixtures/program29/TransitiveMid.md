---
type: module
path: "@root/test-fixtures/program29/TransitiveMid.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Transitive Mid]
---

# Program29 Transitive Mid

## Purpose and interface

Intermediate fixture. Imports [[Program29 Transitive Leaf]] with no name list and declares nothing of its own.

## Grill Log

- **Q:** Does this module pass `Leaf` on? **A:** The file declares no export for it, so the root's view of `Leaf` is decided by the import rules rather than by a re-export.

## Referenced by

[[Program29 Transitive Root]]
