---
type: module
path: "@root/test-fixtures/stdlib/UsesRelationalMaps.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Relational Maps]
---

# Uses Relational Maps

## Purpose and interface

What the three relational maps promise, weighted toward the invariants that are easy to break: a two-way map staying a bijection when a value collides, a multi-map never reporting a key whose values ran out, and a partial index staying in step with the entries it indexes.

Each check answers 1, so the total names how many held.

Imports:

- `import Std.BiMap as BiMap`
- `import Std.MultiKeyMap as MultiKeyMap`
- `import Std.MultiMap as MultiMap`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A colliding value displaces the earlier binding rather than leaving both, so the map does not grow and the old left value is gone entirely.

## Referenced by

[[Std BiMap]] · [[Std MultiKeyMap]] · [[Std MultiMap]]
