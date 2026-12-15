---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Posix/Utsname.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, posix, platform]
aliases: [Std Posix Utsname]
---

# Std Posix Utsname

## Purpose and interface

The host's identity as reported by POSIX `uname`.

- `type Utsname = { sysname, nodename, release, version, machine }`.
- `uname() -> Result[Utsname, SysError]`.

The first field is read by itself. If it fails, the call answers the last error; the remaining four
are then read in order.

## Grill Log

- **Q:** Why is the first field read before the others?
  **A:** If `uname` itself fails, every field fails with it, so the first read decides whether the
  record is built at all and the error is reported once.

## Referenced by

[[Std Posix]]
