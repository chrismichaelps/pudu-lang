---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Tuple.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, tuple, pair]
aliases: [Std Tuple]
---

# Std Tuple

## Purpose and interface

Functions over two-member tuples.

- Access: `first`, `second`, `of`, `duplicate`.
- Reshape: `swap`, `mapFirst`, `mapSecond`, `mapBoth`.
- Argument form: `curry` turns a two-argument function into one that takes a pair, and `uncurry` does
  the reverse.

## Grill Log

- **Q:** Why is there a `mapBoth` that requires both members to share one type?
  **A:** A single function can only transform both members when they have the same type. Pairs of
  different types use `mapFirst` and `mapSecond` instead.

## Tuple parts and array items (#1408, #1409)

`first` and `second` are the functions that `pair.first` and `pair.second` read. `toArray` answers the two members of a pair of one type as an array, and `fromArray` answers `Some` of the pair for an array of exactly two elements (0.1.6, #1408).

## Referenced by

[[Standard Library]]
