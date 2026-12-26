---
type: module
path: "@root/test/Pudu/Eval/LateKindSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Late Kind]
---

# Test Eval Late Kind

## Purpose and interface

Property suite for a loop over an array, an option or a map that begins empty and is filled and read by the loop itself. The
register VM ([[Eval Vm Tagged]]) plans such a loop while the element kind is pending, so a part that cannot be lowered yet is
left out and the loop is lowered again once a later part shows the kind. Each program is run by the VM and by the evaluator, and
the two answers must agree.

The module exports `lateKindProperties`, a list of named properties for the test runner. It uses `agrees` from
[[Eval Vm Coverage Tests]].

## Algorithm and invariants

- The tables property fills an array from its own items, through Fibonacci-style reads, reads of the last item, reads guarded by
  a condition, a pair of arrays that read each other, and a call that reads a reference to the array.
- The kinds property fills an array begun empty with items of each kind the VM carries: text, a float, a bool, an array, a tuple,
  an option, a running best held as an option, and a map of counts that is filled by key.
- The stacks property runs nested and stacked shapes: a monotonic stack with `pop`, rows of Pascal's triangle built from the row
  before, a loop whose inner loop grows an array it reads, and a `match` whose arms read the array being filled.
- The failing property reads an array still empty, or an item past its end, inside the loop. The evaluator fails on each of these,
  and the VM must fail in the same way and not produce a value for the read.

## Failures and negative logic

A property fails when a program's answer differs from the evaluator's answer. A program the planner declines runs on the evaluator
and agrees with itself, so it passes without being counted as lowered.

## Dependencies and consumers

Requires [[Eval Vm Coverage Tests]] for `agrees`. Consumed by the test runner through `lateKindProperties`.

## Resolved Grill Log

Resolved 2026-12-25, refs #1411.

- **Q:** Why begin each array empty and fill it inside the loop? **A:** The kind of the element is pending when the loop begins. A
  start with a value already in the array fixes the kind before the loop, so it would not reach the left-out path.
- **Q:** Why include the failing programs? **A:** A left-out read must not turn into a value. An array read before its fill has no
  item, and the VM must fail as the evaluator fails rather than go on with a part it left out.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Loops]] · [[Eval Vm Coverage Tests]] · [[src/Pudu/Eval/_MOC]]
