---
type: module
path: "@root/lib/Std/App/Shared/Pace.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, rate-limiting]
aliases: [Std App Shared Pace]
---
# Std App Shared Pace
## Purpose
The arithmetic of a rate, shared by every store, so that each store answers the same question the same way.
## Interface
`Pace` — a step and a span, both in microseconds. `paceOf(rate)` — the pace of a [[Std App Shared]] rate. `takenAt(pace, allowed, away)` — the answer for one count. `inMillis(micros)` — microseconds as milliseconds, rounded up.
## Governance and algorithm
**A rate is a moment that moves.** The pace of a rate is one step per allowed count, and the store keeps the moment at which everything spent has come back. A count moves that moment one step later. A count is refused when it would move the moment more than one span away from now, where the span is the step times the rate's most.

**Recovery is gradual.** A burst of the rate's most is allowed at once, and the moment then moves back one step for each step of time that passes. After a burst, the next count waits one step, not the whole window, so a sustained caller is held to the rate and an idle one regains its allowance one step at a time.

**A refusal says when the next count fits.** The wait is the time until the moment is within a span again, rounded up to whole milliseconds, so a caller that waits that long is not refused for the same reason.

**The step never falls below one microsecond.** A rate so high that its step rounds to nothing still moves the moment, so a count always costs something.

**The answer is pure.** `takenAt` takes the pace, whether the count was allowed, and how far away the moment is. The store supplies those, so the same arithmetic runs in memory and in a table.
## Grill Log
- **Q:** Reset the count at fixed window boundaries? **A:** No; the moment moves back gradually. _Rationale:_ a fixed window lets a caller spend the whole allowance at the end of one window and again at the start of the next. _Rejected:_ fixed-window counters.
- **Q:** Round the wait down? **A:** No; up to whole milliseconds. _Rationale:_ a wait rounded down can be shorter than the time the next count needs, and the caller is refused again at once. _Rejected:_ rounding down.
- **Q:** Keep the arithmetic inside each store? **A:** No; one module for all stores. _Rationale:_ two stores with two rules would give one rate two answers depending on where it was kept. _Rejected:_ per-store arithmetic.
## Referenced by
[[src/Std/_MOC]] · [[Std App Shared]] · [[Std App Shared Memory]] · [[Std App Shared Table]]
