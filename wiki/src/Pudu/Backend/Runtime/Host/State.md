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
