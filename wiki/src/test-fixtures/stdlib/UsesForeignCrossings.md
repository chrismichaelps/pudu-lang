---
type: module
path: "@root/test-fixtures/stdlib/UsesForeignCrossings.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign interface]
aliases: [Uses Foreign Crossings]
---

# Uses Foreign Crossings

## Purpose and interface

Passes each scalar argument class across the foreign boundary, and a flat record carrying text and a full-width unsigned integer.

## Grill Log

- **Q:** Why test every scalar class? **A:** Each class is passed by the boundary separately, so one passing check per class shows each arrives unchanged.

## Referenced by

[[00-INDEX]]
