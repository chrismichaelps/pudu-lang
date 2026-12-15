---
type: module
path: "@root/test-fixtures/stdlib/UsesAdler32.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, encoding, checksum]
aliases: [Uses Adler32]
grammar: "[[grammar/pudu]]"
---

# Uses Adler32

## Purpose and interface

Executable fixture for `Std.Adler32`. It checks the empty checksum (1), a single byte, and the canonical value for `"Wikipedia"`, which the file gives as 0x11E60398 (300286872). It also checks incremental `update`, the rolling `roll` step over "abcd" to "bcde" and "bcde" to "cdef", `combine` of two parts against the whole text, a payload of 6000 bytes that crosses the accumulation boundary, text and byte inputs agreeing, and order sensitivity.

## Grill Log

- **Q:** Which published value is the reference for the whole-text check? **A:** The file comment names the RFC 1950 test vector "Wikipedia" and its value 0x11E60398. The check compares the computed checksum to that number.

## Referenced by

[[00-INDEX]]
