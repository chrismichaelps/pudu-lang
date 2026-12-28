---
type: module
path: "@root/lib/Std/Concurrent/Breaker.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, concurrency, resilience]
aliases: [Std Concurrent Breaker]
---
# Std Concurrent Breaker
## Purpose
Stop calling something that keeps failing, shared by every task that calls it, and try again only after a rest.
## Interface
`Rule` says when to stop (`trips`, a function of the tally), the window after which the count starts again
(`windowMillis`) and how long to rest (`restMillis`). `Tally` holds the calls, failures and failures in a row
since the count began. `afterFailures(count, restMillis)` and `atRate(percent, least, windowMillis, restMillis)`
build the two common rules. `breaker(rule)` makes a breaker that lets calls pass. `run(breaker, work, failed)`
runs `work` unless the breaker rests, and answers `Err` with the milliseconds to wait when it does. `resting`
says whether calls are refused now.
## Governance and algorithm
A breaker is in one of three states. While closed, calls pass and are counted. When the rule trips on a failed
call, it rests for `restMillis`, and calls are refused with the time left. After the rest, the first call is a
trial: a successful trial closes the breaker with a fresh count, and a failed trial rests it again.

**The rule decides from what was counted, not from the clock alone.** `afterFailures` trips on a run of failures
of the stated length. `atRate` trips when the failed share of calls in the window reaches the stated percentage,
and only once at least the stated number of calls has been seen, so a single early failure does not trip it.

**A count older than its window starts again.** When the window has passed since the count began, the next
reported answer begins a fresh tally. A rule with no finite window counts without end.

**A trial that never answers gives way.** A trial holds the breaker for `restMillis`. A later call after that time
takes the trial instead, so one stalled call cannot hold the breaker shut.

**A late answer cannot change a newer state.** Each change of state advances a turn number. A call records the turn
it entered with, and its answer is applied only when the turn is still the same. An answer from a call that began
before a change says nothing about what came after it.

**Only chosen answers count as failures.** The caller supplies `failed`, which says whether a given answer counts
against the far side. The breaker does not decide what a failure is.

**Checks take the same lock as changes.** Admission and reporting both take the breaker's lock, so the state read
and the state written are one step.

## Grill Log
- **Q:** Count every answer after a trip as a fresh failure? **A:** No. While resting, reports do not change the
  state, so a call that was already in flight cannot extend or shorten the rest.
- **Q:** Let a stalled trial hold the breaker shut indefinitely? **A:** No. After the rest, another call may take the
  trial.
- **Q:** Apply an answer from a call that began before a state change? **A:** No. The turn number must still match.
- **Q:** Trip on the first failure of a window? **A:** No. The rate rule waits for the least number of calls the
  caller states.

## Referenced by
[[src/Std/_MOC]] · [[Std Concurrent]] · [[Std Concurrent Retry]] · [[Std Http Retry]] · [[Std Sync]]
