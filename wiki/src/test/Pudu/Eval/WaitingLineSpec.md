---
type: module
path: "@root/test/Pudu/Eval/WaitingLineSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, runtime, concurrency]
aliases: [Test Eval Waiting Line]
---

# Test Eval Waiting Line

## Purpose and interface

Property suite for the waiting lines of [[Eval Concurrent Line]], as used by the mutex in
[[Eval Concurrent Mutex]] and the channel in [[Eval Concurrent Channel]]. It checks that a waiter
is woken for each release, that no waiter is left beside something it could take, and that a waiter
that leaves or expires gives up nothing it was owed.

The module exports `waitingLineProperties`, a list of five named properties for the test runner.

## Properties

| Property | Scenario | Checks |
|---|---|---|
| shared lock | eight threads each take and release one mutex 2,000 times, updating one shared counter inside the lock | every thread finishes, and the counter reaches 16,000 |
| many ends | channels of bound 1, 2, 7 and 64; four senders put 500 items each; five receivers take until the channel closes | no sender is stuck; the number and the sum of the items received equal those sent (2,000 items) |
| stopped waiters | 200 rounds; six receivers wait on a channel of bound 4, three are stopped, then six items are sent | the three receivers that were not stopped all return |
| expiring waits | one patient receiver and four receivers and lock takers with a 1 ms limit, against two senders of 300 items | every task ends, 600 items are taken, and the lock is free at the end |
| closing | four receivers wait on an empty channel and four senders wait on a full one; both are closed | receivers answer the end of the channel; senders fail with `the channel is closed` |

## Algorithm and invariants

- The shared lock property counts entries without an atomic operation. A lost update or an overlap
  would make the total fall short of 16,000, so it tests exclusion as well as completion.
- The stopped waiters property repeats its scenario because the hand-off depends on the order in which
  threads are stopped and woken. A waiter that is stopped while it holds a wake must pass it on, or a
  kept receiver would wait beside an item.
- The expiring waits property runs the timed and untimed forms together. A timed waiter that expires
  must not take an item, and a timed lock attempt that succeeds is released by the same task. The lock
is checked for availability once every task has ended.
- Each property is bounded by a timeout. A property that cannot finish fails rather than hanging the
  run.

## Failures and negative logic

A property fails when a thread that should finish does not, when a count is wrong, when a stopped or
expired waiter takes what it was not due, or when a waiter that is still alive is left beside an
available item.

## Dependencies and consumers

Requires [[Eval Concurrent Line]] through [[Eval Concurrent Channel]] and [[Eval Concurrent Mutex]],
the outcome type from [[Eval Io]], and the Pudu value type from [[Eval Value]]. Consumed by the test
runner through `waitingLineProperties`.

## Resolved Grill Log

Resolved 2026-12-26.

- **Q:** Why run the stopped waiters scenario 200 times? **A:** The hand-off of a wake from a stopped
  waiter depends on timing. One round can pass by chance.
- **Q:** Why bound each property with a timeout? **A:** A line that loses a wake leaves a thread
  waiting forever. A timeout turns that into a failing property.

## Referenced by

[[Eval Concurrent Line]] · [[Eval Concurrent Channel]] · [[Eval Concurrent Mutex]] · [[src/test/_MOC]]
