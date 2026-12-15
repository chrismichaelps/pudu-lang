---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C/String.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, string, memory]
aliases: [Std C String]
---

# Std C String

## Purpose and interface

Byte and C-string operations from `<string.h>` on native pointers.

- Memory: `memcpy`, `memmove`, `memset`, `memcmp`, `memchr` (answers `Option[RawPtr]`).
- Strings: `strlen`, `strcmp`, `strncmp`.

Each call returns the value the C function returns, so comparisons keep their sign convention.

## Grill Log

- **Q:** Why is `memchr` an `Option` while `memcmp` answers a plain integer?
  **A:** `memchr` returns a pointer that is null when nothing matched, so the null is turned into
  `None` at this boundary. `memcmp` returns an ordering integer with no absent case.

## Referenced by

[[Std C]]
