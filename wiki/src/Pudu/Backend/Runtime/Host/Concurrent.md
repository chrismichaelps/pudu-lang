---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Runtime/Host/Concurrent.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Host Concurrent]
---
# Native Host Concurrent

Export the family's runtime parts and their prerequisites.

Cells, locks, channels and threads behind their tokens. A held value is a box of one member; the function that releases the box names its type.

Its forward declaration of `pudu_frame_depth` carries no attribute, because the definition now precedes every body ([[Backend Frame Runtime]]); a plain tentative declaration is valid on either side of it.

A failure on a started thread runs the cleanup hook before the long jump, so stack frames of direct functions release their owned values while their storage is still live.

The first cell opened arranges `pudu_host_cells_end` at exit. It releases every cell still registered exactly as `disposeCell` does (drop the held box, free the cell, forget its token), so a cell the program never disposes lives as long as the program and is then released (#1026). The exiting thread holds the run gate, so no other thread reaches a cell during the release.

## Grill Log

- **Q:** What runs when a started thread fails? **A:** The cleanup hook runs before the long jump, so the owned values of direct function frames are released first.

A started thread's failure ends that thread, not the program. Threads take turns through the run gate.

The gate counts live worker threads from registration until successful or
failed completion. Both exits retire the count before leaving the gate, so
the main thread skips scheduler clock checks after the last worker exits
when no external callback gate has been enabled.

- **Q:** May an undisposed cell stay allocated past the end of the program? **A:** No; the counted-allocation run found every `Std.Html.Memo` program ending with live blocks. Cells are released at exit like constant cells and the kept-HTML cache. Rejected: requiring every program to dispose its cells, which the interpreter does not require.

## Mutex close (#935)

Close retires an available mutex immediately. Closing an owned mutex stops
admission while the closer waits through the run gate. The owner's release
retires the token and wakes the closer. Self-close is refused and leaves the
owner able to release the mutex normally.

## Channel ring buffer reuse

An open channel keeps its backing ring buffer allocated when `count` drops to zero (resetting `first = 0`), eliminating per-message `malloc`/`free` churn on steady-state producer/consumer channels, and keeps `room` a power of two (`1`, `4`, `8`, ...) so ring indexing uses single-cycle `& (room - 1)` bitmasking instead of integer division. Closing an empty channel or draining a closed channel frees `channel->items` immediately.

## Who is woken (#1442)

Each object keeps its own queues, described in [[Native Host State]].

| Change | Woken |
|---|---|
| An item is sent | one receiver |
| An item is taken | one sender |
| The channel is closed | every receiver and sender |
| A lock is released | one thread that waits to take it |
| A lock starts closing | every thread that waits to take it |
| A closing lock is released | every closer |
| A thread ends | every thread that joins it |

One change makes room for one thread, so waking one is enough: a thread that finds its item or lock
already taken waits again, and the next change wakes the next. Setting a cell wakes no one, because
nothing waits on a cell.

- **Q:** Can waking one lose a message? **A:** No. A receiver sleeps only when the channel is empty, and
  each item sent wakes one sleeping receiver. A receiver whose wait ends as it is woken looks at the
  channel once more before it gives up.

## Parallel programs (#1292)

In a program emitted with `PUDU_PARALLEL` a thread runs Pudu code at the same
time as the others. Channel operations hold the gate lock only for the host call
itself; a wait releases the lock and sleeps in the queue of what it waits for. Threads of
any other program still take turns through the run gate. See [[Native Share Counts]].

## Referenced by

[[Native Host Runtime]] · [[Native Host Services]] · [[Native Share Counts]]
