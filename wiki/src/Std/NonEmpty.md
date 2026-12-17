---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/NonEmpty.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, collections, non-empty]
aliases: [Std NonEmpty]
---

# Std NonEmpty

## Purpose and interface

A sequence that is known to hold at least one element, so its first, last, minimum and maximum
are values rather than options.

- `type NonEmpty[T] = { head: T, tail: Array[T] }`.
- Construction: `one`, `make(head, tail)`, `fromArray` (the only path from ordinary data, answering `Option`).
- Conversion and access: `toArray`, `first`, `last`, `rest`, `length`.
- Transforms that keep the guarantee: `map`, `prepend`, `append`, `concat`, `reversed`, `sortBy`, `sorted`.
- Folds: `reduce` (starts from the head), `fold` (starts from a given value), `minimumBy`, `maximumBy`,
  `minimum`, `maximum`.
- Queries: `contains`, `all`, `any`, `find`; `filter` answers an ordinary array because it may remove
  every element.
- Grouping: `groupBy` and `group` gather adjacent equal elements into non-empty runs.

## Grill Log

- **Q:** Why does `filter` answer a plain array instead of a `NonEmpty`?
  **A:** A filter can remove every element, so the result cannot promise one. The type says so in the
  signature.
- **Q:** Why does `minimumBy` keep the earliest of tied elements?
  **A:** The scan replaces the best value only when a later element is strictly before it, so ties keep
  the first one seen.
- **Q:** Why does `groupBy` compare only neighbours?
  **A:** Runs are formed from adjacent elements, so equal values separated by others land in separate
  groups. `sorted` is applied first when every equal value should share a group.

## Referenced by

[[Standard Library]]
