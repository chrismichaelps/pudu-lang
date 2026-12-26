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

The arena starts at 32 KiB when a region first allocates. A push, a record construction, or a map growth
can all allocate. When a run falls short, the arena grows eightfold, up to 1 GiB. The region is then run again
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
| 7 | step limit | the allowance ran out: a `Steps` run answers the constant step limit; an `UntilStopped` run never answers 7 |
| 10 | allocating instruction | the arena has no room; the arena grows eightfold and the region runs again |
| 8 | CALL | the callee window passes the run's registers; a function run adds frames |
| 13 RANGE | CHECK_RANGE | a value left the bounds of its width |
| 14 SHIFT_NEGATIVE | SHIFT_CHECK | a negative shift count |
| 15 SHIFT_WIDE | SHIFT_CHECK | a shift count at or above the width |

## Shared runner and function runs (#1212)

`runCode` is the one place that calls the engine. It packs the inputs and the constants, runs the code, and
classifies the run as one of five outcomes. The engine is reached through [[Eval Vm Engine]], which picks the
allowance for the run:

| Outcome | Meaning |
|---|---|
| `Finished` | the run halted, and the answer was read from the registers |
| `Faulted pc fault` | the program reported a fault at a checked instruction |
| `NeedsArena` | the arena ran out (fault 10): the caller grows it eightfold |
| `NeedsFrames` | a CALL found no room for its window (fault 8): the caller adds frames |
| `NeedsTime` | the allowance ran out (`Steps`, fault 7): the region runs again with `UntilStopped` |

A `NeedsTime` run is not a fault. The region is packed again from its inputs and runs without a count, on a
helper thread the scheduler does not wait for. A folding function run whose allowance ends answers `Nothing`,
so the evaluator decides how to run the call.

`executeTaggedRegion` runs a loop region and reads its writeback. `executeTaggedFunction` runs a function
region on its arguments, and reads the answer from register 0 with the kind the plan gave.

A function run starts with `firstFrames` (64) frames of the stride. A `NeedsFrames` outcome runs again with
four times as many frames, up to `maxFrames`. The caller passes `maxFrames` as the frames the evaluator could
still reach: the call depth limit minus the current depth minus 2. Past that bound the runner answers
`Nothing`, and the call runs the ordinary way, so the evaluator reports the depth itself. An arena that
runs out grows eightfold as before, up to the 1 GiB cap.

A region that never allocates starts with a 64-byte arena. A region that allocates starts with 32 KiB.

Resolved 2026-12-15, refs #1212.

- **Q:** Why one runner for both loop and function regions? **A:** Both need the same packing, the same engine
  call, and the same fault mapping. A second copy would let the two paths drift, for example in how a fault
  reaches the diagnostic.
- **Q:** Why does a short run of frames rerun instead of growing in place? **A:** The registers point into the
  frames, so growth would move them. A run commits nothing until it halts, so a rerun from the packed inputs is
  exact, as for the arena.
- **Q:** Why answer `Nothing` past the depth bound instead of raising the error here? **A:** A call past the
  limit must report the depth the way every call does. The evaluator owns that diagnostic, so the runner only
  declines.

## Storage the run keeps

Each attempt at a region makes one `Known` map and a `Packing` that holds the value packer, the function that gives the kept
items of a long inner array, and that map. The kept arrays given to the run are pointed at without a copy, and each is
recorded in the map, so a read of it answers the value. The answer is read after the attempt finishes, using the map as it
stands then.

## Invariants

- A region commits nothing until it halts. A re-run therefore starts from the same inputs.
- Re-running is bounded by the 1 GiB cap, so growth always ends.
- A fault is reported with the evaluator's diagnostic and source span.

## Dependencies and consumers

Requires [[Eval Vm Tagged Pack]], [[Eval Vm Tagged State]], [[Eval Vm Engine]], and `pudu_vm_exec_tagged` in
[[pudu-vm-core]]. Consumed by [[Eval Vm Tagged]].

## Resolved Grill Log

Resolved 2026-12-24, refs #1325.

- **Q:** Why does a folding function run answer `Nothing` when its allowance ends? **A:** Folding has a constant
  step limit and its own diagnostic. The evaluator runs the call the ordinary way and reports the limit itself.
- **Q:** Why rerun a region with `UntilStopped` instead of reporting fault 7? **A:** A region that is not folding
  has no step-limit diagnostic to give. It runs to its end, and an interruption stops it through
  [[Eval Vm Engine]].

Resolved 2026-12-14, refs #1212.

- **Q:** Why re-run on arena exhaustion instead of growing during the run? **A:** Registers point into the
  arena, so moving it would invalidate them. Re-running from the packed inputs is correct because a region
  commits nothing until it halts.
- **Q:** Why a cap at 1 GiB? **A:** Past the cap the ordinary loop is the correct result, not an error.
  The region then reports that it could not run, and the loop is evaluated normally.

Resolved 2026-12-25.

- **Q:** Why is the map of remembered storage made once per attempt rather than once per run? **A:** An attempt that runs short is run again over a larger arena. An address remembered in an earlier attempt would point at storage the next attempt does not hold.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Pack]] · [[src/Pudu/Eval/_MOC]] · [[pudu-vm-core]]

## Lowered call trace (#1336)

`faultToEval` reads each fault site from `trSpans` together with its calls, and runs the report inside `within`, so the calls of a body lowered in place appear in the diagnostic.

## Arena size from the arrays given (#1356)

- The first arena is no longer sized from the longest array given. The start is 32 KiB for every region that allocates (see #1363 below), and growth covers any larger need.

Resolved 2026-12-25, refs #1356.

- **Q:** Why size the first arena from the arrays and not only grow after a fault? **A:** A loop that builds an array of the input's length always faults once and runs twice. Superseded by #1363: a smaller start with eightfold growth costs less for the common short run.

## Smaller start and eightfold growth (#1363)

- The arena starts at 32 KiB and grows eightfold when a run falls short, up to the same 1 GiB cap.
- An input kept by [[Eval Vm Tagged Inputs]] does not count toward the inputs that send a run to the watched call. Only the inputs packed for this run do.

Resolved 2026-12-25, refs #1363.

- **Q:** Why a smaller start? **A:** Most regions allocate little. A 1 MiB start made every entry pay for an arena it did not use, and eightfold growth reaches a large arena in few reruns.
- **Q:** Why does a kept input not count toward the watched call? **A:** The count is the cost of packing. A kept input was already packed, so counting it would send a run to the watched call for work it does not do.

## Returned value (#1406)

`executeTaggedRegion` answers the names the region wrote together with the value it returned, when it returned. The flag
register is read as a boolean. When it is true, the answer is read with its kind, or as unit for a bare return. When it
is false, nothing is returned and the loop continues as it would without a return. An arena retry runs the region again
with both results, so a retried return is answered the same way as a first run.

## Kept working memory (#1424)

`runCode` takes its arena from [[Eval Vm Memory]] for a region that allocates, and from a stack allocation otherwise. The
kept block is at least the size the run asks for, and the largest kept block is given first. A loop entered again therefore
starts at the size its last run grew to, instead of at the 32 KiB start. The run's allocation is unchanged; only where the
bytes come from differs.

Resolved 2026-12-26, refs #1424.

- **Q:** Why keep the arena only for regions that allocate? **A:** A region that allocates nothing has no use for a kept block,
  and a stack allocation costs nothing to take and give back.
