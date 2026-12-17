---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Bsd.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, bsd, platform]
aliases: [Std Bsd]
---

# Std Bsd

## Purpose and interface

Access to interfaces that exist on BSD-family systems (FreeBSD, OpenBSD, NetBSD, DragonFly).

- `isAvailable() -> Bool`.
- `kqueue() -> Result[Int, SysError]`: creates a kernel event queue descriptor.
- `arc4random() -> Result[UInt32, SysError]`: a 32-bit random integer.

Both calls answer `Unavailable` on a system without the BSD interfaces.

## Grill Log

- **Q:** Why does each call check availability before calling the native layer?
  **A:** The same program can run on a non-BSD system. The check turns a missing interface into an
  `Unavailable` error with the interface name, not into a failed foreign call.

## Referenced by

[[Standard Library]]
