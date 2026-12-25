---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Pack.hs"
fidelity: Active
layer: 1
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Pack]
---

# Eval Vm Tagged Pack

## Purpose and interface

Layer 1 conversion between evaluator values and 16-byte tagged slots. Packing runs before a region
executes. Reading back runs after it halts, for the writeback. It imports [[Eval Vm Tagged Kind]].

## Packing

| Value | Packed as |
|---|---|
| integer of a classified kind | kind word from the spec, 64-bit payload |
| `Float64`, `Bool` | kind word, payload |
| `Str`, `Bytes` | zero-copy UTF-8 slice |
| array | element kind word, `len`, pointer to packed elements |
| record | owner, declared field order, scalar fields |
| `Option` | `VARIANT` value, tag 0 for `None`, tag 1 for `Some`, payload the 64-bit bits of a scalar |
| map | kind 10 (MAP), `len` the entry count, pointer to `pudu_map_t` |

A map is packed unindexed: `cap` is zero and `slots` holds the entries in key order. The first map
operation inside the VM builds the open-addressing index in the arena. Keys are any classified integer
kind; values are any scalar.

## Writeback

The writeback rebuilds each outer name from its register:

- a map is rebuilt in key order,
- an `Option` becomes `Some` or `None`,
- a record keeps its owner and declared field order,
- an array keeps the element kind the region produced, and any classified element kind is allowed.

## Invariants

- The packed form is a copy. The evaluator's values are not changed until the writeback.
- Packing and the writeback agree on the layout of every kind, so a round trip returns the same value.
- A map's key order is the evaluator's key order.

## Dependencies and consumers

Requires [[Eval Vm Tagged Kind]]. Consumed by [[Eval Vm Tagged State]], [[Eval Vm Tagged Run]],
and [[Eval Vm Tagged Aggregate]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why pack maps unindexed? **A:** The evaluator's map is already sorted by key, so a copy in that
  order is correct and cheap. The index is built only when a region actually uses the map, so a loop that
  only reads its length pays nothing extra.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Run]] · [[src/Pudu/Eval/_MOC]] · [[pudu-vm-map]]

## Carried sums (#1351)

- A carried sum packs into one slot: the variant's position is the tag and the payload word is the value. The slot holds no storage of its own, so a copied kind stays a plain word.
