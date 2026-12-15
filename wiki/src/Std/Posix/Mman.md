---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Posix/Mman.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, posix, memory, mmap]
aliases: [Std Posix Mman]
---

# Std Posix Mman

## Purpose and interface

Memory mapping through POSIX `mmap` and related calls.

- Protection flags: `protNone`, `protRead`, `protWrite`, `protExec`.
- Mapping flags: `mapShared`, `mapPrivate`, `mapAnonymous`.
- `msync` flags: `msSync`, `msAsync`, `msInvalidate`.
- `mmap(addr, length, prot, flags, fd, offset)`, `munmap`, `mprotect`, `msync`, `mlock`, `munlock`.

Each function answers `Unavailable` when the POSIX layer is not present.

## Grill Log

- **Q:** Why is the mapping released only through `munmap`?
  **A:** The mapped address is a native resource with no owner in Pudu, so the mapping must be
  released explicitly; the `mmap` doc says so, since nothing else frees it.

## Referenced by

[[Std Posix]]
