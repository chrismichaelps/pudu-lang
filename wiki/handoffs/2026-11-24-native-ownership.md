---
type: handoff
status: DONE
issue: 995
aliases: [Native Ownership Delivery]
---

# Native Ownership Delivery

Architect → Backend Engineer → Test Engineer. Branch
`feature/995-native-ownership` carried the implementation; this measurement
pass is on `feature/995-native-ownership-measure`, which starts from the
native parity branch tip. This pass owns [[NATIVE-OWNERSHIP]],
[[Compiler Lower Array]], [[Compiler Frame Body]], [[Backend Frame Bodies]] and
[[Backend Frame Runtime]].

## Delivered

Backend Engineer → Test Engineer. The caller move and argument transfer are in place: `m = f(&m, ...)` moves `m` into the call when no other operand reads it, the caller clears its slot, and frame entry skips the retain for transferred parameters on both the heap and direct paths. A typed fast entry is taken only when no transfer is pending. Only counted aggregates (arrays, maps, sets, stores, records) move. [[Compiler Lower Tail Move]] moves the final read of a counted local, and [[Backend Emit Multi Map]] takes the key's array out of an exclusive tree path and updates both trees in place. The full property suite passes.

## Measurement

The committed harness measured the same fixtures, library and protocol at
three revisions on one machine (darwin x64, Apple M1, Node v22.0.0), five
samples each, cache off:

| Revision | MultiMap native | Maps native | Records native |
| --- | --- | --- | --- |
| `2f4c156e` (before the ownership work) | 3005.4 / 3042.6 ms | 217.8 / 221.2 ms | 47.9 / 50.7 ms |
| `7456d0c7e` (the ownership work, #995) | 3013.5 / 3042.1 ms | 218.0 / 223.3 ms | 45.4 / 47.5 ms |
| `b49a8550` (the in-place rewrite, #1019) | 533.4 / 539.7 ms | 92.0 / 93.5 ms | 41.4 / 43.7 ms |

Each cell is the minimum and the median of the five samples; the compiler and
fixture identities are in [[NATIVE-OWNERSHIP]] and in the harness's own JSON
report.

The measurement corrects an earlier attribution in this vault: the ownership
work did not itself move these workloads, and the improvement from about 3.0 s
to about 0.54 s belongs to the later in-place rewrite that the ownership work
made possible. The evaluator rows did not change across the three revisions
(MultiMap tree 688–716 ms, compiled 690–710 ms).

A native row times the executable's own runtime and an evaluator row times the
whole `pudu run` process — startup, checking and evaluation — so the rows are
separate measurements rather than a ratio between two engines.
[[Runtime Benchmark]] now has a native mode that builds each fixture once,
reports the build beside the samples and labels the scopes; its focused tests
pass.

## Exact next action

None; issue #995 closes with this measurement and the corrected attribution.

## Referenced by

[[handoffs/_MOC]] · [[NATIVE-OWNERSHIP]]
