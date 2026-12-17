---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Sys/Native.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, native, ffi, sys]
aliases: [Std Sys Native]
---

# Std Sys Native

## Purpose and interface

The foreign binding to the built-in `pudu_sys` native shim. The shim is shared by `Std.C`, `Std.Posix`,
`Std.Os`, the platform modules, `Std.Arch` and `Std.Embedded`, in both interpreter and native builds.

- `type SysError = Errno(Int, Str) | Unavailable(Str) | InvalidArg(Str)`.
- Platform and target queries: `platformOs`, `platformArch`, `isLittleEndianRaw`, `cSizeof`, `cAlignof`.
- Errno: `errnoGet`, `errnoSet`, `errnoConst`, `strerrorRaw`.
- Native memory: `ptrReadU8` through `ptrReadF64`, `ptrWriteU8` through `ptrWriteF64`, and copies to and
  from Pudu bytes.
- Volatile register access: `mmioReadU8` through `mmioWriteU64`.
- C heap: `cMalloc`, `cCalloc`, `cRealloc`, `cFree`, `cAlignedAlloc`, `cAlignedFree`.

Each foreign function is declared here with the symbol it binds to in the shim's table.

## Grill Log

- **Q:** Why is the shim's symbol table sorted?
  **A:** The native side looks symbols up by binary search, so the declarations and the table must agree
  on names, and a parity check requires the table to stay in strict ASCII order.
- **Q:** Why do the selector functions take a number rather than a name?
  **A:** The shim answers each query through an indexed table, so the Pudu side passes a selector and the
  C side returns the value. The documented C name is checked against the table to keep the two aligned.

## Referenced by

[[Standard Library]]
