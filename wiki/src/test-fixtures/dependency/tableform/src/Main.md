---
type: module
path: "@root/test-fixtures/dependency/tableform/src/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, dependency]
aliases: [Dependency Table Form Main]
---

# Dependency Table Form Main

## Purpose and interface

Fixture for a dependency declared in the table form of the project file. `main` imports `Money` and returns
`Money.addPence(1250, 375)`, which is 1625. The fixture has the same source as the app and absent variants.

## Grill Log

- **Q:** Why a separate project for the table form? **A:** It exercises the second spelling of the dependency
  declaration, and the result must match the other spelling.

## Referenced by

[[Dependency Shared Money]] · dependency/app/src/Main
