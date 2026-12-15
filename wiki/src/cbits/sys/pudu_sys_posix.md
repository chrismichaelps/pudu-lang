---
type: module
path: "@root/packages/pudu/v0.1/cbits/sys/pudu_sys_posix.h"
fidelity: Active
domain: "[[Std Sys Native]]"
subsystem: "[[Native Runtime Dependencies]]"
tags: [module, native, systems, posix]
aliases: [Native POSIX Shim Header]
---

# Native POSIX Shim Header

## Purpose and interface

A compatibility shim for the POSIX.1-2024 interface, used by the systems API on non-Windows
targets. It covers file descriptors, memory mapping, file status, sockets, polling, signals,
dynamic loading, clocks, the system name structure, and resource limits.

The header is compiled only where the target is not Windows. It includes the constants header of
the native systems layer.

## Grill Log

- **Q:** Why is this header excluded on Windows? **A:** These are POSIX interfaces, and the Windows
  target is covered by the platform header instead.
- **Q:** Why use the constants header rather than the platform's own constants? **A:** The systems
  API needs one numbering for flags on every target, and the constants header supplies it.

## Referenced by

[[Std Sys Native]] · [[Pudu Sys Constants]]
