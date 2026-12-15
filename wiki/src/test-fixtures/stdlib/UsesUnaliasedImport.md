---
type: module
path: "@root/test-fixtures/stdlib/UsesUnaliasedImport.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, import, qualifier]
aliases: [Uses Unaliased Import]
---

# Uses Unaliased Import

## Purpose and interface

Small fixture for import qualifiers. It imports [[Std Map]] without an alias, so the module is reached
through its last path segment, and imports [[Std Set]] as `Renamed`. Its exported `main` inserts one
entry into each collection and returns the stored value plus the set size, which is 5.

The fixture exists so that the unaliased and aliased forms are compiled side by side and must answer the
same way.

## Grill Log

- **Q:** Why keep an aliased import beside an unaliased one? **A:** The two forms resolve names through
  different qualifiers, and a divergence between them would be a checker bug. Both appear in one program
  so a single run exposes it.

## Referenced by

[[Std Map]] · [[Std Set]] · [[Runtime Evaluation Spec]]
