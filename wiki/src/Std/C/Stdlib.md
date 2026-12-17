---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C/Stdlib.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, memory, heap]
aliases: [Std C Stdlib]
---

# Std C Stdlib

## Purpose and interface

The C heap and general utilities from `<stdlib.h>`, plus an ownership-tracked heap block.

- `malloc(size)`, `calloc(count, size)`, `realloc(ptr, size)`, `free(ptr)`.
- `alignedAlloc(alignment, size)`, `alignedFree(ptr)`.
- `getenv(name) -> Option[Str]`, `strtol(text, base)`, `strtod(text)`.
- `type HeapBlock = { mut ptr, size, aligned, mut live }` with `allocBlock`, `alignedBlock`,
  `blockIsLive`, `blockPtr`, `blockSize`, `freeBlock`.

Negative sizes and counts are refused as `InvalidArg` before the native call.

## Grill Log

- **Q:** Why does `allocBlock` use `calloc` rather than `malloc`?
  **A:** A block handed out to the program starts zeroed, so it never exposes earlier heap contents.
- **Q:** What stops a `HeapBlock` from being freed twice or used after it is freed?
  **A:** `freeBlock` checks the `live` flag, clears the pointer and sets `live` to false, and
  `blockPtr` refuses a block whose flag is false.

## Referenced by

[[Std C]]
