---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Concurrent/Line.hs"
fidelity: Active
layer: 0
grammar: "[[grammar/haskell]]"
tags: [module, runtime, concurrency]
aliases: [Eval Concurrent Line]
---

# Eval Concurrent Line

## Purpose and interface

Layer 0 waiting line for threads that wait for something only one of them can take. A line is the
queue behind a bounded channel's senders or receivers, and behind a mutex's waiters. It is used by
[[Eval Concurrent Channel]] and [[Eval Concurrent Mutex]], and by nothing else.

| Export | Role |
|---|---|
| `Line` | the line itself, a shared state that every waiter and waker reads and writes atomically |
| `newLine` | creates an empty line with no one awake |
| `waitInLine` | waits until a probe answers, with no time limit |
| `waitInLineWithin` | waits until a probe answers or the given milliseconds pass |
| `wakeNext` | wakes the first waiter of the line, unless one is already awake |
| `wakeAll` | wakes every waiter, for a change that answers all of them |

A probe is an atomic check that returns `Nothing` while the wait should go on. A probe that returns
`Nothing` must change nothing. Probes are run with the line's state, so a successful probe and the
decision to wait are one step.

## Behaviour

- Each waiter takes a place in arrival order and owns a mark that the line sets when it wakes that
  waiter. A release therefore wakes one waiting thread, not every waiting thread.
- At most one waiter of a line is awake at a time, until a change answers everyone: `wakeAll` wakes
  every waiter at once. The awake waiter answers for its wake in one of two ways. If the probe now answers, it takes the item or the room and the line stays with it. If
  not, it goes back to its own place with its mark cleared, and the line is free for the next wake.
- A waiter that is interrupted removes itself from the line. If it was the awake one, it passes its
  wake to the next waiter, so the item or room it was given is not left unclaimed.
- `wakeAll` marks every waiter, empties the line, and clears the awake record. Closing a channel and
  retiring a mutex use it.
- A timed wait owns a timer for its own lifetime. The timer is released on every outcome, including
  interruption. An expired wait removes its place and takes nothing. A wait that finds an answer
  ready at once owns no timer.

## Invariants

- The place of a waiter is kept while it waits. Going back after a wake returns the waiter to its
  place, so the arrival order of the rest is not disturbed.
- A wake is never lost. When a waiter leaves the line by interruption, its pending wake is handed to
  the next waiter.
- Probe and place are decided in one atomic step. A probe that answers is never followed by a
  waiter joining the line.
- A model of the line shows that whenever something is free and someone waits, one thread is awake
  to take it.

## Failures and negative logic

- An expired timed wait answers `Nothing` only when it took nothing, and then removes its place. A
  waiter woken before its time is noticed may still take the item or room, and returns it.
- Interruption during a wait is not reported to the caller. The line restores its state and passes
  the wake on, then the interruption propagates.
- A line does not promise the order of admission. The first waiter is woken first, but a thread that
  arrives while the resource is free may take it before the woken thread runs.

## Dependencies and consumers

Uses only the standard concurrency and exception libraries, and the transactional primitives they
provide. Consumed by [[Eval Concurrent Channel]] for the sender and receiver lines, and by
[[Eval Concurrent Mutex]] for its waiters. The parent [[Eval Concurrent]] does not call it directly.

## Resolved Grill Log

Resolved 2026-12-26.

- **Q:** Why a mark per waiter rather than one shared signal? **A:** A release that woke every
  waiting thread made all of them contend for one item or one lock. Waking one waiter removes that
  contention; the measured effect is given in [[Eval Concurrent Mutex]] and [[Eval Concurrent Channel]].
- **Q:** Why pass the wake on when a waiter is interrupted? **A:** The woken waiter has been promised
  an item or the room. If it leaves without answering, the next waiter must be told, or the item
  sits unclaimed while a thread waits.
- **Q:** Why does a waiter that finds nothing go back to its place? **A:** Arrival order is what the
  first-woken rule relies on. A thread that was woken in vain keeps its position for the next wake.
- **Q:** Why is admission order not promised? **A:** A thread that arrives while the resource is free
  takes it without joining the line. Promising order would forbid that fast path.
- **Q:** Why take the probe inside the wait rather than before it? **A:** Checking, then joining, would
  leave a window in which a release is missed. The probe and the join are one step.

## Referenced by

[[Eval Concurrent]] · [[Eval Concurrent Channel]] · [[Eval Concurrent Mutex]] · [[Test Eval Waiting Line]] · [[src/Pudu/Eval/_MOC]]
