---
type: module
path: "@root/test-fixtures/stdlib/UsesItemReads.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, collections, laws]
aliases: [Uses Item Reads]
---

# Uses Item Reads

## Purpose and interface

Checks the laws of reading an array's items with `at`, `first` and `last`, and of reading a tuple's parts with `first` and `second`, together with the [[Std List]] and [[Std Tuple]] functions that answer the same parts: `List.minMax`, `List.mismatch`, `List.indexOfRun`, `Tuple.toArray` and `Tuple.fromArray`. `main` returns the number of laws that did not hold, which must be exactly zero. [[Pudu Compiler Program Eval Data Spec]] in the program evaluation spec runs it and expects the answer `0`.

The arrays checked are the constant `LISTS`, which holds empty, single, repeated and longer arrays, and every pair of them is compared where a pair is needed.

## Algorithm and invariants

- `at(i)` is `Some` exactly when `0 <= i < length`, and then holds `xs[i]`. The check runs from three before the first position to three past the last.
- `first()` is `at(0)`, and `last()` is `at(length - 1)`. Both are `None` exactly on an empty array.
- `push(77).last()` is `Some(77)`, and `reverse().last()` is `first()`. `map` commutes with `at`.
- For a pair, `(a, b).first` is `a`, `(a, b).second` is `b`, and `(p.first, p.second)` is `p`.
- `minMax` agrees with `minimum` and `maximum` together. `mismatch` is `None` exactly when the arrays are equal. `indexOfRun` finds a run that `isInfixOf` also finds. `fromArray` answers `Some` exactly for two elements, and `toArray` undoes it.

## Failures and negative logic

A law that fails adds one to the count. A failure of the checker or of the runtime is not a count, so `main` does not return a number and the spec fails.

## Grill Log

- **Q:** Why check each law over every constant list and every pair of them? **A:** The positions where `at` can go wrong are the ends, the middle and the lengths around them, and a constant list of each shape reaches those. A single list would pass for a function that only handles one length. _Rejected:_ one or two chosen arrays.
- **Q:** Why return a count of broken laws and not a boolean? **A:** A count names how many laws broke when the spec fails, and a boolean hides that. _Rejected:_ a boolean `main`.

## Referenced by

[[Pudu Compiler Program Eval Data Spec]] · [[Std List]] · [[Std Tuple]] · [[Test Eval Member Read]]
