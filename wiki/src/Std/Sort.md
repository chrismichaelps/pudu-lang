---
type: module
path: "@root/lib/Std/Sort.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, sort, algorithm]
aliases: [Std Sort]
---

# Std Sort

## Purpose and interface

Sorting and selection over arrays, built on the array method `sortBy`: a stable merge of ascending runs. Equal items keep their arrival order, and every input sorts in time proportional to its length times its logarithm.

Exports:
- `qsort[T: Ord](items: &Array[T]) -> Array[T]`: ascending order.
- `qsortDesc[T: Ord](items: &Array[T]) -> Array[T]`: descending order; equal items keep their arrival order.
- `qsortBy[T](items: &Array[T], cmp: fn(T, T) -> Int) -> Array[T]`: ordered by a three-way comparator (negative, zero, positive).
- `qsortOn[T, K: Ord](items: &Array[T], key: fn(T) -> K) -> Array[T]`: ascending order of a projected key.
- `isSorted[T: Ord](items: &Array[T]) -> Bool` / `isSortedBy[T](items: &Array[T], cmp: fn(T, T) -> Int) -> Bool`: one pass over adjacent pairs.
- `nthElement[T: Ord](items: &Array[T], k: Int) -> Option[T]`: the `k`-th smallest item (0-based), read from a sorted copy.
- `dedupSorted[T: Ord](items: &Array[T]) -> Array[T]`: each run of equal items in a sorted array kept once.

`partition` lives in `Std.List`.

## Invariants

- Pure: never mutates the caller's `&Array[T]`; returns a new array.
- Stable: items that compare level keep their relative order, in every export.
- `nthElement` returns `None` when `k < 0` or `k >= items.length()`.

## Negative Logic

- No input forces quadratic work; there is no pivot to choose badly.
- Empty and one-item arrays return at once.

## Resolved Grill Log

- **Q:** Why build on `sortBy` rather than a dedicated in-place quicksort builtin? **A:** A 3-way introsort builtin (`qsortBy`) was built and measured on both backends. Once native array updates stopped copying (#1082), it sorted 512,000 integers in 0.92 s against 0.65 s for `sortBy`: a quicksort makes more comparator calls than a run merge, and a comparator call is the dominant cost. `sortBy` is faster, stable, and already a builtin, so the module adds no new built-in method; the built-in surface stays minimal.
- **Q:** Why keep the `qsort` names? **A:** They are the module's published interface; the names say "sort", the documentation says how.

## Referenced by

[[src/Std/_MOC]] · [[UsesStdSortAndPrint Fixture]]
