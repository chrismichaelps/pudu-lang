---
type: module
path: "@root/website/browser/runtime.c"
fidelity: Active
tags: [website, browser, runtime, c11]
aliases: [website browser runtime]
---
# Website Browser Runtime

The C11 host surface the search program needs in the browser. It is compiled with the program to
WebAssembly and provides exactly what the program calls and nothing more.

It has four parts. A size-class allocator serves requests from fixed classes of blocks, so the program's
allocations never fragment one another and every block returns to its class at the end of a query. One
read-only file is the compact index, mapped once at the start of a query. The output hand-off passes the
rendered markup to the page as one buffer and its length. There is no clock and no thread: a query has
no time dependence and runs on the page's one thread.

The instance is created for one query and discarded after its output is read. The runtime therefore has no
reset path; the allocator and the file are created with the instance and freed with it.

## Interface

| Function | Purpose |
| --- | --- |
| `pudu_alloc`, `pudu_free` | size-class allocation for one query |
| `pudu_index_open`, `pudu_index_read` | the read-only compact index, one file |
| `pudu_emit` | hands the output buffer and its length to the page |

## Invariants

- Every allocation is released with the instance; nothing outlives one query.
- The index is read-only; no export writes to it.
- The runtime exposes no clock, random source, or thread entry point.
- A failed allocation ends the query with an empty answer rather than a partial one.

## Grill Log

- **Q:** Provide a general-purpose allocator? **A:** No. _Rationale:_ the program allocates a few
  sizes repeatedly; fixed classes are simpler to check and never fragment. _Rejected:_ a general
  heap with coalescing.
- **Q:** Add a clock for timing? **A:** No. _Rationale:_ a query's answer must not depend on when it
  runs, and a clock would invite that dependence. _Rejected:_ a timing export for diagnostics.

Resolved Grill Log: the runtime is a per-query allocator, one read-only index, and an output hand-off,
with no clock and no thread.

## Referenced by

[[website Browser]] · [[website browser build]] · [[architecture/WEBSITE]]
