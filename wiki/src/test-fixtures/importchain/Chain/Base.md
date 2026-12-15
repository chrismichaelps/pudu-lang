---
type: module
path: "@root/test-fixtures/importchain/Chain/Base.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, imports]
aliases: [Chain Base]
grammar: "[[grammar/pudu]]"
---

# Chain Base

## Purpose and interface

Root of the import chain fixture. It exports `seed`, which returns `20`. [[Chain Middle]] imports it
and [[Chain Top]] reaches it through that middle link.

## Grill Log

- **Q:** Why is the chain three modules deep rather than one? **A:** The fixture checks that a value
  exported at the bottom of the chain is still reachable from the entry module through aliased
  imports at each step.

## Referenced by

[[Chain Middle]] · [[Testing]]
