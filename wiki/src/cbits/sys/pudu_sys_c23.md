---
type: module
path: "@root/packages/pudu/v0.1/cbits/sys/pudu_sys_c23.h"
fidelity: Active
domain: "[[Std Sys Native]]"
subsystem: "[[Native Runtime Dependencies]]"
tags: [module, native, systems, compatibility]
aliases: [Native Standard Library Shim Header]
---

# Native Standard Library Shim Header

## Purpose and interface

A compatibility shim for the standard system library, for platforms whose libraries lack the newer
functions the systems API relies on. It covers the standard library's general, string, input and
output, time, limits and bit-counting facilities, and checked integer arithmetic. The platform
checks in the file select the parts that each target needs.

The header includes the platform's error, limits, math and atomic headers. On Windows it takes a
separate branch.

## Grill Log

- **Q:** Why does the shim branch on the platform at the top? **A:** The Windows system library lacks
  several functions that the other targets provide, so those are supplied here.
- **Q:** Why are checked integer operations part of a compatibility header? **A:** The systems API
  reports overflow as a refusal, and the checked forms give it that answer on every target.

## Referenced by

[[Std Sys Native]] · [[Native Runtime Dependencies]]
