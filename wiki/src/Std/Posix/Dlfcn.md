---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Posix/Dlfcn.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, posix, dynamic-loading]
aliases: [Std Posix Dlfcn]
---

# Std Posix Dlfcn

## Purpose and interface

Dynamic library loading through POSIX `dlopen`, `dlsym` and `dlclose`.

- `type SharedLib = { handle: UInt64 }`.
- Flags: `rtldLazy`, `rtldNow`, `rtldLocal`, `rtldGlobal`.
- `dlopen(path, flags)`: an empty path inspects the main process.
- `dlsym(lib, symbol) -> Result[RawPtr, SysError]`, `dlclose(lib)`, `dlerror() -> Option[Str]`.

## Grill Log

- **Q:** Why does a failed `dlopen` or `dlsym` read the loader's message as its error text?
  **A:** The loader's own description of the failure is the useful part, so the error carries it, and
  falls back to a fixed phrase when the loader gives none.

## Referenced by

[[Std Posix]]
