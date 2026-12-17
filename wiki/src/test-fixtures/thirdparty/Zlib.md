---
type: module
path: "@root/test-fixtures/thirdparty/Zlib.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, foreign, zlib, binding]
aliases: [Zlib]
---

# Zlib

## Purpose and interface

Foreign-binding fixture against the system zlib library. A `foreign "z"` block declares `zlibVersion`,
`crc32`, `adler32`, and `compressBound`. The byte-run functions take a byte buffer beside its length as an
`Int32`.

The exported `main` returns `Int32`. It fails with status 1 when the version string is empty. Otherwise it
writes four lines: the CRC-32 of `hello`, which the source notes as the published value `0x3610A686`, the
CRC of an empty run, the CRC of a run with an embedded zero byte, and a check that lending a run leaves it
unchanged and keeps its length. It ends with the compress bound for 1000 bytes.

## Grill Log

- **Q:** Why is an empty run crossed as a length of zero rather than as no argument? **A:** A boundary that
  dropped the run for empty input would change the checksum of an empty payload. The fixture passes a
  zero-length run explicitly.
- **Q:** Why check a run containing a zero byte? **A:** A byte run is not text. A length-aware boundary must
  count the zero byte, which a text-terminated one would stop at.

## Referenced by

Foreign Interface · [[Runtime Evaluation Spec]]
