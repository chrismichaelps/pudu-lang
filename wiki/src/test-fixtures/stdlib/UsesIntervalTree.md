---
type: module
path: "@root/test-fixtures/stdlib/UsesIntervalTree.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, data structure]
aliases: [Uses Interval Tree]
---

# Uses Interval Tree

## Purpose and interface

Checks the interval tree: interval validation (a low bound above the high bound is refused, and a point interval is accepted), the empty tree, single insertion and point queries.

## Grill Log

- **Q:** Is a reversed interval accepted? **A:** No, interval construction refuses a low bound above the high bound.

## Referenced by

[[00-INDEX]]
