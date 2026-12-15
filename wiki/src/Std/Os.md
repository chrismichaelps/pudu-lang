---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Os.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, os, platform]
aliases: [Std Os]
---

# Std Os

## Purpose and interface

Operating-system facts and memory mapping that works on both POSIX and Windows hosts.

- `type OsKind = OsLinux | OsDarwin | OsFreeBsd | OsOpenBsd | OsNetBsd | OsWindows | OsUnknown`.
- `currentOs()`, `osName()`.
- `pid()`, `pageSize()`, `cpuCount()`, `monotonicNanos()`.
- `allocAligned(alignment, size)` and `freeAligned(ptr)`.
- `mapAnonymous(length)` and `unmap(ptr, length)`: a read-write anonymous region, through `mmap` or
  `VirtualAlloc`.
- `type MappedRegion = { ptr, length, live }` with `mapRegion`, `regionIsLive`, `regionPtr`, `unmapRegion`.

## Grill Log

- **Q:** Why does `pageSize` answer 4096 on Windows without a call?
  **A:** The Win32 binding here has no page-size query, so the module uses the page size that Windows
  x86 and ARM targets use in practice.
- **Q:** Why does `MappedRegion` refuse a second unmap?
  **A:** The region's pointer is cleared and its `live` flag set to false on the first unmap, so a second
  call returns `InvalidArg` instead of unmapping memory that may now belong to something else.

## Referenced by

[[Standard Library]]
