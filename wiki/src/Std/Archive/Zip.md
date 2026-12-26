---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Archive/Zip.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, archive, zip, compression]
aliases: [Std Archive Zip]
---

# Std Archive Zip

## Purpose and interface

Reads and writes zip archives with stored and deflated entries.

- `type Entry = { path, data, stored }`; `file(path, data)` writes compressed, `stored(path, data)`
  writes as is.
- `type ZipError = NotAnArchive | Truncated(Int) | UnsupportedMethod(Int) | BadChecksum(Str) | TooLarge`.
- `writeArchive(entries)` answers the archive bytes; `readArchive(archive)` answers the entries.
- `find(entries, path)`, `names(entries)`, `entryLimit()` (256 MiB), `explain(reason)`.

Uses [[Std Compress Codec]] for compression, bounded decompression and the CRC-32. It does not reach
the HTTP server or any protocol module.

## Grill Log

- **Q:** Why is the stored flag read back from the archive instead of chosen by the reader?
  **A:** Writers decide per entry. A JPEG compresses to nothing, so most writers store it, and a
  reader that assumed one method would be wrong for some entries.
- **Q:** Why is an entry refused when its name contains `..` or starts with `/`?
  **A:** An archive that names a path outside its directory is refused, so unpacking cannot write
  outside the target.
- **Q:** Why does reading stop at a fixed limit per entry?
  **A:** A compressed entry can claim any expanded size. Capping the inflated size at 256 MiB turns a
  hostile archive into a refusal rather than a memory exhaustion.

## Referenced by

[[Standard Library]]
