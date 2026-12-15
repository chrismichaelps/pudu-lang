---
type: module
path: "@root/test-fixtures/program29/TransitiveLeaf.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Transitive Leaf]
---

# Program29 Transitive Leaf

## Purpose and interface

Provider fixture. Exports the record `Leaf` with an `Int` field named `value`. It is the end of the import chain that [[Program29 Transitive Root]] starts through [[Program29 Transitive Mid]].

## Grill Log

- **Q:** Why keep a second module between the root and the leaf? **A:** So the fixture checks what the root can reach through an intermediate module, rather than a direct import.

## Referenced by

[[Program29 Transitive Mid]]
