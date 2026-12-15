---
type: module
path: "@root/test-fixtures/stdlib/UsesFunctionShowAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, text]
aliases: [Uses Function Show All]
---

# Uses Function Show All

## Purpose and interface

Checks every export of the function-composition and rendering modules. The composers are checked with functions that do not commute so that compose and pipe cannot stand in for one another, and the two renderers are checked for their quoting difference.

## Grill Log

- **Q:** Why use functions that do not commute? **A:** Compose and pipe differ only in which function runs first, so a pair whose order does not matter would let either pass.

## Referenced by

[[00-INDEX]]
