---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Posix/Signal.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, posix, signals]
aliases: [Std Posix Signal]
---

# Std Posix Signal

## Purpose and interface

POSIX signal numbers and the `kill` and `raise` calls that send them.

- Signal numbers: `sighup`, `sigint`, `sigquit`, `sigterm`, `sigkill`, `sigusr1`, `sigusr2`,
  `sigpipe`, `sigalrm`.
- `kill(pid, sig)`: sends a signal to a process.
- `raise(sig)`: sends a signal to the calling process.

## Grill Log

- **Q:** Why are the signal numbers functions instead of constants?
  **A:** The numbers differ between platforms, so each function reads the value the running system
  defines.
- **Q:** How does this module differ from `Std.Signal`?
  **A:** `Std.Posix.Signal` sends signals. `Std.Signal` only listens for a stop request, so a program
  can receive one without sending anything.

## Referenced by

[[Std Posix]]
