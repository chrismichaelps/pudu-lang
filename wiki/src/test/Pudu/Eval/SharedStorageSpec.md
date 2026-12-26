---
type: module
path: "@root/test/Pudu/Eval/SharedStorageSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Shared Storage]
---

# Test Eval Shared Storage

## Purpose and interface

Property suite for names that share one array or record storage inside a loop of the register VM ([[Eval Vm Tagged]]).
The planner keeps the registers that share storage borrowed, so it never writes them in place. The suite checks that
two names a loop leaves on one aggregate never see each other's writes, however the sharing came about and in whichever
turn it was made. The cases cover a called body whose answer is its argument, sharing made late in a turn, and a kind filled late in a turn.

The module exports `sharedStorageProperties`, a list of named properties for the test runner. It uses `agrees`
from [[Eval Vm Coverage Tests]].

## Algorithm and invariants

- The first group runs loops in which a called body returns an array or record argument, or a body reads its own
  argument, and the loop then writes the original name. Each result is compared with the evaluator under `PUDU_VM=off`,
  through `agrees`.
- The second group makes a row and a source name share storage late in a turn, through a call that returns the source,
  a plain assignment, or a nested loop, and then writes the row in later turns. The loop must start each later turn
  with that sharing in place.
- The third group starts a name empty (an empty array or `None`) and fills it late in the body. Earlier instructions in
  the body read it, and a copy taken in a later turn must hold the filled value, not `()`.
- Each program runs a fixed number of turns, so a result that depends on a stale copy shows as a difference.
- Each program returns a tuple of the scalar sum and the final aggregates. Both must match the evaluator.

## Failures and negative logic

A property fails when a loop result differs from the evaluator. A write that reaches a name the loop did not write
through, or a write that does not reach a name that should see it, shows as a difference in the final aggregates.

## Grill Log

- **Q:** Why run several turns and not one? **A:** Sharing made late in one turn is only a problem for the next turn.
  A single turn would pass even if the loop wrote through the shared storage.
- **Q:** Why check the sum as well as the aggregates? **A:** The sum reads the values a later turn saw, so it catches a
  read of storage that another name had already changed.
- **Q:** Why a third group when the second covers late sharing? **A:** A late fill of an empty name does not share
  storage, so the sharing cases pass without it. Only a read of the unfilled kind, and a copy of the filled value, show
  the fault.

Resolved 2026-12-25.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Coverage Tests]] · [[src/Pudu/Eval/_MOC]]
