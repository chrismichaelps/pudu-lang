---
type: module
path: "@root/test-fixtures/stdlib/UsesProductionCore.pudu"
fidelity: Active
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, io, sync, concurrency, fs]
aliases: [Uses Production Core]
---
# Uses Production Core

## Purpose

End-to-end interpreter and native parity fixture exercising:
- `Std.Sync` C11 `<stdatomic.h>` `AtomicInt`, `AtomicBool`, and writer-preference `RwLock`.
- `Std.Io.Stream` `Reader`/`Writer`, `MemoryReader`/`MemoryWriter`, `BufReader`/`BufWriter` (buffered and bypass-copy), `LimitReader`, `TeeReader`, `copy`, `copyN`, `readAll`.
- `Std.Fs.walkDir` iterative depth-bounded recursive directory traversal.
- `Std.Concurrent.Timer` `sleepCancelable` and drift-free `Ticker`.
- `Std.Channel` `OneShot`, `Watch`, and `selectTwoWithin`.

## Resolved Grill Log

- **Q:** Keep all outputs deterministic across runs? **A:** Yes — timing tests assert behavioral outcomes (cancelled vs elapsed, tick count) rather than raw wall-clock timestamps.

## Referenced by

[[Std Io Stream]] · [[Std Concurrent Timer]] · [[Std Sync]] · [[Std Fs]] · [[Std Channel]]
