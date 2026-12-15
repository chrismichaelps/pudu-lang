---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Posix/Time.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, posix, time, clock]
aliases: [Std Posix Time]
---

# Std Posix Time

## Purpose and interface

POSIX clocks and sleeping.

- Clock identifiers: `clockRealtime`, `clockMonotonic`, `clockProcessCputime`, `clockThreadCputime`.
- `clockGettimeNanos(clockId) -> Result[Int, SysError]`: reads a clock in nanoseconds.
- `nanosleep(nanos) -> Result[(), SysError]`.

## Grill Log

- **Q:** Why are readings returned in nanoseconds rather than seconds and nanoseconds?
  **A:** A single `Int` carries the full reading, so callers subtract two readings directly without
  combining two fields.

## Referenced by

[[Std Posix]]
