---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C/Time.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, time]
aliases: [Std C Time]
---

# Std C Time

## Purpose and interface

Calendar and processor time from `<time.h>`.

- `time()`: seconds since the Unix epoch.
- `clock()`, `clocksPerSec()`: processor ticks and their frequency.
- `difftime(endSec, startSec)`: the difference in seconds.
- `timespecUtcNanos()`: UTC time in nanoseconds from `timespec_get`.

## Grill Log

- **Q:** Why is `difftime` plain subtraction?
  **A:** Both arguments are integer seconds on the same clock, so the difference needs no native call.
- **Q:** Why does `timespecUtcNanos` refuse a negative answer?
  **A:** A negative result means the native call failed, so the function reports the last error.

## Referenced by

[[Std C]]
