---
type: module
path: "@root/test-fixtures/importchain/Chain/Middle.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, imports]
aliases: [Chain Middle]
grammar: "[[grammar/pudu]]"
---

# Chain Middle

## Purpose and interface

Middle link of the import chain fixture. It imports [[Chain Base]] as `Base` and exports `grown`,
which returns `Base.seed() + 1`, so `21`.

## Grill Log

- **Q:** Why does this module compute a value from the base rather than re-export it? **A:** The
  computation forces the call to resolve through the alias at this link, which a plain re-export
  would not exercise.

## Referenced by

[[Chain Top]] · [[Testing]]
