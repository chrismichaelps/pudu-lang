---
type: module
path: "@root/test-fixtures/stdlib/UsesDisjointSet.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, data structure]
aliases: [Uses Disjoint Set]
---

# Uses Disjoint Set

## Purpose and interface

Checks the disjoint-set structure: a fresh set of ten singletons, representatives and component sizes, and the results of unions.

## Grill Log

- **Q:** What does a union that cannot apply return? **A:** The union returns an option, and the helper keeps the previous set when no updated set comes back.

## Referenced by

[[00-INDEX]]
