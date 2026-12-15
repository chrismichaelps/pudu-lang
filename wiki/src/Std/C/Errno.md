---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C/Errno.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, errno]
aliases: [Std C Errno]
---

# Std C Errno

## Purpose and interface

Reads and sets the thread's `errno` and maps codes to their numbers and messages.

- `get()`, `set(code)`, `clear()`, `strerror(code) -> Str`.
- Named constants for the POSIX codes, each a function returning the platform value: `eperm`,
  `enoent`, `esrch`, `eintr`, `eio`, `ebadf`, `eagain`, `enomem`, `eacces`, `efault`, `ebusy`,
  `eexist`, `enotdir`, `eisdir`, `einval`, `emfile`, `enospc`, `espipe`, `erofs`, `epipe`,
  `erange`, `enosys`, `etimedout`, `econnrefused`, `eaddrinuse`.

## Grill Log

- **Q:** Why are the error numbers functions rather than fixed integers?
  **A:** The numeric values differ between platforms, so each function asks the native layer for
  the value on the running system through an index.

## Referenced by

[[Std C]]
