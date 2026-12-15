---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Posix.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, posix, platform]
aliases: [Std Posix]
---

# Std Posix

## Purpose and interface

The entry point for POSIX.1-2024 system calls, re-exporting a few of the most used.

- `isAvailable() -> Bool`.
- `getpid() -> Result[Int, SysError]`.
- `pageSize()` (`sysconf` page size) and `cpuCount()` (online processors).
- `uname() -> Result[Utsname, SysError]`.

## Grill Log

- **Q:** Why do `pageSize` and `cpuCount` go through `Unistd.sysconf` rather than the native layer?
  **A:** Both are `sysconf` queries, and the `Std.Posix.Unistd` module owns that call and its name
  constants, so this module only selects the name.

## Referenced by

[[Standard Library]]
