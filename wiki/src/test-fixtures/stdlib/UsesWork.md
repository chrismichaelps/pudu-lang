---
type: module
path: "@root/test-fixtures/stdlib/UsesWork.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, app, schedule, work]
aliases: [Uses Work]
---

# Uses Work

## Purpose and interface

Executable fixture for [[Std App Work]], the job scheduler, with [[Std Sync]] cells as the shared counter.
Its exported `main` returns the number of held assertions.

The clock is supplied by the caller through a fixed-moment function, so no check waits. Jobs carry one of
two due rules: `After(delay)` runs once, and `EveryFromStart` or `EveryFromEnd` repeat on an interval
measured from the job's start or from its end. The fixture checks that a schedule lists its job names,
that adding jobs one at a time accumulates rather than replaces, and which jobs are due at given moments.
It checks that running due jobs records runs and the duration of the last run, and that a job that is
still running at its next turn is skipped and counted, not run twice. A failing job is recorded with its
failure count and last reason, stays scheduled, and runs again at its next turn rather than immediately.
It checks the rendered report with one line per job, and that marking an unknown name changes nothing.

## Grill Log

- **Q:** Why is the clock passed in rather than read from the system? **A:** The fixture can then compare
  an hourly job's timing in a single millisecond. A given moment makes each due-time check a pure
  comparison.
- **Q:** Should a job that failed run again immediately? **A:** No. It waits for its next turn, so one
  failing dependency does not turn into a tight retry loop against it. The fixture asserts it is not due
  at 150 and is due at 250.
- **Q:** Should a job that is still running at its next turn start a second run? **A:** No. The turn is
  counted as a skip, so a job that never finishes in time is visible in the record rather than slow.

## Referenced by

[[Std App Work]] · [[Std Sync]]
