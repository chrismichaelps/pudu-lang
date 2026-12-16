---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Heap.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, collections, priority-queue]
aliases: [Std Heap]
---

# Std Heap

## Purpose and interface

A priority structure whose smallest element is always available at the root.

- `type Heap[T] = { tree: Pairing[T], count: Int }` over `type Pairing[T] = Empty | Node(T, Array[Pairing[T]])`.
- Construction: `empty`, `one`, `fromArray`.
- Operations: `push`, `peek`, `pop`, `dropMin`, `pushPop`, `replace`, `merge`, `union`.
- Bulk reads: `toSortedArray`, `smallest(count)`, `toArray`, `size`, `isEmpty`, `contains`.
- Transforms: `filter`, `map`.
- `Heap[T]` is now a record `{ tree: Pairing[T], count: Int }`; the tree type is `Pairing[T]`.
  `contains` requires `Ord + Eq`.

Each node holds a value no larger than its children.

## Grill Log

- **Q:** Why are removed roots rejoined in two passes?
  **A:** Folding the children together left to right would leave a tree as deep as the number of
  children, and each later removal would walk all of it. Pairing first and folding the pairs keeps
  the depth bounded.
- **Q:** Why does `pushPop` return the new minimum without restructuring when the value is smaller
  than the root?
  **A:** If the value is not greater than the root, it is itself the minimum, so the heap is returned
  unchanged and no children are rejoined.
- **Q:** Why are `filter` and `map` rebuilt rather than carried over?
  **A:** A transform may not respect the ordering the old heap was arranged by, so the result is built
  again from its elements.
- **Q:** Why does the heap carry its count?
  **A:** The size was a walk of every node; every operation knows how the count changes, so carrying it
  makes `size` and `isEmpty` field reads.
- **Q:** How does `contains` avoid visiting every node?
  **A:** Nothing beneath a node is smaller than it, so a subtree whose root comes strictly after the
  wanted element is skipped, and the walk stops at the first match. `toArray` and `contains` use an
  explicit stack rather than recursion.

## Referenced by

[[Standard Library]]
