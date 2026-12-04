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

A call argument produced by a move is transferred. The call edge carries an
explicit transfer list: one `pudu_transfer_arg` per moved argument, naming the
argument position and the caller slot the move came from, sorted by position.
Frame entry validates the whole list — positions within the call and strictly
increasing, every target parameter owned, every source an owned slot of the
caller and named at most once — then retains the borrowed parameters, adopts
the transferred ones without retaining, and clears the caller's source cells.
The commit happens at entry, after the frame is secured: a depth refusal, a
malformed descriptor or an allocation failure leaves the caller's slots whole
for its own unwind path. The heap path carries the list in the call step; the
direct path passes a static table emitted per block, and a call that moves
nothing passes none. Any number of arguments may move.

Only counted aggregates move: arrays, maps, sets, stores and records. A typed
fast entry borrows its arguments, so a direct function enters its fast form
only when no transfer is pending.

## Later steps

[[Compiler Lower Tail Move]] moves the final read of a counted local in a function's tail. [[Backend Emit Multi Map]] updates a MultiMap record held once in place: it takes the key's array out of an exclusive tree path, appends to it, and inserts into exclusive trees.

## User drop and moves (#1028)

A value whose type implements `Drop`, or stores a part that does, needs drop.
Ownership checking gives it one owner: a by-value use moves it, a read after a
move is refused, a field cannot be moved out alone, a type with its own `drop`
cannot be taken apart, a holder, closure, module value or field store cannot
keep it, and nothing moves out of a borrow (E4001–E4012). The checker publishes
the moving uses and owning binders in the settled module, so the interpreter
and native lowering read the same facts.

The interpreter drops an owned value when its scope ends, on `Done`, `Unwound`
and `Aborted`, newest first. A type's own `drop` runs first with the value
whole; its parts follow in declaration order. Native lowering emits one glue
function per needs-drop type and a per-function drop table; the table runs
before frames unwind, so a panic releases every active frame. Two-engine
traces cover normal exit, return, break, continue, `?`, matches, replacement
and stops, and the success corpus is counted for allocations.

See [[Type Ownership]], [[Eval Drop]], [[Compiler Lower Drop]] and
[[Native Emission Coverage]].

Async function and async lambda parameters are owned and dropped by their task.
A task that owns such a value is awaited where it is made (E4010), including an
async method taking `self` by value on a receiver that needs drop. A type that
needs drop cannot stand for a type parameter at any instantiation (called,
qualified, taken as a value, or as a method), borrows included (E4011); `Self`
is a type parameter too, so a trait default inherited by an implementation
whose target needs drop is refused at that implementation.

An awaited result belongs to the scope that awaited it: the task hands the
value over, and that scope drops it when it ends.

An array threaded through a call and assigned back (`out = f(out, ...)`) moves
on both sides: the tail move ends the callee's last read of its parameter, and
the receiver move passes the caller's binding by move, also when the other
arguments are an array literal of independent elements (#1104). Inside a loop
the tail move ends the last read of a local the body declares, and of an outer
local the body reassigns before any further read when no `break` or `continue`
lies between; an outer local the body does not reassign is never moved.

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

Threaded array (#1104), native on macOS arm64, before the fix:
`out = words(out, [7u32, 3u32])` cost 17 µs per call at 1,000 calls, 478 µs at
16,000 and 2.96 ms at 64,000. The same pushes in a local loop stay at 5 to 8 ns
per byte.

After the fix (#1104 compiler change and the [[Std Mobile Stream]] writers
written in place), the same probe threading word pairs through `words` costs
about 0.64 µs per call at every size; a field append costs about 0.55 µs.
Before the fix it rose from 17 µs at 1,000 pairs to 3.3 ms at 64,000.

Partial results, each with one half of the fix:

- Compiler change alone, old writer: the cost still rose to 3.1 ms at the
  largest size.
- New writer, old compiler: the cost rose from 4 µs to 471 µs.

Both halves are needed for a flat per-call cost.

Mobile view benchmark before the loop rule (#1104 writer and compiler changes),
native on macOS arm64: 200 rows mounted in 28 ms and 2,000 rows in 3,090 ms; an
update of every label took 3 ms at 200 rows and 85 ms at 2,000.

After the full #1104 ownership and C11 frame-runtime changes (nested loop-body
declarations and tuple/sum moves in [[Compiler Lower Tail Move]], destructured
subject release in [[Compiler Lower Tuple]], taken base and retained-field
temporary release in [[Compiler Frame Body]], single-use temporary argument
transfer in [[Backend Frame Bodies]], parameter-only entry retain + zero-slot
release skip + 1024-cell frame cache in [[Backend Frame Runtime]], narrowing
`Option.unwrapOr(convertInteger)` fusion in [[Compiler Lower Convert]], and
single-owner `Work` / `Outcome` threading in [[Std Mobile View]] and
[[Std Mobile Stream]]), native on macOS arm64:
- 200 rows (601 nodes, 25,310 bytes): mount 1 ms (down from 28 ms), update < 1 ms/round (down from 3 ms), `words` 135 ns/pair (down from 751 ns).
- 2,000 rows (6,001 nodes, 254,910 bytes): mount 12 ms (down from 3,090 ms / 2,106 ms), update 8 ms/round (down from 85 ms), `words` 134 ns/pair (down from 751 ns). Scaling is strictly linear O(n) with zero array copies.

## Referenced by

[[NATIVE-PERFORMANCE]] · [[NATIVE-EMISSION]] · [[handoffs/2026-11-24-native-ownership]]
