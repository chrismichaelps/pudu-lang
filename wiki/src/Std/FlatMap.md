---
type: module
path: "@root/lib/Std/FlatMap.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, flatmap, hashtable, performance]
aliases: [Std FlatMap]
---

# Std FlatMap

## Purpose

Ultra-high-performance flat hash table utilizing 1-byte control metadata per slot and 7-bit fingerprint
matching to eliminate pointer chasing and false key comparisons.

## Interface

Exports:
- `FlatMap[V]`: Fast flat hash map mapping `UInt64` keys to arbitrary values `V`.
- `empty(initialCapacity: Int) -> FlatMap[V]`: Construct empty table with power-of-two capacity.
- `size(target: &FlatMap[V]) -> Int`: Number of active pairings.
- `isEmpty(target: &FlatMap[V]) -> Bool`: Check if empty.
- `get(target: &FlatMap[V], key: UInt64) -> Option[V]`: Lookup by 64-bit key.
- `getOr(target: &FlatMap[V], key: UInt64, fallback: V) -> V`: Lookup with fallback.
- `containsKey(target: &FlatMap[V], key: UInt64) -> Bool`: Membership check.
- `insert(target: &FlatMap[V], key: UInt64, value: V) -> FlatMap[V]`: Add or replace pairing. A new key rebuilds the table first when fewer than a quarter of slots would stay empty, counting removed slots as used; replacing a held key never rebuilds.
- `remove(target: &FlatMap[V], key: UInt64) -> FlatMap[V]`: Delete pairing; the removed slot is counted by `deleted`.
- `entries(target: &FlatMap[V]) -> Array[(UInt64, V)]`: Materialize all entries in slot order.

## Governance

- Probing inspects control metadata; 7-bit fingerprint matching avoids evaluating slot keys when absent.
- The record has five fields: `capacity`, `count`, `deleted` (removed slots), `ctrl` and `slots`. Hand-written `FlatMap{...}` literals must supply `deleted`.
- Rebuild doubles the capacity when the live count needs it; otherwise it keeps the capacity and clears removed slots. The capacity is always a power of two of at least sixteen.
- Pure functional semantics: modifications return a new `FlatMap` snapshot.

## Grill Log

- **Q:** How does FlatMap compare to HashMap? **A:** HashMap uses bucket arrays of entry records; FlatMap stores slots in a flat table with 1-byte control metadata, eliminating intermediate node allocations and reducing cache misses.
- **Q:** Does FlatMap support non-UInt64 keys? **A:** FlatMap specializes on 64-bit keys (such as hashes, IDs, or bitsets); generic keys can be hashed into UInt64 keys.

- **Q:** Why count removed slots when deciding to grow? **A:** Removed slots fill probe chains just as live pairs do. Counting only live pairs let a churned table run out of empty slots, and inserts then lost their keys. The `deleted` field keeps the threshold honest.
- **Q:** Why does replacing a key never grow the table? **A:** Replacement adds no slot, so a rebuild at the threshold only wasted memory.

## Referenced by

[[src/Std/_MOC]] · [[Backend Representation Specialization]] · [[Std HashMap]]
