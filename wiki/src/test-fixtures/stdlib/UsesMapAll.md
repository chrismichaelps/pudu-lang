---
type: module
path: "@root/test-fixtures/stdlib/UsesMapAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, collections]
aliases: [Uses Map All]
---

# Uses Map All

## Purpose and interface

Checks every export of the map module against a stated answer. Keys come back in order, so a map is compared as its pairs. The empty map is asked the same questions as a full one, since a fold with nothing to fold and an extreme with no answer are where errors appear.

## Grill Log

- **Q:** Why ask the empty map the same questions? **A:** The empty case is the first a caller reaches and the last a test writer tries.
- **Q:** What do the added checks cover?
  **A:** `exchange`, `take` and `getOrInsert` on present and absent keys; the fixture now holds 66 checks.

## Referenced by

[[00-INDEX]]
