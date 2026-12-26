---
type: module
path: "@root/test/Pudu/Eval/MemberReadSpec.hs"
fidelity: Active
grammar: "[[grammar/pudu]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Member Read]
---

# Test Eval Member Read

## Purpose and interface

Property suite for reads of a part of a value inside a loop: an array's `at`, `first` and `last`, a tuple's `first` and `second`, and a method the program declares under a built-in name. Each program is run by the register VM ([[Eval Vm Tagged]]) and by the evaluator, and the two answers must agree. The third case is checked against the evaluator alone, with the loop engine on and off.

The module exports `memberReadProperties`, a list of named properties for the test runner. It uses `agrees` and `withVm` from [[Eval Vm Coverage Tests]].

## Algorithm and invariants

- The items property reads `first()`, `last()` and `at(i)` for `i` from -2 to 4 over arrays of each element kind the loop engine carries: integers, bytes, floats including negative zero, booleans, text, arrays, tuples, options and a record. Each answer is pushed into a result array, so an answer is compared as a value, not only as a count.
- The changing property reads arrays that the same loop pushes to, pops, or writes, so a read sees the array as it stands on that turn.
- The parts property reads `pair.first` and `pair.second` for tuples in a loop, including a tuple that is rebuilt from its own parts each turn, and nested tuples read as `deep.first.second`.
- The declared property defines `length` on arrays of integers, `abs` on integers and `first` on arrays of booleans, then calls and reads them. A declared method is the one called and the one read as a value, so `xs.length()` and a stored `xs.length` both answer the declared 77.

## Failures and negative logic

A property fails when an answer differs from the evaluator's answer, or when the declared method is not the one called or read. A program the planner declines runs on the evaluator and agrees with itself, so it passes without being counted as lowered.

## Resolved Grill Log

Resolved 2026-12-25, refs #1408, #1409.

- **Q:** Why compare the reads as pushed values and not as a count of matches? **A:** A count hides a read that answers a different element with the same count. Each answer is kept, so a wrong position fails the property. _Rejected:_ counting the `Some` answers, which passes for a wrong index that lands on a value of the same kind.
- **Q:** Why check the declared method with the loop engine both on and off? **A:** The bug was that the loop engine and the evaluator read a value differently under the same name. Running both modes shows whether a read agrees with the evaluator in each. _Rejected:_ a single mode, which would miss a divergence that only one engine has.

## Referenced by

[[Eval Vm Tagged]] · [[Test Backend Member Programs]] · [[Eval Operator Access]] · [[src/Pudu/Eval/_MOC]]
