---
type: module
path: "@root/test-fixtures/dependency/absent/src/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, dependency]
aliases: [Dependency Absent Main]
---

# Dependency Absent Main

## Purpose and interface

Fixture for a dependency that is not declared. `main` imports `Money` and returns `Money.addPence(1250, 375)`, which
is 1625. The module `Money` is not supplied by this fixture's own project, so resolution is the case under test.

## Grill Log

- **Q:** Why is the dependency absent here and present in the app fixture? **A:** The pair shows that an import
  resolves only when the project names the dependency, and the failure shows what happens when it does not.

## Referenced by

[[Dependency Shared Money]] · dependency/app/src/Main
