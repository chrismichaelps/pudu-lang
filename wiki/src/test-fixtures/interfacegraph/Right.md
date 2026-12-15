---
type: module
path: "@root/test-fixtures/interfacegraph/Right.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, imports]
aliases: [Interface Graph Right]
grammar: "[[grammar/pudu]]"
---

# Interface Graph Right

## Purpose and interface

Other sibling of the shared-import fixture. It imports [[Interface Graph Lib]] and exports `right`,
which returns `Lib.make() + 1`, so `2`. [[Interface Graph Main]] calls it.

## Grill Log

- **Q:** Why add one to the shared value here? **A:** The added constant makes the sibling's result
  distinct from [[Interface Graph Left]], so the entry total shows each importer was called.

## Referenced by

[[Interface Graph Main]] · [[Testing]]
