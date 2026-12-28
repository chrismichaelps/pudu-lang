---
type: module
path: "@root/test/Pudu/Eval/LoopMemorySpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Loop Memory]
---

# Test Eval Loop Memory

## Purpose and interface

Property suite for the memory of loop turns in the register VM ([[Eval Vm Tagged]]). A turn that writes arrays or records
it made itself gives its memory back at the end of the turn. The suite checks that nothing a turn gives back is still read,
and that a value handed to a name that outlives the turn stays whole. It also checks the lowering of a function whose
array answer is assigned back to the same name, which is the case [[Eval Vm Tagged Call]] now lowers in place.

The module exports `loopMemoryProperties`, a list of named properties for the test runner. It uses `agrees` from
[[Eval Vm Coverage Tests]].

## Algorithm and invariants

- The `within` group builds arrays, records, and nested arrays inside a turn, writes into them, and reads them back before
  the turn ends. The answer must equal the evaluator's.
- The `handed` group stores what a turn made into a name, a container, or an option that lives past the turn, and then
  keeps writing in the next turn. Each stored value must stay whole.
- The `outer` group writes to a name that the turn holds from before the loop, and to values read from an outer array or
  record. Such writes must reach the outer value and no other.
- The `many` group runs two thousand turns that each build a long array, to check that the memory is reused and the run
  finishes.
- The `through` group calls a function with an array argument and assigns the answer to the same name. It covers a body
  that answers the parameter, one that answers a new value, one that returns early, one that declares the parameter's name
  again, and a map.

## Failures and negative logic

A property fails when a program's answer differs from the evaluator's answer under `PUDU_VM=off`. A program the planner
declines runs on the evaluator and agrees with itself, so it passes without being counted as lowered.

## Dependencies and consumers

Requires [[Eval Vm Coverage Tests]] for `agrees`. Consumed by the test runner through `loopMemoryProperties`.

## Resolved Grill Log

Resolved 2026-12-26, refs #1424.

- **Q:** Why check the handed values after more turns rather than once? **A:** A turn that gives its memory back is wrong only
  when a later turn reads the storage again. A single turn cannot show that.
- **Q:** Why include an early return in the function group? **A:** An early return leaves the body before the answer is
  assigned, so the in-place lowering must not be used there. The suite checks that the answer still equals the evaluator's.

## Referenced by

[[Eval Vm Tagged Reclaim]] · [[Eval Vm Tagged Call]] · [[Eval Vm Memory]] · [[src/test/_MOC]]
