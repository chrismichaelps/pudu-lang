---
type: module
path: "@root/test-fixtures/stdlib/UsesLabels.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, control flow]
aliases: [Uses Labels]
---

# Uses Labels

## Purpose and interface

Checks labelled loops: a search of a grid that ends the outer loop from the inner one, the first power of two over a bound, and counting until a negative value.

## Grill Log

- **Q:** Why is a label needed in the search? **A:** Without a label, the break would end only the inner row and the outer loop would start the next row.

## Referenced by

[[00-INDEX]]
