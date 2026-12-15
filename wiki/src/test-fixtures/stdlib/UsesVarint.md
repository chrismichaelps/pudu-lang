---
type: module
path: "@root/test-fixtures/stdlib/UsesVarint.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, varint, encoding]
aliases: [Uses Varint]
---

# Uses Varint

## Purpose and interface

Executable fixture for [[Std Varint]]. Its `main` returns the number of held assertions, in ten numbered
groups.

Unsigned LEB128 is checked for single-byte values, the three-byte encoding of 624485 (bytes `e5 8e 26`),
the power-of-two boundaries 128 and 16384, and the largest 64-bit value, which takes ten bytes. A
truncated buffer decodes to none, and decoding at a given offset reads bytes from that position while
negative and past-end offsets decode to none. ZigZag mapping is checked for zero, positive and negative
values. Signed LEB128 is checked for small values, including `-64` as the single byte `7f`, and for
large positive and negative values, which must round trip. The tenth byte of an unsigned value carries
only bit 63, so a set higher bit decodes to none while the value with only bit 63 round trips.

## Grill Log

- **Q:** Why is the tenth byte of an unsigned value checked against a single bit? **A:** A 64-bit value
  needs ten bytes, and the tenth may carry only bit 63. A larger tenth byte would pass 64 bits, so the
  decoder refuses it rather than wrapping.
- **Q:** Why is the encoding of 624485 pinned to exact bytes? **A:** The bytes match the standard
  reference example, so a change to the packing order is caught by a fixed expected value.

## Referenced by

[[Std Varint]]
