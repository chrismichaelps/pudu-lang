---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Concurrent/Mutex.hs"
fidelity: Active
layer: 1
grammar: "[[grammar/haskell]]"
tags: [module, runtime, concurrency]
aliases: [Eval Concurrent Mutex]
---

# Eval Concurrent Mutex

## Purpose and interface

Layer 1 lock that one thread holds at a time. Only the holder releases it. Waiters queue in one
line from [[Eval Concurrent Line]], so a release wakes one of them.

| Export | Role |
|---|---|
| `Mutex` | the lock: its owner state and its waiting line |
| `newMutex` | creates an unowned lock |
| `lockMutex` | acquires the lock, waiting while another thread holds it |
| `lockMutexWithin` | the same for at most a number of milliseconds; answers whether it was acquired |
| `unlockMutex` | releases the lock held by the calling thread; answers whether the lock was closing |
| `disposeMutex` | retires an unowned lock |
| `closeMutex` | refuses new holders, waits for the current holder to release, then retires the lock |

## Behaviour

- A lock is in one of four states: available, held by a thread, closing while held by a thread, or
  retired.
- An available lock is taken by the first thread that asks, or by a thread that arrives while it is
  free. Waiters are woken one at a time when the lock is released.
- A thread that asks for a lock it already holds is refused with `the lock is already owned by this
  thread`. It is not made to wait, because it would wait for itself.
- A release by a thread that does not hold the lock is refused with `the lock is owned by another
  thread`. A release of an available lock is refused with `the lock is not held`.
- `lockMutexWithin` answers true when it acquired the lock and false when the time passed. Expiry
  leaves the holder as it is and never grants the lock.
- `closeMutex` on an available lock retires it at once. On a lock held by another thread it marks the
  lock closing, wakes every waiter, and waits for the holder. The holder's release retires the lock
  and answers that it was closing. Closing a lock held by the caller is refused.
- Every thread that asks for a closing or retired lock is refused with `no such lock`.
- `disposeMutex` retires an available lock and wakes its waiters, who are then refused. A held lock is
  refused with `the lock is still held`.

## Invariants

- At most one thread holds the lock at a time.
- Only the holder can release, so a second release cannot admit a second thread. A foreign or
  repeated release is reported as a failure.
- Once retired, the lock stays retired. No later request can make it available again.
- Refusal for a closing or retired lock is decided in the same atomic step as the wait, so a waiter
  is never left waiting for a lock that will not be released.

## Failures and negative logic

- A thread waiting for the lock does not change its state when its wait expires.
- Retirement does not depend on the closing thread still waiting. The holder's release retires the
  lock even when the thread that asked for the close was interrupted.
- Admission order is not promised. The first waiter is woken first, but a thread arriving while the
  lock is free may take it first.

## Measurements

80,000 lock and unlock pairs on one mutex, by number of tasks. Milliseconds, before and after the
change:

| Tasks | Before | After |
|---|---|---|
| 1 | 197 | 174 |
| 2 | 271 | 244 |
| 4 | 416 | 251 |
| 8 | 1262 | 251 |

## Dependencies and consumers

Uses [[Eval Concurrent Line]] for its waiters and the outcome type from [[Eval Io]]. The parent
[[Eval Concurrent]] keeps the table of mutex handles and removes a handle once the lock is retired,
by a closing release, a close of an available lock, or a disposal.

## Resolved Grill Log

Resolved 2026-12-26.

- **Q:** Why is a recursive lock a refusal rather than a wait? **A:** A thread that waits for a lock
  it holds can never be woken by itself. A refusal reports the error at once.
- **Q:** Why does closing wait for the holder rather than take the lock by force? **A:** Forced release
  would let the closing thread run inside a section it does not own. The holder finishes its section,
  and then the lock is retired.
- **Q:** Why does the holder's release retire a closing lock? **A:** The thread that asked for the close
  may be interrupted while it waits, and the lock must still end retired. The holder's release is the
  event that retires it, so it does not depend on the closing thread.
- **Q:** Why are the release and the wake one step? **A:** Setting the lock available and waking the
  next waiter happen in one atomic step, so the woken waiter finds the lock free, not held by a thread
  that has already released it.

## Referenced by

[[Eval Concurrent]] · [[Eval Concurrent Line]] · [[Test Eval Waiting Line]] · [[Mutex Admission Spec]] · [[src/Pudu/Eval/_MOC]]
