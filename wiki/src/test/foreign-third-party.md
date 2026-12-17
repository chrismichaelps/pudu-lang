---
type: module
path: "@root/test/foreign-third-party.mjs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, foreign, ffi]
aliases: [Foreign Third Party Script]
---

# Foreign Third Party Script

## Purpose and interface

Tests the foreign boundary against libraries not written in this repository, in the shapes their headers declare. Usage: `node test/foreign-third-party.mjs [path-to-pudu]`.

Two libraries are exercised:

- SQLite, whose open function returns its handle through a caller-provided slot and whose close function returns an integer
- zlib, which reads a byte run with its length beside it, and whose answer for a known input is published so a misaligned or short run is detected

When a library is not installed on the machine, that half is skipped rather than failed, because the test targets the boundary and not the machine's packages.

## Grill Log

- **Q:** Why test against real libraries when the repository has its own shim? **A:** A shim can take whatever signature the boundary admits, so it proves the bridge but not the shapes real libraries use. A third-party library is constrained by its own header, which is the case the boundary must handle.
- **Q:** Why skip rather than fail when a library is absent? **A:** The machine's packages are outside the repository. Failing on an absent package would make the suite depend on the host rather than the compiler.

## Referenced by

[[00-INDEX]]
