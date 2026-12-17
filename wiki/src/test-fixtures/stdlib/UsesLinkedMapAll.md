---
type: module
path: "@root/test-fixtures/stdlib/UsesLinkedMapAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, data structure]
aliases: [Uses Linked Map All]
---

# Uses Linked Map All

## Purpose and interface

Checks every export of the linked map against the order keys were put in. The result is compared as a sequence, so an ordering that sorted its keys cannot pass. Writing to an existing key leaves it in place, and touching a key moves it to the end.

## Grill Log

- **Q:** Why is the sample built out of alphabetical order? **A:** A map that sorted its keys would answer alphabetically for an alphabetical sample, so the sample is out of order to show insertion order is kept.
- **Q:** What do the added checks cover?
  **A:** the entry operations, and 300 rounds of moving keys to the back compared against a plain list of
  keys after every round, through renumbering, then draining by `removeOldest` and refilling; 49 checks.

## Referenced by

[[00-INDEX]]
