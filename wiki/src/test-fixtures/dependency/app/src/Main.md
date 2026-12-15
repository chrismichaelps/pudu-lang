---
type: module
path: "@root/test-fixtures/dependency/app/src/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, dependency]
aliases: [Dependency App Main]
---

# Dependency App Main

## Purpose and interface

Fixture for a project that declares the shared `Money` dependency. `main` returns `Money.addPence(1250, 375)`, which is
1625. The dependency's source is in `dependency/shared`.

## Grill Log

- **Q:** Why is the same call repeated in three projects? **A:** The absent, app and table-form fixtures hold
  identical code, so only the project layout differs between them.

## Referenced by

[[Dependency Shared Money]] · dependency/absent/src/Main
