---
type: module
path: "@root/test/Pudu/Eval/NestedValuesSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Nested Values]
---

# Test Eval Nested Values

## Purpose and interface

Property suite for loops over arrays, records and tuples that hold one another, run by the register VM ([[Eval Vm Tagged]]).
A loop reads, builds and changes values that are nested, and a second name may hold any of them. The suite covers reads of
nested values, values built in a loop, long values carried through a loop, and generated programs over shared values.

The module exports `nestedValuesProperties`, a list of named properties for the test runner. It uses `agrees` from
[[Eval Vm Coverage Tests]].

## Algorithm and invariants

- The read property runs nested arrays read by index in a loop, arrays of tuples with text items, record fields that hold
  arrays and tuples, and a list of records read item by item.
- The building property builds a grid of arrays by push, pushes records into an array in a loop, writes fields of a record
  held by a name, returns a record from a called body, and builds an array of text arrays.
- The carried property moves a record that holds a text of several hundred bytes and an array of 60 integers through a loop,
  so the long values are carried, written and pushed.
- The random property generates 60 programs. Each runs up to seven statements inside a loop of five turns, over the names
  `a`, `b`, `grid`, `u`, `v`, `us` and `n`, and some pass values through the helper bodies `same` and `renamed`.
- Every property compares its result with the evaluator under `PUDU_VM=off`, through `agrees`.

## Failures and negative logic

A property fails when a result differs from the evaluator. A program the checker rejects also fails, because `agrees`
refuses it. A generated program the checker rejects therefore fails the random property, which is the intended result.

## Grill Log

- **Q:** Why run the nested values through a loop rather than once? **A:** A value read or built once never reaches the state a
  loop carries from one turn to the next, and sharing between names shows only there. Resolved 2026-12-25.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Coverage Tests]] · [[src/Pudu/Eval/_MOC]]
