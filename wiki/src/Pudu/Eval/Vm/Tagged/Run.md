---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Run.hs"
fidelity: Active
layer: 2
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Run]
---

# Eval Vm Tagged Run

## Purpose and interface

Layer 2 execution of a finished region. It packs the inputs, runs the C engine, grows the arena when
needed, writes the results back, and turns faults into diagnostics. It imports [[Eval Vm Tagged Pack]]
and [[Eval Vm Tagged State]].

## Arena growth

The arena starts at 1 MiB when a region first allocates. A push, a record construction, or a map growth
can all allocate. On an out-of-memory fault the arena doubles, up to 1 GiB. The region is then run again
from its packed inputs, because a region writes nothing back until it halts and the registers point into
the arena (moving it mid-run would invalidate them).

Past the 1 GiB cap the region reports that it could not run. The runner returns `Nothing`, meaning
"run the loop the ordinary way", and [[Eval Loop]] runs its own loop.

Before #1212 an arena that ran out reported "loop exceeded the evaluation step limit". That message was
wrong. The out-of-memory fault now takes the growth path or the ordinary-loop path, and the step-limit
message is reserved for the step limit.

## Fault diagnostics

The region keeps, for each checked instruction, the integer kind and the checked operation. A fault
identifies the checked instruction, and the region maps that record to the diagnostic the evaluator would give.

| Fault | Source | Meaning |
|---|---|---|
| 10 | step limit | the constant step limit was exceeded |
| 13 RANGE | CHECK_RANGE | a value left the bounds of its width |
| 14 SHIFT_NEGATIVE | SHIFT_CHECK | a negative shift count |
| 15 SHIFT_WIDE | SHIFT_CHECK | a shift count at or above the width |

## Invariants

- A region commits nothing until it halts. A re-run therefore starts from the same inputs.
- Re-running is bounded by the 1 GiB cap, so growth always ends.
- A fault is reported with the evaluator's diagnostic and source span.

## Dependencies and consumers

Requires [[Eval Vm Tagged Pack]], [[Eval Vm Tagged State]], and `pudu_vm_exec_tagged` in
[[pudu-vm-core]]. Consumed by [[Eval Vm Tagged]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why re-run on arena exhaustion instead of growing during the run? **A:** Registers point into the
  arena, so moving it would invalidate them. Re-running from the packed inputs is correct because a region
  commits nothing until it halts.
- **Q:** Why a cap at 1 GiB? **A:** Past the cap the ordinary loop is the correct result, not an error.
  The region then reports that it could not run, and the loop is evaluated normally.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Pack]] · [[src/Pudu/Eval/_MOC]] · [[pudu-vm-core]]
