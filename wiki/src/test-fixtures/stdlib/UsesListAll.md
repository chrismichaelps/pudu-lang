---
type: module
path: "@root/test-fixtures/stdlib/UsesListAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, collections]
aliases: [Uses List All]
---

# Uses List All

## Purpose and interface

Checks every export of the list module. Each check names the whole result rather than a length or single element, so a function returning the right shape with the wrong contents fails. The empty case of each optional answer is checked beside the present one.

## Grill Log

- **Q:** Why check the whole result rather than its length? **A:** A function can return the right length with the wrong contents, so the full sequence is compared.

## Referenced by

[[00-INDEX]]
