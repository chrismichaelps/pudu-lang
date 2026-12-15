---
type: module
path: "@root/test-fixtures/stdlib/UsesDbQueryShapeAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, database]
aliases: [Uses Db Query Shape All]
---

# Uses Db Query Shape All

## Purpose and interface

Checks every export of the query builder and the shape module. A value must travel beside the statement text and never appear inside it; each check that could show a leak reads the text back and counts the values beside it. Names are refused rather than quoted across the injection shapes, and placeholders in a statement built from two halves must continue their numbering from the first half.

## Grill Log

- **Q:** Why are unsafe names refused rather than escaped? **A:** A name that was quoted incorrectly looks handled while still reaching the statement, so refusing it keeps the failure visible.

## Referenced by

[[00-INDEX]]
