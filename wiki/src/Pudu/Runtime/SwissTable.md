---
type: module
path: "@root/src/Pudu/Runtime/SwissTable.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, hashtable, swisstable]
aliases: [Runtime SwissTable Kernels]
---

# Runtime SwissTable Kernels

## Purpose, interface and invariants

`Pudu.Runtime.SwissTable` is the shared identity of the flat table: the key hash, the control-byte values, and the rebuild rule. The evaluator table and the native runtime both take these definitions from here, so their slot layout, probe order and growth agree.

Exports:
- `ctrlEmpty`: the control byte of a slot that has never held a pair. A probe ends there.
- `ctrlDeleted`: the control byte of a removed slot. A probe passes it, and a new pair may take it.
- `h2Fingerprint`: the seven-bit fingerprint stored in the control byte of a live slot (`hash >> 57`).
- `hashWord64`: the hash both runtimes apply to a 64-bit key.
- `needsRebuild capacity count deleted -> Bool`: true when a new key must first rebuild the table, that is when `(count + deleted + 1) * 4 > capacity * 3`.
- `rebuiltCapacity capacity count -> Int`: the capacity a rebuild produces. It doubles when `(count + 1) * 2 > capacity`, otherwise it keeps the capacity. The result is always a power of two of at least sixteen.

The group-probing table record and its insert, lookup and delete helpers were removed because nothing used them. Probing and table updates live in [[Eval SwissTable]] and in the native flat table kernels.

## Control bytes, hash and rebuild rule

- A table is sound only at a power-of-two capacity of at least sixteen. `rebuiltCapacity` sanitizes a hand-built table with capacity zero or three.
- A new key rebuilds first when fewer than a quarter of slots would stay empty, with removed slots counted as used. This keeps an empty slot for every probe to end on.
- The rebuild copies live pairs in slot order. Doubling happens only when the live count needs it; otherwise the table keeps its capacity and only clears removed slots.
- Replacing a key the table already holds never rebuilds.

## Grill Log

- **Q:** Why use a shared hash and control-byte module instead of one per runtime? **A:** The interpreter and the native runtime must place each key in the same slot and return `entries()` in the same order. One definition keeps the hash, the sentinel bytes and the rebuild threshold from drifting apart.
- **Q:** Why count removed slots toward the rebuild threshold? **A:** Under insert and remove churn, removed slots fill the table. If only live pairs counted, the table could reach a state with no empty slot, and an insert would then return the table unchanged and lose its key. Counting removed slots keeps at least a quarter of slots empty.
- **Q:** Why does replacing an existing key never rebuild? **A:** A replacement uses no new slot, so growing at the threshold only doubled memory without any benefit.
- **Q:** Why are the group-probing record and its helpers gone? **A:** No caller used them. Keeping unused probe code in the shared module would invite a second, untested path to the same table.

## Dependencies and consumers

Consumed by [[Eval SwissTable]], Std Internal FlatMap, and [[Std HashMap]].

## Referenced by

[[src/_MOC]] · [[Backend Representation Specialization]]
