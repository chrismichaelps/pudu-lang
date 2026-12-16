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
construction, lookup, insert, remove, and growth. Entries live in the arena. The header is new in #1212.

| Field | Role |
|---|---|
| `cap` | slot capacity of the index; zero while the map is packed and unindexed |
| `count` | number of entries |
| `slots` | the table of entries, or the packed entries in key order while `cap` is zero |
| `used` | occupied slots of the index |

## Behavior

- A map from the evaluator is packed unindexed: `cap` is zero and `slots` holds the entries in key order.
- The first map operation builds the index in the arena: splitmix64 hash of the key, linear probing.
- Removal uses backward-shift deletion, so no tombstones remain and probe lengths stay bounded.
- The index grows when the load reaches 70 percent.
- Keys are any classified integer kind; values are any scalar.

## Invariants

- `used` counts occupied slots of the index. It never exceeds `cap`.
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

## Referenced by

[[cbits/_MOC]] · [[Eval Vm Tagged Aggregate]] · [[Eval Vm Tagged Pack]] · [[pudu-vm-core]] · [[VM-COVERAGE]]
