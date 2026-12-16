---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Map.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, collections, map]
aliases: [Std Map]
---

# Std Map

## Purpose and interface

Functions over the `Map[K, V]` type, which keeps its entries in key order. Every function returns
a new map and leaves its input unchanged.

- Construction: `empty`, `singleton`, `fromPairs`, `fromPairsWith`, `tally`, `groupBy`, `mergeAll`.
- Lookup: `size`, `isEmpty`, `get`, `getOr`, `containsKey`, `notContainsKey`, `least`, `greatest`.
- Change: `insert`, `insertIfAbsent`, `remove`, `adjust`, `upsert`, `alter`, `update`,
  `removeLeast`, `removeGreatest`.
- Combination: `merge`, `mergeWith`, `intersectWith`, `without`, `withoutKeys`, `restrictTo`,
  `keysNotIn`.
- Transform and filter: `mapValues`, `mapKeys`, `filterValues`, `filterKeys`, `partition`,
  `invert`, `fold`, `findKey`, `all`, `any`, `countValues`.
- Views: `keys`, `values`, `pairs`, `toArray`, `keySet`.
- Previous value: `exchange`, `take` and `getOrInsert` (since 0.1.5) return the previous value alongside
  the updated map.

## Grill Log

- **Q:** Why does `merge` let the right-hand map win?
  **A:** Overrides are written last. Defaults go on the left and the specific settings on the right,
  so layering configuration sources reads in the order it is applied.
- **Q:** Why does `mapKeys` keep the later entry when two keys collide?
  **A:** Collisions follow the same rule as insertion, so the result is what inserting the transformed
  entries in key order would produce.
- **Q:** Why does `upsert` apply the transform to the starting value when the key is absent?
  **A:** The transform runs exactly once on either path, so a counter started at zero and incremented
  on each call needs no separate branch.
- **Q:** Why return a pair rather than offering a separate lookup?
  **A:** A caller that needs both the old value and the new map would otherwise search twice; the pair
  answers both from one call.

## Referenced by

[[Standard Library]]
