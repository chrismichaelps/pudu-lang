---
type: module
path: "@root/test-fixtures/stdlib/UsesHashMap.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, data structure]
aliases: [Uses Hash Map]
---

# Uses Hash Map

## Purpose and interface

Checks the hash map with a key type whose hash tells nothing apart, so every lookup is a collision. The fixture also checks that the hash map agrees with the ordered map.

## Grill Log

- **Q:** Why use a key whose hash never differs? **A:** A hash map that answers from the hash alone would pass ordinary keys, so only a key where the hash cannot decide shows the equality check is consulted.
- **Q:** What do the added checks cover?
  **A:** `exchange`, `insertIfAbsent`, `getOrInsert` and `take` on present and absent keys; the fixture
  now holds 53 checks.

## Referenced by

[[00-INDEX]]
