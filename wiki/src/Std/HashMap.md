---
type: module
path: "@root/lib/Std/HashMap.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, hash-map]
aliases: [Std HashMap]
---
# Std HashMap
## Purpose
Provide persistent expected-constant-time key lookup with deterministic insertion-order traversal.
## Interface
The initial surface is empty/singleton/from-array, size/empty, contains/get/get-or,
insert/insert-with/remove, keys/values/entries, map/filter/fold/merge/equality, and ordered conversion. `exchange`, `insertIfAbsent`, `getOrInsert` and `take` (since 0.1.5) store or
remove and answer the previous value from one bucket lookup; `map` and `filter` walk the buckets directly.
## Governance and algorithm
Keys require `Eq + Hash`. Runtime bucket storage is opaque and indexed; collisions compare keys with
`Eq`. A separate first-insertion order keeps iteration deterministic across runtime hash seeds.
## Grill Log
- **Q:** Implement with `Map[Int, Array[(K,V)]]`? **A:** No. _Rationale:_ that keeps logarithmic
  bucket selection and adds hashing overhead. _Rejected:_ layout-dependent iteration; partial get.
- **Q:** Why does a replace write the entry in place instead of removing and re-inserting it?
  **A:** The bucket is copied once into a local and the slot assigned, which keeps the entry's position
  and costs one copy; removing then inserting shifted the bucket twice.
- **Q:** Why do `map`, `filter` and `equals` no longer sort the keys first?
  **A:** Their result does not depend on visiting order, so walking the buckets as stored is enough; the
  sort was work with no effect on the answer.
## Referenced by
[[src/Std/_MOC]] · [[Std Order]] · [[Eval Hash Map]] · [[ADR-0015-hash-contract-and-hash-map]]
