---
type: module
path: "@root/test/Pudu/Eval/EnginePauseSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, vm, pause]
aliases: [Test Eval Engine Pause]
---

# Test Eval Engine Pause

## Purpose and interface

Property suite for the stop word and the step allowances of the register engines in [[Eval Vm Engine]]. It checks
that a counted run and a patient run end at the same step with the same answer, that a stop reaches a run that
never ends, and that a thread which allocates keeps running beside a thread that loops.

The module exports `enginePauseProperties :: [(String, IO Property)]`.

## Algorithm and invariants

- Each counted run is checked both as a Pudu source program and as a direct call into the C entries
  (`runLoop`, `runTagged`, `runCalls`). Every direct call passes the `limit` and `running` bounds.
- Counts and limits are random. A counted loop and a counted recursive call must end at the same step, with the
  same answer, compiled or interpreted.
- A run whose `running` word is already 0 ends with the step limit fault at its first back edge or call. A word
  left at 1 changes no answer.
- A `UntilStopped` run with an endless loop ends when a timeout interrupts the asking thread.
- Endless programs are stopped by a timeout: a counting `while`, a loop that always reaches `continue`, a loop
  over text, and a function that calls itself with three arguments.
- While one thread runs an endless loop, a second thread that allocates and collects memory keeps going. Its
  pauses stay well below the length of the loop.
- A loop longer than the first allowance gives the answer the evaluator gives with the engine turned off.

## Failures and negative logic

A property fails when the two outcomes differ in answer or step, when a stopped run reports an answer instead of
the step limit fault, when a timeout does not end a run, or when the allocating thread waits for the loop to end.
A timeout that never fires is a failure, not a skip.

## Dependencies and consumers

Requires [[Eval Vm Engine]] for the allowances and the stop word, [[Eval Vm Coverage Tests]] for the evaluator
reference with `PUDU_VM=off`, and [[Test Eval Vm Differential]] for the direct entry conventions.

## Resolved Grill Log

Resolved 2026-12-24, refs #1325.

- **Q:** Why drive the C entries directly as well as source programs? **A:** The bound is checked in five places:
  two interpreters, two compiled loop forms, and the compiled call form. A source program reaches only the choice
  the evaluator makes. Only direct entries choose between them, so only direct entries test each check.
- **Q:** Why is the pause limit in the test generous? **A:** Shared machines pause threads for reasons of their
  own, such as scheduling, swapping, and other processes. A tight limit would fail on that noise. The failure the
  property guards against lasts as long as the loop, so a generous limit still catches it.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Vm Engine]] · [[Eval Vm Coverage Tests]]
