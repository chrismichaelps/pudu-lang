---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Deque.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, collections, queue]
aliases: [Std Deque]
---

# Std Deque

## Purpose and interface

A double-ended queue built from two arrays.

- `type Deque[T] = { front, back }`, where `front` is stored reversed.
- Construction: `empty`, `fromArray`, `toArray`.
- Ends: `pushFront`, `pushBack`, `front`, `back`, `popFront`, `popBack`, `dropFront`, `dropBack`.
- Queries: `isEmpty`, `length`, `get(position)` counted from the front.
- Transforms: `map`, `filter`, `fold`, `reversed`, `concat`, `contains`.

## Grill Log

- **Q:** Why is the front stored reversed?
  **A:** Taking from the front and adding to the back are then both work at the end of an array,
  where an array is cheap. Taking from the front of a plain array moves every element.
- **Q:** What happens when the front array is empty and a front element is taken?
  **A:** The back array is split at its midpoint. The earlier half is reversed into the new front and
  the later half stays as the back, so each element moves a bounded number of times.
- **Q:** Why does `popFront` answer the element and the rest together?
  **A:** A caller taking the next item almost always wants the remainder, and the split is done once
  for both.

## Referenced by

[[Standard Library]]
