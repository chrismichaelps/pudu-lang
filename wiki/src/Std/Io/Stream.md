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

Also exported: `DEFAULT_CHUNK_SIZE` (64 KiB), and the helpers `bufReader`, `bufWriter`, `limitReader`, `teeReader`, `memoryReader`, `memoryWriter`, `memoryRemaining`, `writtenBytes`, `copyChunked`, `intoBytes` and `intoInnerWriter`.

## Interface

- `trait Reader`: `read(self: &mut Self, maxBytes: Int) -> Result[Bytes, Str]` (empty `Bytes` signals EOF).
- `trait Writer`: `write(self: &mut Self, data: &Bytes) -> Result[Int, Str]`, `flush(self: &mut Self) -> Result[(), Str]`.
- `MemoryReader`, `MemoryWriter` — in-memory `Bytes` streams.
- `BufReader[R: Reader]`, `BufWriter[W: Writer]` — buffered adapters with bypass-copy when request size reaches buffer capacity.
- `LimitReader[R: Reader]` — enforces a hard byte budget.
- `TeeReader[R: Reader, W: Writer]` — mirrors read bytes into a writer in one pass.
- `copy`, `copyN`, `readAll` — bounded 64 KiB chunk streaming helpers.

## Resolved Grill Log

- **Q:** Why bypass the internal buffer on large reads/writes (`>= capacity`)? **A:** Avoids an extra memory copy when the caller's request already fills or exceeds the buffer.

## Grill Log

- **Q:** How does a reader signal end of stream?
  **A:** By returning empty bytes, so no separate end flag is needed.
- **Q:** Why does an in-memory writer concatenate only once?
  **A:** It gathers chunks and joins them on `intoBytes`, so writing many small chunks does not copy the buffer each time.

## Referenced by

[[src/Std/_MOC]] · [[Std Io]] · [[architecture/STDLIB]]
