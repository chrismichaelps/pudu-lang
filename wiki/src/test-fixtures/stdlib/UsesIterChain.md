---
type: module
path: "@root/test-fixtures/stdlib/UsesIterChain.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, iteration]
aliases: [Uses Iter Chain]
---

# Uses Iter Chain

## Purpose and interface

Checks a sequence the program declares itself and the adapters and terminal operations it receives from the trait. Each end is asked once and each item is produced once, and pipelines read in order.

## Grill Log

- **Q:** How often is each end of a chain asked? **A:** Once. The fixture checks that a chained sequence does not ask its ends twice.

## Referenced by

[[00-INDEX]]
