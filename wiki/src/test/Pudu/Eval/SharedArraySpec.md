---
type: module
path: "@root/test/Pudu/Eval/SharedArraySpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Shared Array]
---

# Test Eval Shared Array

## Purpose and interface

Property suite for a loop that writes an array or record another name may hold, in the register VM ([[Eval Vm Tagged]]). The
write is planned as a guarded copy ([[Eval Vm Tagged Aggregate]]): the storage is copied once, and copied again only after a
sharing. The suite checks that a write reaches no other name, wherever in the turn the sharing happened, and that a value
held by another name keeps its own contents.

The module exports `sharedArrayProperties`, a list of named properties for the test runner. It uses `agrees` from
[[Eval Vm Coverage Tests]].

## Algorithm and invariants

- The `before` group shares an array before the loop begins, through a copy of the array or a name bound to it. The loop writes
  the array in each turn, and the answer must equal the evaluator's.
- The `again` group shares the array again inside a turn, by a push of it into a container, an assignment, a swap of two names,
  a nested loop, or a value kept by a name. Later writes in the same or the next turn must copy again.
- The `made` group takes the array from a called body, from a function that returns its argument or one of two arguments, or
  from a function that copies its argument and writes the copy. The array made in a turn belongs to that turn.
- The `parts` group covers a record with an array field, and arrays of arrays, where a row or a field may be shared with another
  name. The parts of the value must stay apart.

## Failures and negative logic

A property fails when a program's answer differs from the evaluator's answer under `PUDU_VM=off`. A program the planner declines
runs on the evaluator and agrees with itself, so it passes without being counted as lowered.

## Dependencies and consumers

Requires [[Eval Vm Coverage Tests]] for `agrees`. Consumed by the test runner through `sharedArrayProperties`.

## Resolved Grill Log

Resolved 2026-12-26, refs #1415.

- **Q:** Why group the programs by where the sharing happens? **A:** A guard is set by the first copy and cleared by a sharing.
  A sharing before the loop, inside a turn, and from a called body reach the guard by different paths, so each group checks one
  path.
- **Q:** Why check each case against the evaluator and not against a fixed value? **A:** The evaluator is the reference for the
  language. A fixed value would hold one run of the planner, and the suite must hold for any lowering the planner makes.

## Referenced by

[[Eval Vm Tagged Loops]] · [[Eval Vm Tagged State]] · [[Eval Vm Coverage Tests]] · [[src/Pudu/Eval/_MOC]]
