---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_map.h"
fidelity: Active
layer: 1
tags: [module, runtime, performance, vm, native]
aliases: [Pudu VM Map]
---

# Pudu VM Map

## Purpose and interface

Layer 1 map table of the tagged VM. It holds the `pudu_map_t` record and the operations on it: index
construction, lookup, insert, remove, and growth. A map is keyed by a whole number, a character or text. Entries live in the arena.

| Field | Role |
|---|---|
| `cap` | slot capacity of the index; zero while the map is packed and unindexed |
| `count` | number of entries |
| `slots` | the table of entries, each a key and a value, or the packed entries in key order while `cap` is zero |
| `used` | 0 for a free slot; otherwise a mark from the hash of the slot's key, so most unequal keys are passed over without a comparison |

## Behavior

- A map from the evaluator is packed unindexed: `cap` is zero and `slots` holds the entries in key order.
- The first map operation builds the index in the arena: linear probing over a splitmix64 mix of the key. Text is hashed a
  word at a time with its length. The seed is where the map stands in memory, so the text of a key cannot choose which keys collide.
- Removal uses backward-shift deletion, so no tombstones remain and probe lengths stay bounded.
- The index grows when the load reaches 70 percent.
- A lookup compares the mark in `used` before the key, so a key is compared only with slots whose mark agrees.
- Keys are a whole number, a character or text, and every key of one map has one kind. Text keys are compared by their bytes.
  Values are of any kind that may stand inside another.
- `MAP_GET` answers an Option. A value of one word is answered in the word. Any other value is copied to an arena cell of
  its own, so a later write to the entry does not change an answer already held. A failed allocation is out of memory.

## Invariants

- `used` counts occupied slots of the index. It never exceeds `cap`.
- A used byte of an occupied slot is never zero, since a mark always has its top bit set.
- Growth keeps every key reachable by its probe sequence.
- The packed form and the indexed form hold the same entries.
- The map header is allocated in the arena, so a re-run after arena growth rebuilds it from the packed input.

## Dependencies and consumers

Requires [[pudu-vm-value]] for the value kinds and [[pudu-vm-core]] for the arena. Consumed by the
interpreters and the JIT through the MAP opcodes (62 to 66, see [[pudu-vm-isa]]), and by the packing and
writeback code in [[Eval Vm Tagged Pack]] and [[Eval Vm Tagged Aggregate]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why index lazily instead of packing an index with the map? **A:** The first map operation indexes
  the packed entries, so a region that only reads a map's length never builds the table. The packed form is
  already in key order, so the copy from the evaluator needs no rebuilding.

Resolved 2026-12-25.

- **Q:** Why mark each slot with part of its key's hash, and seed the hash from the map's place in memory? **A:** The seed
  stops the text of a key from choosing which keys collide, so a loop cannot be made to probe one long chain. The mark lets
  most keys that are not equal be passed over with one byte comparison, so the key's text is compared only when the mark
  agrees.

## Referenced by

[[cbits/_MOC]] · [[Eval Vm Tagged Aggregate]] · [[Eval Vm Tagged Pack]] · [[pudu-vm-core]] · [[VM-COVERAGE]]
