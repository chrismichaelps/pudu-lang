---
type: module
path: "@root/test-fixtures/stdlib/UsesForeignRecords.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign interface]
aliases: [Uses Foreign Records]
---

# Uses Foreign Records

## Purpose and interface

Passes an ordinary record across the foreign boundary by value. Records are the common shape of colours, points and rectangles, and the declaration states which ones cross.

## Grill Log

- **Q:** Why pass records by value? **A:** Most foreign functions worth calling take such records, so a boundary admitting only scalars would admit almost nothing real.

## Referenced by

[[00-INDEX]]
