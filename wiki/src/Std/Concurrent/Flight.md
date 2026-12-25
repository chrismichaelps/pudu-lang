---
type: module
path: "@root/lib/Std/Concurrent/Flight.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, concurrency]
aliases: [Std Concurrent Flight]
---

# Std Concurrent Flight

## Purpose and interface

Single flight: callers that ask for the same key while its work is under way share one run of that work and one answer.

- `type Run[V] = { ticket: Int, answer: Future[V] }`, the run under way for a key.
- `type Flight[K, V] = { running, tickets, guard }`, the table of runs, held by the callers that share it.
- `flight() -> Flight[K, V]`, a table with nothing under way.
- `share(target, key, work) -> Result[V, ConcurrentError]`, waits for the answer of `work` for `key`.
- `shareUntil(target, key, stop, work) -> Result[Option[V], ConcurrentError]`, the same, for a caller that stops waiting when `stop` fires.
- `forget(target, key) -> Result[Bool, ConcurrentError]`, lets the next call for `key` run its own work.
- `underWay(source) -> Int`, the number of keys with work under way.

## Semantics

- A call finds the key listed or not. When it is not listed, the call lists a new run under a new ticket and
  becomes the leader. The leader runs `work` on its own thread, inside `Concurrent.contain`.
- A call that finds the key listed waits on that run's future and receives the same answer as the leader.
- A crash in `work` settles the run as a failure carrying the crash. Every waiter receives that failure.
  Any other fault in the table itself is reported as `Concurrent.Other`.
- Nothing is kept after the answer. Once the run settles, the next call runs its own work again.
- The key leaves the table before the answer is set. A listed run therefore always has a leader that will
  settle it, and a call that arrives after the key has left starts a new run.
- `forget` removes the listing and answers whether there was one. Waiters on the earlier run still receive
  its answer. Removal at the end of a run checks the ticket, so a run that finishes late cannot remove a
  newer listing for the same key.
- In `shareUntil`, a follower whose `stop` fires stops waiting and answers `None`. The leader does not stop:
  it finishes `work`, and its own caller receives `Some`, because other callers may be waiting for the answer.
- Work that asks for its own key while it runs finds its own listing and waits for itself. The module
  documents this rule and does not detect it.
- The table is changed only under `guard`. The work itself runs outside the guard, so runs for different keys
  proceed at the same time.

## Grill Log

- **Q:** Keep the answer after the run, so that later calls return it without running the work? **A:** No.
  _Rationale:_ a cache needs an age limit and a rule for invalidation, and that is a separate decision.
  _Rejected:_ a time-limited cache inside the flight.
- **Q:** When the work crashes, run it again for each waiter? **A:** No, every waiter receives the crash.
  _Rationale:_ the waiters asked for the same answer, and running the work again repeats whatever made it fail.
  _Rejected:_ retrying per waiter.
- **Q:** Remove the key after the answer is set? **A:** No, before. _Rationale:_ a caller that finds a listed key
  must find a run that will settle, and a settled run must not hand a late caller an old answer as current.
  _Rejected:_ removal after settling.
- **Q:** Can an earlier run, finishing after `forget`, remove the newer listing? **A:** No, removal checks the
  ticket. _Rationale:_ without it, `forget` followed by a new run would be undone by the old run ending.
  _Rejected:_ removal by key alone.
- **Q:** Does a follower that stops waiting also stop the work? **A:** No. _Rationale:_ other callers may be
  waiting on the same answer. _Rejected:_ cancelling the leader's work when one caller's token fires.
- **Q:** Detect a caller that waits for its own key? **A:** No, it is documented. _Rationale:_ detection needs
  the identity of the work that is running, and the table does not record it. _Rejected:_ a check on the
  calling thread.

## Referenced by

[[src/Std/_MOC]] · [[Std Concurrent]] · [[Std Concurrent Coordinate]] · [[Uses Concurrent Flight All]]
