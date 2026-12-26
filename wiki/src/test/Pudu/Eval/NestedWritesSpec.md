---
type: module
path: "@root/test/Pudu/Eval/NestedWritesSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Nested Writes]
---

# Test Eval Nested Writes

## Purpose and interface

Property suite for writes and pushes into an array or record that stands inside another value, for a record held under
another name, and for values given away before a write. Each program is run by the register VM ([[Eval Vm Tagged]]) and
by the evaluator.

The module exports `nestedWritesProperties`, a list of named properties for the test runner. It uses `agrees` from
[[Eval Vm Coverage Tests]].

## Algorithm and invariants

- The writes property runs element and field writes through two and three steps, such as `g[i % 2][i % 3] = ...`,
  `w.spots[i % 2].xs[i % 3] = ...` and `g[i % 2][i % 3] = g[(i + 1) % 2][i % 3] + i`, inside loops of twelve turns.
- The growing property pushes and pops through a field, an element of a field, and an element of an array of arrays,
  for forty turns. It also reads the length of the grown array in the same turn.
- The shared property gives a place away before a write. It stores a row in a name, copies a whole array into another,
  pushes a whole array into an array of arrays, and passes a record to a function that writes its own copy. The value kept by a name
  must stay the value it held when it was given away.
- The random property generates 100 programs. Each runs up to eight statements inside a loop of seven turns, over the
  names `g`, `h`, `row`, `w`, `s`, `all`, and `n`. The statements are writes, pushes, reads, assignments between the
  names, and writes inside an inner loop or a branch.
- Every property compares its result with the evaluator under `PUDU_VM=off`, through `agrees`.

## Failures and negative logic

A property fails when a result differs from the evaluator. A program the checker rejects also fails, because `agrees`
refuses it. A write the planner declines runs on the evaluator, which gives the same answer, so such a loop passes; it
is not counted as lowered.

## Grill Log

- **Q:** Why run random programs over places that share one another? **A:** A write into a nested place is planned from
  the storage it reaches and from what other names hold of that storage. Fixed programs cover the shapes that were
  named in advance. Random statements over the same few names reach the combinations of sharing that a fixed list does
  not name, such as a row given to a name, then written through the grid. Resolved 2026-12-25.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Path]] · [[Eval Vm Coverage Tests]] · [[src/Pudu/Eval/_MOC]]
