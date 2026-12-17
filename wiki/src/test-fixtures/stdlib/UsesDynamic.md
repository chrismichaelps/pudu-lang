---
type: module
path: "@root/test-fixtures/stdlib/UsesDynamic.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, types]
aliases: [Uses Dynamic]
---

# Uses Dynamic

## Purpose and interface

Checks values whose concrete type is not known where they are used: observers of different types, a factory returning one of two shapes, a heterogeneous composite, a handler registry, and a chain of responsibility. The header records why a closed sum type and a single bound cannot express these collections.

## Grill Log

- **Q:** Why not use a sum type for mixed members? **A:** A sum type closes the set of members and a bound names one type per call site, so neither expresses a collection whose members were written elsewhere.

## Referenced by

[[00-INDEX]]
