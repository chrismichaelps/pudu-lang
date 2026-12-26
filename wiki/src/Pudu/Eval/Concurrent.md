---
type: module
path: "@root/src/Pudu/Eval/Concurrent.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, concurrency]
aliases: [Eval Concurrent]
---
# Eval Concurrent

## Bounded channel waits

`channelReceiveWithin` validates mathematical token and millisecond values before narrowing.
Its nested optional outcome denotes timeout, closed-empty or a delivered value. An atomic probe
avoids allocating a timer for ready, closed or zero-wait calls. Empty positive waits create one
private timer, bracket its lifetime and atomically select an available value, closure or expiry.
Queued values and closure precede expiry; timeout performs no dequeue. Interruption releases the
timer. No timer enters the evaluation's resource registries. The wait, its timer and its waiting line
are in [[Eval Concurrent Line]]; the queue is in [[Eval Concurrent Channel]].
Resolved Grill Log: bound multiplication before delay conversion; release timers after every
outcome; retain ordinary blocking receive and reuse the same atomic queue probe.

## Explicit disposal

`cellDispose` retires its holder before removing it; later reads and swaps fail. `mutexDispose`
requires an unowned lock, retires its state before removal and wakes admitted waiters to refusal.
`threadForget` removes only completed outcomes; replayable joining remains unchanged beforehand.
Unknown and repeated disposal fail. Tokens are never reused. Mask the retirement/removal phase
against interruption. `concurrentCounts` exposes quiescent table sizes for runtime regression tests.
Resolved Grill Log: retire before removal to close admitted-operation races; refuse active owners.
## Purpose
Own one evaluation's host threads, bounded channels, mutexes, and atomic cells referenced by opaque
Pudu tokens.
## Interface
Registers/joins threads; creates and operates channels, mutexes, and cells; sleeps; and closes all
concurrency resources in that evaluation's store at teardown.
## Governance and algorithm
Tables use never-reused tokens. The queue of a channel and the owner of a mutex are held by their own
modules, described in [[Eval Concurrent Channel]] and [[Eval Concurrent Mutex]]; the parent holds only
the handles to them. Cell swaps are atomic and joined outcomes are replayable. No public primitive interrupts
an active thread; explicit forgetting refuses it. Blocking runtime waits are interruptible during
evaluation teardown, while a call held inside foreign code stops only once it returns. Host exceptions become
`IoOutcome` failures at the evaluator boundary. Stores are isolated per evaluation, and teardown
cannot invalidate another embedded program's tokens. Teardown stops remaining threads through
`trySynchronous` from [[Eval Io]], so an interrupt arriving while threads are stopped still ends the
program rather than being absorbed as a failed stop.
## Grill Log
- **Q:** Copy host resources inside `Value`? **A:** No. _Rationale:_ copying identity-bearing
  resources would create multiple owners of one state. _Rejected:_ unbounded queues; swallowed worker
  failures; list-backed FIFO append; permissive double-unlock; claiming structured async equivalence.
- **Q:** Keep one process-global table? **A:** No. _Rationale:_ an evaluation owns only the workers
  and synchronization objects it created. _Rejected:_ global clearing at program exit.
## Referenced by
[[src/Pudu/Eval/_MOC]] · [[Std Concurrent]] · [[Std Channel]] · [[Std Sync]] · [[Eval System Tests]] · [[Eval Concurrent Line]] · [[Eval Concurrent Channel]] · [[Eval Concurrent Mutex]] · [[Test Eval Waiting Line]]

## Bounded mutex admission (#476)

mutexLockWithin validates mathematical token and duration before narrowing: 0 through 3600000 milliseconds. A shared atomic probe acquires an available mutex, refuses its current owner or retired state, and waits only for another owner. Ordinary acquisition uses the same probe. Expiry changes no ownership; admission precedes expiry atomically. Ready and zero waits allocate no timer. The private bracketed timer helper also preserves channel dequeue/closure precedence and retires on completion or interruption.
Resolved Grill Log: recursive ownership is a refusal, never a retry; bound admission without canceling an admitted callback. Preserve owner-only release and retirement races. [[Mutex Admission Spec]] proves these boundaries.

## Joined scope retirement (#480)

mutexClose validates the mathematical token, stops admission atomically, and joins an existing foreign owner. Closing retains that owner identity; only its release may complete retirement. Unowned close retires immediately. Self-owned close refuses before state change. New/parked acquisition sees Missing. Owner release masks retirement/removal so a canceled closer cannot retain a completed registration. Disposal continues to refuse held or closing locks. Unknown/repeated close refuses. Resolved Grill Log: close admission before joining; preserve owner-only release; never force-release admitted work.

## Channel and mutex modules

The channel and mutex internals are in three modules under `Pudu/Eval/Concurrent/`. The parent keeps
the registry of handles: it maps a token to a channel or mutex, forgets a mutex once it is retired,
and empties both tables at teardown. Its channel operations look a handle up and pass the work to
the module.

| Module | Holds |
|---|---|
| [[Eval Concurrent Line]] | the waiting line: places, wakes, probes and timed waits |
| [[Eval Concurrent Channel]] | the bounded queue, closing, and the sender and receiver lines |
| [[Eval Concurrent Mutex]] | the lock's owner state, admission, release, closing and disposal |

The parent keeps threads (registration, joining, forgetting), cells, atomic counters, read-write
locks, sleeping, the table sizes reported by `concurrentCounts`, and the handle tables for channels
and mutexes. A channel handle stays registered after it is closed, until the store closes. A mutex
handle is removed when the lock is retired.

## Collection on thread start

`threadRegister` calls `shareCollection` from [[Eval Collection]] before it registers the thread, so
the first thread a program starts turns on parallel collection. Repeated calls change nothing, and
a choice made on the command line is kept.
Resolved Grill Log: collection is requested per thread start rather than at program start, because a
single-threaded program has little to collect and pays to wake the other cores.
