---
type: module
path: "@root/lib/Std/Concurrent/Timer.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, concurrent, timer]
aliases: [Std Concurrent Timer]
---
# Std Concurrent Timer

## Purpose

Cancellable sleep (`sleepCancelable`) and drift-free monotonic periodic timers (`Ticker`) integrated with `Std.Concurrent.Cancel`.

## Interface

- `sleepCancelable(millis: Int, token: &Cancel.CancelToken) -> Bool` — sleeps up to `millis`, waking early (in bounded slices) if `token` is cancelled; returns `true` if the full duration elapsed, `false` if cancelled.
- `Ticker` — monotonic periodic ticker: `ticker(intervalMillis)`, `nextTick(t: &mut Ticker, token: &Cancel.CancelToken) -> Bool`, `elapsedMillis(t: &Ticker) -> Int`.

## Resolved Grill Log

- **Q:** How does `Ticker` prevent cumulative schedule drift? **A:** It advances `nextDeadlineNanos` by fixed multiples of `intervalNanos` against `Time.monotonicNanos()`, skipping missed intervals rather than sleeping a full interval after work finishes.

## Referenced by

[[src/Std/_MOC]] · [[Std Concurrent Cancel]] · [[architecture/STDLIB]]
