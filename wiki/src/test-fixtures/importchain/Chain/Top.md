---
type: module
path: "@root/test-fixtures/importchain/Chain/Top.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, imports]
aliases: [Chain Top]
grammar: "[[grammar/pudu]]"
---

# Chain Top

## Purpose and interface

Top link of the import chain fixture. It imports [[Chain Middle]] as `Middle` and exports `doubled`,
which returns `Middle.grown() * 2`, so `42` when the base is intact. [[Importchain Main]] calls it.

## Grill Log

- **Q:** Why is the entry module given only the top link? **A:** The entry module imports only
  `Chain.Top`, so the two lower links must resolve through it without being imported directly.

## Referenced by

[[Importchain Main]] · [[Testing]]
