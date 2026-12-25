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
- `compressAt(data, level, block)` compresses into one gzip member at a level from 0 to 9, in blocks of at most `block` bytes.
- `compress(data)` compresses at `BALANCED` with `LARGEST_BLOCK` blocks.
- `decompressWithin(stream, limit)` decodes one gzip member and refuses to produce more than `limit` bytes.
- `decompress(stream)` decodes one member of at most `OUTPUT_LIMIT` bytes of output.
- `crc32(data)` answers the CRC-32 of `data` as an `Int`, using [[Std Checksum]]'s `crc32`.

Every function takes bytes by reference and returns `Result[Bytes, Str]` for compression and decompression, and `Int` for the checksum. The codec primitives are runtime effects, so none of these may run in a constant initializer.

## Boundaries

The module depends only on [[Std Checksum]] and [[Std Option]]. It imports no HTTP, routing or protocol module, so a program that reaches it loads none of them. [[Std Compress Gzip]] keeps its own public names and delegates to this module for compression, decompression and checksums; its HTTP middleware is the only part that needs [[Std Http]].

Compressed output is one gzip member. Trailing data, including additional members, is refused by the decoder, as it is for [[Std Compress Gzip]].

## Grill Log

- Resolved: a module of its own, because a program loads every module it reaches. The middleware imported the HTTP server's routing, so a program that only wanted archives or a desktop protocol also loaded the server. Compression below the protocols lets [[Std Archive Zip]], [[Std Desktop Protocol]] and [[Std Desktop Update]] reach the codec without reaching HTTP.
- Resolved: [[Std Compress Gzip]] still exports the same names, so no caller changes. The gzip module keeps its public interface and calls this one for the byte work, so the split is internal.
- Resolved: the checksum lives here because archives and gzip members share it, and it answers an `Int` so archive checks run at runtime speed.

## Referenced by

[[src/Std/_MOC]] · [[Std Compress Gzip]] · [[Std Archive Zip]] · [[Std Desktop Protocol]] · [[Std Desktop Update]]
