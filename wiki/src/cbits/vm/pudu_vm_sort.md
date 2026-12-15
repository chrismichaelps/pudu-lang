---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_sort.c"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, sort]
aliases: [VM Integer Sort]
---

# VM Integer Sort

## Purpose and interface

In-place sort for unboxed 64-bit integer arrays in the bytecode virtual machine. It is an introsort:
median-of-three quicksort, a heapsort fallback when recursion gets too deep, and insertion sort for
small partitions.

The sort uses no heap allocation. Its worst case is bounded by the depth guard, so the result does
not depend on the platform's `qsort`. A flag argument chooses ascending or descending order.

## Grill Log

- **Q:** Why not use the platform's `qsort`? **A:** Its behaviour and speed differ by platform, and
  the depth guard gives a worst case the engine can rely on.
- **Q:** Why a heapsort fallback? **A:** When partitions keep degenerating, the fallback finishes the
  sort without quicksort's bad case.

## Referenced by

[[Backend Runtime]]
