---
type: module
path: "@root/test-fixtures/lifecycle/removed/Shapes.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Removed Shapes]
---

# Removed Shapes

## Purpose and interface

Lifecycle fixture for a module after a release removed names. It exports only `area`, which takes one side, and does not export `square` or `missing`. It is the module the removed program imports.

## Grill Log

- **Q:** Does the removed module keep the earlier `square`? **A:** No. The module exports only `area`, so a call to `square` from an importer has no declaration to resolve to.

## Referenced by

[[architecture/SEMANTICS]]
