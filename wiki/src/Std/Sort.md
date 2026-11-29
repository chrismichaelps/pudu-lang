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

Production-grade general-purpose sorting and selection in the standard library, centred on **`qsort`** (3-way Dutch National Flag **introsort**: Quicksort with median-of-3 pivot selection, 3-way partitioning for duplicate-heavy inputs, Insertion Sort for small subarrays <= 16, and Heapsort fallback when recursion depth exceeds $2 \lfloor \log_2 n \rfloor$).

Exports:
- `qsort[T: Ord](items: &Array[T]) -> Array[T]`: ascending introsort ($O(n \log n)$ worst-case, $O(n)$ on all-equal arrays).
- `qsortDesc[T: Ord](items: &Array[T]) -> Array[T]`: descending introsort.
- `qsortBy[T](items: &Array[T], cmp: fn(T, T) -> Int) -> Array[T]`: introsort using a C-style 3-way comparator (`< 0`, `0`, `> 0`).
- `qsortOn[T, K: Ord](items: &Array[T], key: fn(T) -> K) -> Array[T]`: introsort ordered by a projected key.
- `isSorted[T: Ord](items: &Array[T]) -> Bool` / `isSortedBy[T](items: &Array[T], cmp: fn(T, T) -> Int) -> Bool`: $O(n)$ sortedness checks.
- `nthElement[T: Ord](items: &Array[T], k: Int) -> Option[T]`: $O(n)$ average 3-way Quickselect for the `k`-th smallest element (0-based).
- `partition[T](items: &Array[T], pred: fn(T) -> Bool) -> (Array[T], Array[T])`: partitions into `(matching, rest)` preserving relative order.
- `dedupSorted[T: Eq](items: &Array[T]) -> Array[T]`: removes consecutive equal elements from a sorted array.

## Invariants

- Pure: never mutates the caller's `&Array[T]`; works on an owned copy and returns the sorted `Array[T]`.
- Worst-case $O(n \log n)$ time even on adversarial inputs (already sorted, reverse sorted, organ-pipe, all-equal).
- `nthElement` returns `None` when `k < 0` or `k >= items.length()`.

## Negative Logic

- No quadratic pivot traps: median-of-3 + 3-way partitioning + heapsort depth guard eliminate $O(n^2)$ blowups.
- No panics on empty or 1-element arrays.

## Resolved Grill Log

- **Q:** Why 3-way introsort instead of textbook 2-way quicksort? **A:** Textbook quicksort degrades to $O(n^2)$ on sorted, reverse-sorted, or all-duplicate arrays. 3-way Dutch National Flag partitioning makes duplicate-heavy inputs linear $O(n)$, Insertion Sort speeds up small partitions (<= 16), and Heapsort fallback guarantees strict $O(n \log n)$ worst-case complexity matching C++ `std::sort` and Rust `sort_unstable`.

## Referenced by

[[src/Std/_MOC]] · [[UsesStdSortAndPrint Fixture]]
