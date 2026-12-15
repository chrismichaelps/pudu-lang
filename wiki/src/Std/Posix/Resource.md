---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Posix/Resource.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, posix, resource-limits]
aliases: [Std Posix Resource]
---

# Std Posix Resource

## Purpose and interface

Process resource limits and usage through POSIX `getrlimit` and `getrusage`.

- `type Rlimit = { soft: Int, hard: Int }`, where `-1` denotes infinity.
- Resource codes: `rlimitNofile()`, `rlimitStack()`, `rlimitAs()`.
- `getrlimit(resource) -> Result[Rlimit, SysError]`.
- `maxRssBytes() -> Result[Int, SysError]`: peak resident set size.

## Grill Log

- **Q:** Why is `-1` used for an unlimited limit rather than a separate value?
  **A:** It is the value the native call reports for infinity, so the record carries the platform's
  answer unchanged and the caller tests for `-1`.

## Referenced by

[[Std Posix]]
