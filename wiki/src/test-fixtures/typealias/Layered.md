---
type: module
path: "@root/test-fixtures/typealias/Layered.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, typealias, reexport]
aliases: [Layered]
---

# Layered

## Purpose and interface

Fixture for a re-exported type alias. It imports `Layered.Lifecycle` qualified and exports `Stage`, declared
as an alias of `Lifecycle.Stage`. It also exports `staged(name)`, which returns `Lifecycle.create(name)`.

The alias keeps the bare name `Stage` while its underlying record type is declared in the other module.

## Grill Log

- **Q:** Should a re-export that uses the same bare name as the declared type read that name as the
  declaration? **A:** It must read it as the declaration, not as the alias. An earlier defect let the alias
  record leak into the module that declares the real `Stage`, which then disagreed with its own constructor.
  This fixture guards the re-exporting side of that fix.

## Referenced by

[[Layered Lifecycle]] · [[Root]]
