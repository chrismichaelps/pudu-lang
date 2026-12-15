---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C/Stdio.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, io, file]
aliases: [Std C Stdio]
---

# Std C Stdio

## Purpose and interface

Buffered C file streams through `FILE *`, and file-level operations on paths.

- `type FileStream = { handle: UInt64 }`.
- Seek origins: `seekSet()`, `seekCur()`, `seekEnd()`.
- `fopen(path, mode)`, `fclose(stream)`, `fflush(stream)`, `fread`, `fwrite`, `fseek`, `ftell`, `rewind`.
- `remove(path)`, `rename(oldPath, newPath)`.

Failures that the C call reports through `errno` return `Err` with the last error.

## Grill Log

- **Q:** Why does `fclose` refuse a zero handle as `InvalidArg` rather than calling the native close?
  **A:** A closed or null stream has handle zero, and passing it to `fclose` is undefined behaviour.
  The check makes a double close a returned error.
- **Q:** Why do `fread` and `fwrite` answer a plain count rather than a `Result`?
  **A:** They return the number of items transferred, which the caller compares with the request, so
  a short transfer is a value and not a failure.

## Referenced by

[[Std C]]
