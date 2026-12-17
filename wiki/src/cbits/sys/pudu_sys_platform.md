---
type: module
path: "@root/packages/pudu/v0.1/cbits/sys/pudu_sys_platform.h"
fidelity: Active
domain: "[[Std Sys Native]]"
subsystem: "[[Native Runtime Dependencies]]"
tags: [module, native, systems, platform]
aliases: [Native Platform Shim Header]
---

# Native Platform Shim Header

## Purpose and interface

Platform-specific native shims for the systems API, for Darwin, Linux, the BSD family and Windows.
The file also holds CPU intrinsics, memory barriers, and runtime detection of CPU features.

The platform is selected by preprocessor conditions at the top of the file. Each platform branch
supplies the same set of functions, so the systems API above it does not change between targets.

## Grill Log

- **Q:** Why one header for every platform? **A:** The systems API calls one set of names, and the
  platform branch decides what each name does underneath.
- **Q:** Why detect CPU features at run time? **A:** A single binary can run on machines with and
  without a given instruction set, so the choice is made when the program starts.

## Referenced by

[[Std Sys Native]] · [[Native Runtime Dependencies]]
