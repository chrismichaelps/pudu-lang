---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Runtime/Share.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Share Counts]
---
# Native Share Counts

## Purpose and interface

Export shareRuntimeParts :: [(Text, [Text])] and shareRuntimeDependencies ::
Text -> [Text], published through [[Backend Runtime]] and
[[Native Runtime Dependencies]].

Every reference count in the native runtime goes through these macros:

| Macro | Meaning |
| --- | --- |
| `pudu_share(count)` | take a reference |
| `pudu_unshare(count)` | give one up; true for the last |
| `pudu_sole(count)` | true when the value is held once, which allows an update in place |
| `pudu_claim(owner, length)` | move a text owner's written length forward if nobody else has moved it |
| `PUDU_KEEP` | publish a kept constant once |
| `PUDU_HOSTED` | marks a host call made while holding the run gate |

In a parallel program (see [[Native Host State]]) the macros are atomic. In
every other program they are plain arithmetic. A count seen as one needs no
atomic write to release, because no other thread can hold the value.

## Mode selection

The emitter defines `PUDU_PARALLEL` only for a program that starts threads,
uses no foreign block, callback, window or audio device, and is built as an
executable. Every other program is emitted without it and keeps the
single-thread arithmetic. Threads of a program outside that set still take
turns through the run gate, because the code they call has never been asked to
be reentrant.

## Negative logic

No atomic operation is emitted into a program that cannot run two threads at
once. A release is one macro that reports whether it was the last reference, so
a caller never splits a read from a write.

## Resolved Grill Log

Q: Atomic counts in every program? **A:** No. A program with one thread would pay for each count, and the cost falls on every text, tree and cell operation, though only threaded programs can use the result.

Q: Is letting one thread run at a time simpler? **A:** Yes, but eight threads then take eight times as long as one, and a server uses one core. The parallel mode exists for that case.

Q: Why is the exiting thread's gate kept rather than released? **A:** No other thread may be inside a host call while cells, output and handles are released, so the exiting thread takes the gate and keeps it. Kept constants are not released at exit while started threads still run.

Q: Why may two threads compute one kept constant? **A:** The result is a pure value. The first to finish publishes it with `PUDU_KEEP`, and the other drops its own equal copy, so no lock is held during the computation.

## Dependencies and consumers

[[Backend Runtime]] · [[Native Runtime Dependencies]] · [[Native Text Runtime]] · [[Native Persistent Trees]] · [[Native Host State]] · [[Backend Frame Program]]

## Referenced by

[[src/Pudu/Backend/_MOC]] · [[Native Text Runtime]] · [[Native Persistent Trees]]
