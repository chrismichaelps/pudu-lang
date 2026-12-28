---
type: module
path: "@root/test/Pudu/Eval/MapValuesSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Map Values]
---

# Test Eval Map Values

## Purpose and interface

Property suite for maps keyed by a whole number, a character or text, for maps holding values of any kind that may stand
inside another, for whole numbers read from text with `toInt`, and for writes whose value is a block that assigns. Each
program is run by the register VM ([[Eval Vm Tagged]]) and by the evaluator.

The module exports `mapValuesProperties`, a list of named properties for the test runner. It uses `agrees` from
[[Eval Vm Coverage Tests]].

## Algorithm and invariants

- The keyed property counts words in a loop, runs insert and remove sequences checked with `containsKey`, uses characters
  as keys, uses long text keys that share a prefix, and runs several hundred turns over keys that repeat in a fixed pattern.
- The holding property keeps arrays, records with mutable fields, options, and floats as values. It reads a value with
  `get`, then writes the map, so the answer must stay the value it was when it was read.
- The numbers property calls `toInt` on twenty texts. They cover empty text, signs, leading zeros, spaces, underscores, a
  non-ASCII digit, and the bounds of the 64-bit signed range.
- The assigning property writes a value that is a block assigning the index, an array, a map, or the record it writes into.
- The random property generates 60 programs. Each runs up to seven statements inside a loop of twelve turns, over the names
  `m`, `g`, `xs`, `s`, `o`, and `n`.
- Every property compares its result with the evaluator under `PUDU_VM=off`, through `agrees`.

## Failures and negative logic

A property fails when a result differs from the evaluator. A program the checker rejects also fails, because `agrees`
refuses it. A map the VM does not carry keeps its loop on the evaluator, which gives the same answer, so such a loop
passes; it is not counted as lowered.

## Grill Log

- **Q:** Why check writes whose value assigns inside a loop rather than once? **A:** Such a write is decided by its index
  and the storage it writes into, both read before the value runs. Only a loop that carries that storage from one turn to
  the next reaches the case where the value changes either one. Resolved 2026-12-25.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Coverage Tests]] · [[src/Pudu/Eval/_MOC]]
