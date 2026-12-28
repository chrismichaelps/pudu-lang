---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Runtime/Host/State.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Host State]
---
# Native Host State

Export the family's runtime parts and their prerequisites.

What a host call leaves behind for the program to read: whether it was done, what the host said when it was not, and the run gate that lets one thread run at a time.

## Grill Log

- **Q:** Is the host-call state shared between threads? **A:** No. The state is per thread and is read once, after the call that set it.

The state is per thread, read once after the call that set it. The run gate keeps reference counts and the frame engine single-threaded, as the interpreter's own scheduler runs one evaluation at a time.

The live registry uses an inline table for its first eight entries and
indexes relative to the first token in the current live generation. When
the last object is forgotten, reset the storage and base while continuing
the monotonic token sequence. Refuse invalid, stale, and wrong-kind tokens
before accessing the table. The run gate still protects registry access.
Yield checks the scheduler clock while workers are live or an external
callback can enter. The last worker's exit restores the single-thread path
in runs without external callback admission.

## Waiting queues (#1442)

A lock, a channel, a reader-writer lock and a thread each hold a `pudu_host_queue` of the threads that
wait for it. `pudu_host_wait_in` puts the calling thread at the end of one queue and sleeps on that
thread's own condition. `pudu_host_wake_one` and `pudu_host_wake_all` take threads off the queue and
signal them. A thread that waits for something else is not touched, so waiting threads add nothing to
the cost of a message or a request.

- Every change to a queue is made under the gate's lock.
- A waiter is taken off by whoever wakes it, or by itself when its time is up. A waiter woken as its
  time ends counts as woken, so a wake is never lost.
- A thread waits for one thing at a time, so its place in a queue is one thread-local record. No queue
  holds an address in a stack frame.
- The object wakes every waiter before it is released, so no waiter refers to a queue that is gone.
- `pudu_host_wait` and `pudu_host_changed` remain for the rare waits on foreign leases and callbacks,
  which have no object of their own to wait in.

Measured with `bench/service/Service.pudu`, arm64 macOS, 8 cores, `/json` over 16 kept connections:

| State of the server | Requests per second before | After |
|---|---|---|
| Fresh | 33807 | 36522 |
| 1003 threads, 1000 of them waiting | 577 | 30970 |

- **Q:** Why a queue in each object rather than one condition for all? **A:** With one condition every
  change wakes every waiting thread, and each looks at its own object and sleeps again. The cost of a
  request then grows with the threads that have nothing to do. _Rejected:_ a table of queues by token,
  which makes unrelated objects share a queue.

## Parallel programs (#1292)

In a program emitted with `PUDU_PARALLEL` the gate is a plain lock, not a
turn-taking token. It is held only during a host call that touches state threads
share (tokens, handles, sockets, channels, output buffers), never while Pudu code
runs. Host calls that touch only their operands are listed in `ungatedHosts`
(Emit/Kernel.hs) and do not take it. The exiting thread takes the lock and keeps
it, so no other thread is inside a host call during teardown. See
[[Native Share Counts]].

## Referenced by

[[Native Host Runtime]] · [[Native Host Services]] · [[Native Share Counts]]
