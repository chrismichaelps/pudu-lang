---
type: module
path: "@root/test-fixtures/stdlib/UsesIntMap.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, data structure]
aliases: [Uses Int Map]
---

# Uses Int Map

## Purpose and interface

Checks the integer-keyed map: empty and singleton maps, lookups, membership, insertion and removal across key boundaries.

## Grill Log

- **Q:** Are empty and singleton maps tested first? **A:** Yes, they are the first checks, so a broken base case is reported before the larger operations.

## Referenced by

[[00-INDEX]]
