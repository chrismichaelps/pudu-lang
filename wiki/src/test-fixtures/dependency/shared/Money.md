---
type: module
path: "@root/test-fixtures/dependency/shared/Money.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, dependency]
aliases: [Dependency Shared Money]
---

# Dependency Shared Money

## Purpose and interface

Shared module `Money` used by the dependency fixtures. `addPence` adds two integers of pence. `render` formats a
pence value as pounds and pence with a dot and no padding, so 5 renders as `0.5`.

## Grill Log

- **Q:** Why represent money as pence in integers? **A:** The file's comment states that pence keeps amounts whole,
  so there is never a half penny to round.

## Referenced by

dependency/app/src/Main · dependency/absent/src/Main · dependency/tableform/src/Main
