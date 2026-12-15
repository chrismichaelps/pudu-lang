---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Linux.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, linux, platform]
aliases: [Std Linux]
---

# Std Linux

## Purpose and interface

Access to Linux kernel interfaces.

- `type EpollEvent = { readyCount, fd, events }`.
- Constants: `EPOLL_CTL_ADD`, `EPOLL_CTL_DEL`, `EPOLL_CTL_MOD`, `EPOLLIN`, `EPOLLOUT`, `EPOLLET`.
- `isAvailable()`, `epollCreate1`, `epollCtl`, `epollWaitOne`.
- `eventfd`, `timerfdCreate`, `memfdCreate`, `getrandom(buf, length, flags)`.
- `uptimeSeconds()`, `totalRamBytes()`, both read from `sysinfo`.

Every call checks availability first and answers `Unavailable` on a host without the interface.

## Grill Log

- **Q:** Why is `EPOLLET` written as an unsigned 32-bit value?
  **A:** The flag is the high bit of the event mask, which does not fit a signed 32-bit integer, so it
  is held as `UInt32` with the bit pattern the kernel uses.
- **Q:** Why does `epollWaitOne` answer one event rather than a list?
  **A:** The native call takes a single event slot, and the function reports the count the kernel
  returned alongside the one event read.

## Referenced by

[[Standard Library]]
