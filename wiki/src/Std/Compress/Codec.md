---
type: module
path: "@root/lib/Std/Compress/Codec.pudu"
fidelity: Active
tags: [module, stdlib, compression, gzip, checksum]
aliases: [Std Compress Codec]
---
# Std Compress Codec

## Purpose

Compress and decompress bytes as gzip members, and answer the CRC-32 that archives and gzip members store. The module sits below every protocol that carries compressed bytes.

## Interface

- `BALANCED` is the level 6 that trades size for time evenly; `LARGEST_BLOCK` is 65535 bytes; `OUTPUT_LIMIT` is 64 MiB.
- `compress(data)` compresses into one gzip member at `BALANCED` with `LARGEST_BLOCK` blocks.
- `decompressWithin(stream, limit)` decodes one gzip member and refuses to produce more than `limit` bytes. Its error is one of four plain clauses: the data is not gzip; the compressed data ends early; the decompressed data is larger than allowed; the compressed data is damaged. The decoder's own text is never returned.
- `decompress(stream)` decodes one member of at most `OUTPUT_LIMIT` bytes of output, with the same four clauses.
- `crc32(data)` answers the CRC-32 of `data` as an `Int`, using [[Std Checksum]]'s `crc32`.

Every function takes bytes by reference and returns `Result[Bytes, Str]` for compression and decompression, and `Int` for the checksum. The `Str` error is always one of the clauses above, so a message can be shown to a person as it stands. The codec primitives are runtime effects, so none of these may run in a constant initializer.

## Boundaries

The module depends only on [[Std Checksum]] and [[Std Option]]. It imports no HTTP, routing or protocol module, so a program that reaches it loads none of them. [[Std Compress Gzip]] keeps its own public names, its structured `GzipError`, and its own compression and decompression calls. It takes only the checksum and the three named limits (`BALANCED`, `LARGEST_BLOCK`, `OUTPUT_LIMIT`) from this module; its HTTP middleware is the only part that needs [[Std Http]].

Compressed output is one gzip member. Trailing data, including additional members, is refused by the decoder, as it is for [[Std Compress Gzip]].

## Grill Log

- Resolved: a module of its own, because a program loads every module it reaches. The middleware imported the HTTP server's routing, so a program that only wanted archives or a desktop protocol also loaded the server. Compression below the protocols lets [[Std Archive Zip]], [[Std Desktop Protocol]] and [[Std Desktop Update]] reach the codec without reaching HTTP.
- Resolved: [[Std Compress Gzip]] still exports the same names, so no caller changes. The gzip module keeps its public interface, its structured errors and its own byte calls; only the checksum and the three named limits are shared.
- Resolved: the checksum lives here because archives and gzip members share it, and it answers an `Int` so archive checks run at runtime speed.
- Resolved: `decompressWithin` answers worded clauses rather than a constructor name or the decoder's own text. The desktop asset and update messages show that error to a person, so it must read as a sentence that says what is wrong: the data is not gzip, it ends early, it is larger than allowed, or it is damaged. Four clauses cover every failure the decoder reports, so callers need no mapping of their own.

## Referenced by

[[src/Std/_MOC]] · [[Std Compress Gzip]] · [[Std Archive Zip]] · [[Std Desktop Protocol]] · [[Std Desktop Update]]
