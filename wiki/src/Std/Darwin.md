---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Darwin.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, darwin, platform]
aliases: [Std Darwin]
---

# Std Darwin

## Purpose and interface

Access to macOS and Darwin system interfaces.

- `type MachTimebase = { numer, denom }`.
- `isAvailable()`, `kqueue()`, `keventPollRead(kq, fd, timeoutMs)`.
- `machAbsoluteTime()`, `machTimebase()`.
- `sysctlInt(name)`, `sysctlStr(name)`.
- `arc4random()`, `arc4randomUniform(upperBound)`.

Each call checks availability first and answers `Unavailable` on a host without Darwin interfaces.

## Grill Log

- **Q:** Why is the availability check repeated in each call rather than done once?
  **A:** Each call is usable on its own, so a caller that never checks `isAvailable` still gets a
  named `Unavailable` error and not a failed foreign call.
- **Q:** Why does `machTimebase` return a record?
  **A:** Mach ticks convert to nanoseconds through a ratio. The record keeps the two parts together
  so the caller cannot drop one of them.

## Referenced by

[[Standard Library]]
