---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_collect.c"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Runtime]]"
tags: [module, runtime, collection, gc]
aliases: [pudu-collect, Pudu Collect]
---

# pudu-collect

## Purpose and interface

Sets the run-time system's collection and allocation flags from the program. Collections run on
several cores once a program has started a thread, and a program that shows a window keeps a small
allocation area and collects while idle at a fixed pace. The functions are:

```c
void pudu_collect_together(uint32_t collectors);
void pudu_allocate_sparingly(uint32_t megabytes);
```

`pudu_collect_together` is called from [[Eval Collection]] through a foreign import, with the
collector count that module computed. `pudu_allocate_sparingly` is called by the same module with 4,
from the startup of a packaged program that carries the window module and from each send to a window.

## Behavior

`pudu_collect_together`:

- If parallel collection is already enabled, the function returns without change. A choice made with
  the run-time system's own options is kept.
- Otherwise it sets three flags: the number of collection threads to `collectors`, the generation
  collected in parallel to `0`, and parallel collection to enabled.
- The flags are read at the start of each collection, so a change holds from the next one. A
  collection already running is not affected.
- Repeated calls set the same values again and change nothing.

`pudu_allocate_sparingly`:

- Sets the run-time system's minimum allocation area per capability to the requested megabytes,
  converted to blocks. It acts only while the area still equals the value the executable was linked
  with, 16 MB. An area set on the command line is different and is left alone.
- Hands the areas out in chunks, so it divides the chunk size by the same ratio as the area. A smaller
  area is the same number of smaller chunks.
- Sets the area and the chunk size at once. The run-time system applies them when a collection ends,
  so a request followed by a collection holds at once.
- Sets the idle collection interval to 60 seconds, if the interval is still its default of zero. An
  interval set on the command line is kept. An idle program then collects at most once a minute.
- Repeated calls change nothing after the first, because the area no longer equals the linked value.

## Governance

The functions write run-time system flags directly and so depend on the run-time system's
internal structure. They are the only native code that touches those flags. The linked value of
16 MB is a constant in this file and must equal the allocation area the executable is linked with.
The idle interval is also a constant in this file. Any change to the flags these functions set must be
matched in [[Eval Collection]], and the count passed to `pudu_collect_together` must stay at least one.

## Measurements

Measured on macOS with 8 cores, for a packaged window program:

| Measure | Before | After |
| --- | --- | --- |
| Processor time at rest, over 10 seconds | 0.37 s | 0.04 s |
| Peak footprint of the packaged application | 242 MB | 193 MB |
| Time to first page | 0.55 s | 0.55 s |
| Call time | 1 ms | 1 ms |

## Grill Log

- **Q:** Why 60 seconds between idle collections? **A:** A window program wakes for every event, and
  each wake would otherwise earn an idle collection. At rest over 10 seconds the processor time fell
  from 0.37 s to 0.04 s. No other interval is recorded.
- **Q:** Why divide the chunk size with the area? **A:** A smaller area is the same number of smaller
  chunks, so the hand-out keeps its count at the smaller size, rather than handing out chunks sized
  for the linked area.

## Referenced by

[[src/cbits/_MOC]] · [[Eval Collection]] · [[pudu-cabal]]
