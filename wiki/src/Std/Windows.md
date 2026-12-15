---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Windows.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, windows, win32, platform]
aliases: [Std Windows]
---

# Std Windows

## Purpose and interface

Access to Win32 calls for memory, libraries, process identity and timing.

- Constants: `MEM_COMMIT`, `MEM_RESERVE`, `MEM_RELEASE`, `PAGE_READONLY`, `PAGE_READWRITE`,
  `PAGE_EXECUTE_READ`.
- `isAvailable()`.
- Memory: `virtualAlloc`, `virtualFree`, `virtualProtect`.
- Libraries: `loadLibrary(name)`, `getProcAddress(handle, symbol)`, `freeLibrary(handle)`.
- Process and errors: `getLastError()`, `getCurrentProcessId()`.
- Timing: `queryPerformanceCounter()`, `queryPerformanceFrequency()`.

Failed calls answer an `Errno` error that carries the value of `GetLastError` and the name of the
call that failed.

## Grill Log

- **Q:** Why does each failure carry `GetLastError` rather than a fixed message?
  **A:** The Win32 error code is the only detail that says why the call failed, so the error keeps it
  alongside the name of the function.
- **Q:** Why is `virtualAlloc` documented as needing `virtualFree` and not a C free?
  **A:** Pages reserved by `VirtualAlloc` are released only by `VirtualFree`, so the two calls are a
  pair.

## Referenced by

[[Std Os]]
