---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cache/Pack.hs"
fidelity: Active
domain: "[[Compiler Pipeline]]"
subsystem: "[[Frontend]]"
tags: [module, cache, library, products]
aliases: [Cache Pack]
---

# Cache Pack

## Purpose

Carry compiled products in one file beside a library. An installation or a deployment ships the
products of its library with the library, so the first program run there compiles none of it. The
file is read, never written, by a compile. [[Compiler Cache]] consults it before the user's cache
directory.

## Interface

```text
data Pack
openPack :: Text -> FilePath -> IO (Maybe Pack)
readPacked :: Pack -> String -> IO (Maybe ByteString)
writePack :: Text -> FilePath -> Map String ByteString -> IO Int
```

`openPack` takes the compiler identity the file must carry. `writePack` takes the same identity, the
path of the file, and the entries by name. It answers how many entries it wrote.

## Algorithm and invariants

The file starts with the text `pudu-products-1`, a newline, the compiler identity, and a newline. Then
comes the number of entries as eight bytes, little-endian. The table follows: one row per entry, with
the name (64 characters, a digest in hexadecimal), the offset of the payload, and its size, each
offset and size as eight bytes. The payloads follow the table.

- **Opening reads the table only.** `openPack` reads the heading and the table and keeps one handle
  open. The payloads are read when a name is asked for.
- **Lookup is a search of the table by halves.** Rows are in name order, so `readPacked` halves the range
  of rows at each comparison until one row remains. A name of the wrong width is absent.
- **A pack is whole or absent.** A file that is missing, was made by another compiler, or is cut
  short opens as no pack. A payload that comes back short is a miss.
- **Writing is atomic.** `writePack` writes a temporary file beside the final name and renames it into
  place, so a compiler starting meanwhile opens a whole pack or none. A failed write removes the
  temporary file.
- **Names end in a digest.** An entry's name ends with the digest that `nameDigest` computes over the entry.
  The digest covers the entry's kind, so an entry whose name has a kind prefix, such as an image or a
  verdict, is written and read like a product.
- **Only entries with a full-width name are written.** The count returned is the number of rows.

## Governance

- **The identity is the version and the source digest.** The pack takes its identity from the
  compiler's version text and the digest of its sources. A deployment copies files, which changes the
  path and the modification time of an executable, so an identity built from those would reject a
  pack that its own compiler made. Directory caches still use the executable's path, size and time;
  see [[Cache Location]].
- **Each entry is verified by its reader.** An entry's bytes end with their own digest, which the
  product cache checks before it decodes the entry. This module returns the bytes as stored.
- **No write from a compile.** Nothing in a compile calls `writePack`. Only `pudu prepare` writes a
  pack, see [[Pudu CLI Prepare]].
- **Ordinary permissions.** The file has the ordinary permissions of a created file, so whoever reads
  the library reads it.

## Negative Logic (Prohibited Paths)

- No decoding of entries, no digest check, and no knowledge of what a product means. Those belong to
  [[Compiler Cache]] and [[Cache Persist]].
- No handle is shared with a writer. A pack that is being replaced is opened by its old name until
  the rename.

## Linkage

- **Requires:** [[Pudu Version]] for the identity text, supplied by the caller.
- **Consumed by:** [[Compiler Cache]], [[Pudu CLI Prepare]].

## Grill Log

- **Q (2026-12-24):** Why a table read by halves, with entries read on demand, rather than the whole
  file? **A:** Opening costs the table only, so a program that needs three products reads three
  payloads, however many the library holds. _Rejected:_ reading the whole file at open, which costs
  every product of the library in every run that uses the library.
- **Q (2026-12-24):** Why is the identity the version and source digest, and not the executable's path
  and time? **A:** A deployment copies the files, which changes both the path and the time, so an
  identity built from them would refuse a pack its own compiler made. The version and the source digest
  name the build without naming where it sits. _Rejected:_ the path, size and time that name a
  directory cache, which suit a cache that is never moved.
- **Q (2026-12-24):** Why is a damaged entry a miss rather than a failed pack? **A:** Each entry ends
  with its own digest, which the product cache checks. A damaged payload is then one absent product,
  and the compile checks that module again. _Rejected:_ rejecting the whole pack, which would discard
  every intact entry beside it.

- **Q (2026-12-25):** Why is the kind prefix in a name not used to separate entries? **A:** The digest
  already covers the kind, so the prefix adds nothing to an entry's identity, and every kind follows one
  rule in the pack. _Rejected:_ filtering entries by prefix when the pack is written, which would carry an
  image only when its name happened to say so.

## Referenced by

[[src/Pudu/_MOC]] · [[Compiler Cache]] · [[Pudu CLI Prepare]]
