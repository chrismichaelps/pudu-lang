---
type: module
path: "@root/test/Pudu/Eval/IntegerConversionSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Integer Conversion]
---

# Test Eval Integer Conversion

## Purpose and interface

Property suite for `convertInteger[T](value)` inside a loop. Each program is run by the register VM ([[Eval Vm Tagged]])
and by the evaluator, and the two answers must agree. The conversion's lowering is described in [[Eval Vm Tagged Convert]].

The module exports `integerConversionProperties`, a list of named properties for the test runner. It uses `agrees`
from [[Eval Vm Coverage Tests]].

## Algorithm and invariants

- The kinds are `Int8`, `Int16`, `Int32`, `Int64`, `Int`, `UInt8`, `UInt16`, `UInt32` and `UInt64`. Their ranges set
  the edges that are tested.
- The ends property converts every pair of kinds at the edges of each range and at the numbers beside them. The
  edges are the least and greatest value of each kind, zero, and the numbers one below and one above each. The
  converted values are collected in a loop, and each answer is written as its number or as a marker for `None`.
- The uses property converts inside bodies that are called, in chains of conversions, and in byte and array
  positions. Each result is compared with the evaluator.
- The renamed property defines a function of the program's own under the conversion's name. The program's function
  is the one called, and the built-in is not.
- The random property converts values drawn at random, for each pair of kinds, and compares the answers with the
  evaluator.

## Failures and negative logic

A property fails when a result differs from the evaluator. A program the checker rejects also fails, because `agrees`
refuses it. A conversion the lowering declines runs on the evaluator, which gives the same answer, so such a loop
passes; it is not counted as lowered.

## Grill Log

- **Q:** Why compare every pair of kinds at the edges of every range? **A:** A test is chosen by the two ranges, so the
  edges of both ranges are where a missing or extra bound shows. A value in the middle of a range fits or does not
  fit both for a correct and for a wrong bound. Resolved 2026-12-25, refs #1405.

## Referenced by

[[Eval Vm Tagged Convert]] · [[Eval Vm Coverage Tests]] · [[src/Pudu/Eval/_MOC]]
