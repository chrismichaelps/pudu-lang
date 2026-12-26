---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Engine.hs"
fidelity: Active
layer: 1
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Engine]
---

# Eval Vm Engine

## Purpose and interface

The one module that calls the three register engines in C: `runLoop` for the machine-word loop engine,
`runTagged` for the tagged engine, and `runCalls` for the machine-word call engine. No other module
calls them. Consumers are [[Eval Loop Unboxed]] and [[Eval Vm Tagged Run]]. Requires [[pudu-vm-core]].

`Allowance` has two forms:

| Form | Meaning |
|---|---|
| `Steps n` | the run may take `n` back edges and calls; the engine then answers the step limit fault (`stepLimitFault`, 7) |
| `UntilStopped` | the run has no count; it ends when it halts, faults, or is stopped |

`firstSteps` (20000) is the allowance a region gets first.

`startingAllowance limited inputs` picks the first allowance:

- the constant step limit while folding;
- `UntilStopped` when an input holds more than `heavyInput` (4096) elements, characters or bytes;
- otherwise `Steps firstSteps`.

## Behaviour

A `Steps` run is a direct call. It is cheap to enter, but the scheduler cannot pause the thread inside it. Memory
cannot be reclaimed, and no other thread that allocates can continue until it ends. The count keeps that short.

An `UntilStopped` run is made by a helper thread, in a call the scheduler does not wait for. The asking thread
waits for the answer.

When the asking thread is interrupted (Ctrl-C, a timeout, or a cancelled scope), it sets the run's `running`
word to 0. It then waits for the engine to notice at its next back edge or call, and only then lets the
interruption continue. The engine still uses the memory the asking thread holds, so the asking thread must not
release it first.

## Invariants

- A region writes nothing back until it halts. Running it again from the same inputs gives the same answer.
- The memory a run uses outlives the run.
- A folding run keeps its own step limit and its own diagnostic.

## Dependencies and consumers

Requires [[pudu-vm-core]], which provides the three entries and the `limit` and `running` parameters.
Consumed by [[Eval Loop Unboxed]] and [[Eval Vm Tagged Run]].

## Resolved Grill Log

Resolved 2026-12-24, refs #1325.

- **Q:** Why not always use the patient call? **A:** Entering it costs more than a short loop does, and most
  loops end inside the first allowance.
- **Q:** Why start again instead of resuming? **A:** Compiled regions keep values in machine registers and
  leave no resumable state. The count bounds what is repeated.
- **Q:** Why does a large input skip the first allowance? **A:** Packing it is the dominant cost, and a bounded
  first run would pack it twice.
- **Q:** Why wait for the engine after an interruption? **A:** The engine still reads and writes the asking
  thread's buffers, so releasing them first would let it write into freed memory.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Loop Unboxed]] · [[Eval Vm Tagged Run]] · [[pudu-vm-core]]

## Long texts and bytes (#1406)

The watched call is taken for a heavy input only when the input is an array or a map longer than the threshold.
Texts and bytes are never copied on entry, so their length does not count toward the threshold. Arrays and maps keep the
earlier behaviour, since an input packed twice costs more than a watched call on them.
