---
type: module
path: "@root/test/Pudu/Eval/LoopReturnSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm]
aliases: [Test Eval Loop Return]
---

# Test Eval Loop Return

## Purpose and interface

Property suite for a `return` or a `?` inside a loop that the register VM ([[Eval Vm Tagged]]) lowers. Each program
is run by the VM and by the evaluator, and the two answers must agree. The loops cover every kind of loop the planner
lowers, values of each kind that a function may return, writes made before a return, `?` in a loop, nested loops and
called bodies, and a loop that returns many times over large text.

The module exports `loopReturnProperties`, a list of named properties for the test runner. It uses `agrees` from
[[Eval Vm Coverage Tests]].

## Algorithm and invariants

- Each program is a function `f(wanted)` called with the arguments 0, 1, 5, 9, 10 and -1. Those cover a return at the
  first turn, one midway, one near the end, one at the last turn, a call that never returns, and a negative argument.
- The searching property runs `for`, range, `while`, `loop` with `break`, and `while let` loops, with `continue` and
  `break` mixed in, each of which returns the element it finds.
- The answers property returns `Str`, `Bool`, `Float`, `Option`, `Result`, a tuple, arrays, a `UInt8`, a record and a
  declared sum, from inside a loop, and returns the same kinds from the code after the loop.
- The written property checks that the names a loop wrote before a return keep those writes: a field of a record passed by
  reference, an accumulator, a `&mut` parameter, and a closure that returns from its loop.
- The tries property places `?` on an `Option` and on a `Result` inside a loop.
- The nested property returns from a loop inside a loop, from a loop in a body that another loop calls, and from a loop
  that builds an array before it returns.
- The long property runs a function that builds text in each turn and returns late in a long run. It carries enough turns and
  text that the memory of one turn must be given back for the run to finish.

## Failures and negative logic

A property fails when a program's answer differs from the evaluator's answer. A program the planner declines runs on the
evaluator and agrees with itself, so it passes without being counted as lowered.

## Resolved Grill Log

Resolved 2026-12-25.

- **Q:** Why these six arguments? **A:** They name a turn at the start, one in the middle, one near the end, one past the
  range, and a negative value, so each loop is run with a return at several positions and with none. _Rejected:_ random arguments, which would
  leave the positions to chance.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Coverage Tests]] · [[src/Pudu/Eval/_MOC]]
