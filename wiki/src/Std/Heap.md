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

- `type Heap[T] = Empty | Node(T, Array[Heap[T]])`.
- Construction: `empty`, `one`, `fromArray`.
- Operations: `push`, `peek`, `pop`, `dropMin`, `pushPop`, `replace`, `merge`, `union`.
- Bulk reads: `toSortedArray`, `smallest(count)`, `toArray`, `size`, `isEmpty`, `contains`.
- Transforms: `filter`, `map`.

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

## Referenced by

[[Standard Library]]
