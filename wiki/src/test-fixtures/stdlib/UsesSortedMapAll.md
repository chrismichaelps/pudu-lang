---
type: module
path: "@root/test-fixtures/stdlib/UsesSortedMapAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Sorted Map All]
---

# Uses Sorted Map All

## Purpose and interface

Every export of `Std.SortedMap`, checked against stated order.

The order is the whole point, so the neighbour lookups are checked at a key that is present and one that is not: `floor` and `lower` differ only when the key is there, as do `ceiling` and `higher`, and a pair that confused them would be right for every key that is missing.

Imports:

- `import Std.Option as Option`
- `import Std.SortedMap as SortedMap`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Built in order, whatever order the pairs came in.
- **Q:** What do the added checks cover?
  **A:** a merge with a map ordered the other way (the insert fallback), `fromPairs` keeping the last value
  of a repeated key, and `exchange`, `take` and `getOrInsert`; the fixture now holds 53 checks.

## Referenced by

[[Std Option]] · [[Std SortedMap]]
