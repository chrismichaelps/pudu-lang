---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Posix/Socket.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, posix, socket, network]
aliases: [Std Posix Socket]
---

# Std Posix Socket

## Purpose and interface

Socket creation, shutdown and readiness polling through POSIX calls.

- Address families: `afInet`, `afInet6`, `afUnix`. Socket types: `sockStream`, `sockDgram`.
- Shutdown modes: `shutRd`, `shutWr`, `shutRdwr`.
- Poll events: `pollin`, `pollout`, `pollerr`, `pollhup`.
- `socket(domain, kind, protocol) -> Result[Int, SysError]`.
- `shutdown(fd, how)`.
- `pollFd(fd, events, timeoutMs) -> Result[PollResult, SysError]`, with `type PollResult = { readyCount, revents }`.

## Grill Log

- **Q:** Why does `pollFd` answer both the ready count and the returned events?
  **A:** A caller waiting on one descriptor needs to know both whether anything was ready and which
  events it was, and the native call reports them together.

## Referenced by

[[Std Posix]]
