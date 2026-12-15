---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Set.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, collections, set]
aliases: [Std Set]
---

# Std Set

## Purpose and interface

Functions over the `Set[T]` type, which keeps its members in order. Every function returns a new set
and leaves its input unchanged.

- Construction: `empty`, `singleton`, `fromArray` (duplicates dropped).
- Queries: `size`, `isEmpty`, `contains`.
- Change: `insert` and `remove`, both safe to repeat.
- Views: `toArray`, which lists members in the set's own order.

The file also holds further operations for combining sets, which the module's own documentation
introduces through `insertAll` and `union`.

## Grill Log

- **Q:** Why does `fromArray` not keep the array's order?
  **A:** A set orders its members itself, which is what makes membership tests and merges cheap. The
  listing is therefore the same for two sets holding the same members.
- **Q:** Why does removing an absent member not fail?
  **A:** Removal is safe to repeat, so a caller does not need a membership check first.

## Referenced by

[[Standard Library]]
