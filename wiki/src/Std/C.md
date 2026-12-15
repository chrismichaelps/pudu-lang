---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, ffi]
aliases: [Std C]
---

# Std C

## Purpose and interface

The front door to the C library bindings: ABI sizes, `errno`, and the C heap. Each function
delegates to a submodule.

- `abi() -> AbiInfo`: ISO C primitive sizes and alignments of the host target.
- `errno() -> Int`, `strerror(code) -> Str`.
- `malloc(size) -> Result[RawPtr, SysError]`, `free(ptr)`.

## Grill Log

- **Q:** Why is this module a thin re-export rather than the bindings themselves?
  **A:** Each C area lives in its own submodule (`Std.C.Errno`, `Std.C.Stdlib`, `Std.C.Types`), and
  this module gives one stable entry point so callers need not know the split.

## Referenced by

[[Standard Library]]
