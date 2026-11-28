---
type: architecture
tags: [architecture, backend, native, ownership]
aliases: [Native Ownership]
---

# Native Ownership

Issue #995. Native code keeps values shared that a program holds alone, so the
runtime's in-place paths for trees and arrays never run. This page records how
native calls and locals hand ownership along instead of adding references.

## Sources of extra references

- The caller keeps a local alive in a temporary through a call that borrows it.
- Callee entry retains every owned parameter while the caller still holds the
  argument.
- Each read of a local retains, including its last.
- Primitive bodies read record fields into locals before updating them.

## Caller move

An assignment whose right side is a call that borrows the assigned local, with
no other operand reading that local, passes the local by move. The local is
empty until the assignment stores the result. A failure inside the call ends
the program or the task that owns the local, so no code observes the empty
local.

## Argument transfer

A call argument produced by a move is transferred. The caller moves the cell
into the outgoing argument area and clears its own slot. A thread-local transfer
mask names the transferred argument positions; the callee's entry reads and
clears it and skips the retain for those parameters, so the callee holds the
only reference. The heap path carries the mask in the call step and the
dispatcher sets it before creating the frame; the direct path sets it before
the direct call. Every other entry sees an empty mask.

Only counted aggregates move: arrays, maps, sets, stores and records. A typed fast entry borrows its arguments, so a direct function enters its fast form only when no transfer is pending. The mask names the first 32 positions; a later moved argument is copied and retained.

## Later steps

[[Compiler Lower Tail Move]] moves the final read of a counted local in a function's tail. [[Backend Emit Multi Map]] updates a MultiMap record held once in place: it takes the key's array out of an exclusive tree path, appends to it, and inserts into exclusive trees.

## Measurement

The committed harness measured the same fixtures, the same library and the
same protocol at three revisions on one machine (darwin x64, Apple M1, eight
processors, Node v22.0.0), five samples each, cache off:

```bash
P=$(cabal list-bin exe:pudu --enable-optimization=2)
node bench/eval.mjs "$P" --benchmarks MultiMap,Maps,Records \
  --modes native,tree,compiled --samples 5 --json
```

| Revision | MultiMap native | Maps native | Records native |
| --- | --- | --- | --- |
| `2f4c156e` (before the ownership work) | 3005.4 / 3042.6 ms | 217.8 / 221.2 ms | 47.9 / 50.7 ms |
| `7456d0c7e` (the ownership work, #995) | 3013.5 / 3042.1 ms | 218.0 / 223.3 ms | 45.4 / 47.5 ms |
| `b49a8550` (the in-place rewrite, #1019) | 533.4 / 539.7 ms | 92.0 / 93.5 ms | 41.4 / 43.7 ms |

Each cell is the minimum and the median of the five samples. The compiler
binaries are identified by their SHA256 (`b6697e0016ad8d07…` before the
ownership work, `530c8b83b33ea31c…` after it, `9ff61c1f80207b67…` after the
in-place rewrite), and the fixtures by theirs (`MultiMap`
`4ca2dd3b597f320f…`, `Maps` `927cbaa33974efd1…`, `Records`
`9773aa4a6e27c153…`); the harness records the same identities in its JSON
report.

Two things follow, and the older wording of this page claimed only the
flattering one. The ownership work itself did not move these workloads: the
three native rows of the first two revisions agree within the run's noise.
What it did was make a value held once able to be updated in place, and the
rewrite that uses that path is #1019's work; that rewrite is what moved
MultiMap from about 3.0 s to about 0.54 s and Maps from about 0.22 s to about
0.09 s. The evaluator rows did not change across the three revisions
(MultiMap tree 688–716 ms, compiled 690–710 ms).

A native row times the executable's own runtime; an evaluator row times the
whole `pudu run` process — startup, checking and evaluation. The rows are
separate measurements, not a ratio between two engines, and a native row
below an evaluator row says that a prebuilt executable finished sooner than a
`pudu run` on this machine, nothing more. [[Runtime Benchmark]] builds each
native fixture once, reports that build beside the samples, and labels the
two scopes.

## Referenced by

[[NATIVE-PERFORMANCE]] · [[NATIVE-EMISSION]] · [[handoffs/2026-11-24-native-ownership]]
