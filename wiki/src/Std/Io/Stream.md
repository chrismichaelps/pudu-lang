---
type: module
path: "@root/lib/Std/Io/Stream.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, io, stream, buffered]
aliases: [Std Io Stream]
---
# Std Io Stream

## Purpose

Composable byte stream traits (`Reader`, `Writer`) and zero-copy/bypass-copy adapters (`MemoryReader`, `MemoryWriter`, `BufReader`, `BufWriter`, `LimitReader`, `TeeReader`, `copy`, `copyN`, `readAll`).

## Interface

- `trait Reader`: `read(self: &mut Self, maxBytes: Int) -> Result[Bytes, Str]` (empty `Bytes` signals EOF).
- `trait Writer`: `write(self: &mut Self, data: &Bytes) -> Result[Int, Str]`, `flush(self: &mut Self) -> Result[(), Str]`.
- `MemoryReader`, `MemoryWriter` — in-memory `Bytes` streams.
- `BufReader[R: Reader]`, `BufWriter[W: Writer]` — buffered adapters with bypass-copy when request size reaches buffer capacity.
- `LimitReader[R: Reader]` — enforces a hard byte budget.
- `TeeReader[R: Reader, W: Writer]` — mirrors read bytes into a writer in one pass.
- `copy`, `copyN`, `readAll` — bounded 64 KiB chunk streaming helpers.

## Resolved Grill Log

- **Q:** Why bypass the internal buffer on large reads/writes (`>= capacity`)? **A:** Matches Go `bufio` and Rust `BufReader`/`BufWriter`: avoids an extra memory copy when the caller's request already fills or exceeds the buffer.

## Referenced by

[[src/Std/_MOC]] · [[Std Io]] · [[architecture/STDLIB]]
