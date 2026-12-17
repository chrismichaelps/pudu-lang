---
type: module
path: "@root/packages/pudu/v0.1/cbits/sys/pudu_sys_abi.h"
fidelity: Active
domain: "[[Std Sys Native]]"
subsystem: "[[Native Runtime Dependencies]]"
tags: [module, native, systems, abi]
aliases: [Native Systems ABI Header]
---

# Native Systems ABI Header

## Purpose and interface

Part of the native systems shim for the Pudu systems API. It covers three areas:

- queries of the target's ABI layout;
- thread-local error number access, with a table of host error codes;
- raw native pointer operations and volatile memory-mapped I/O primitives.

Each function is a static function. `pudu_sys_errno_get` returns the calling thread's error number
as a 32-bit integer.

## Grill Log

- **Q:** Why does the shim read the error number through a function? **A:** The error number is
  per thread, and the systems API needs it as a value it can return to Pudu code.
- **Q:** Why are memory-mapped I/O primitives volatile? **A:** Device registers change outside the
  program's control, so each access must reach the device and may not be reordered or elided.

## Referenced by

[[Std Sys Native]] · [[Pudu Sys Constants]]
