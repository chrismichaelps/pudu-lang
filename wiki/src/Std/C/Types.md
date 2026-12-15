---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C/Types.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, types, pointer, abi]
aliases: [Std C Types]
---

# Std C Types

## Purpose and interface

Native pointers and the size and alignment of C primitive types on the host.

- `type RawPtr = { address: UInt64 }`: a native address, independent of interpreter memory.
- `nullPtr`, `fromAddr`, `addr`, `isNull`, `offset(ptr, bytes)`, `diff(a, b)`.
- Typed access: `readU8`, `readU16`, `readU32`, `readU64`, `readI64`, `readF64` and their
  `write` counterparts. Null pointers are refused.
- `copyFromBytes(dst, bytes)`, `copyToBytes(src, count)`.
- `sizeof*` and `alignof*` for C types; `type AbiInfo` gathers them in `abiInfo()`;
  `abiSummary()` formats them as text.

## Grill Log

- **Q:** Why is `RawPtr` a record rather than a plain integer?
  **A:** The type keeps native addresses apart from ordinary integers, so a number cannot be passed
  where a pointer is expected without a visible conversion.
- **Q:** Why does `copyToBytes` fill a zeroed array before the native copy?
  **A:** The native copy writes into an array that already has its length, so the buffer is sized
  first and then the bytes are copied into it.

## Referenced by

[[Std C]]
