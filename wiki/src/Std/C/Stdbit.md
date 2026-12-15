---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C/Stdbit.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, bits, endian]
aliases: [Std C Stdbit]
---

# Std C Stdbit

## Purpose and interface

Bit counting and bit-width queries on 64-bit unsigned values, and the byte order of the target.

- `isLittleEndian()`, `isBigEndian()`.
- `leadingZeros`, `leadingOnes`, `trailingZeros`, `trailingOnes`, `countOnes`, `countZeros`.
- `hasSingleBit`, `bitWidth`, `bitFloor`, `bitCeil`.

## Grill Log

- **Q:** How is `leadingOnes` computed?
  **A:** It complements the value (the maximum `UInt64` minus `x`) and counts leading zeros of the
  result, so it reuses the single count instruction used by `leadingZeros`.
- **Q:** What does `bitCeil` answer for a value above 2^63?
  **A:** Zero. The shift would reach 64, so the function returns 0 instead of an overflowed power of
  two.

## Referenced by

[[Std C]]
