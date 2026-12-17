---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C/Stdckdint.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, arithmetic, overflow]
aliases: [Std C Stdckdint]
---

# Std C Stdckdint

## Purpose and interface

Checked signed 64-bit arithmetic in the style of C23 `<stdckdint.h>`.

- `type CheckedInt = { value: Int, overflowed: Bool }`.
- `ckdAdd(a, b)`, `ckdSub(a, b)`, `ckdMul(a, b)`.

The result is always returned: `value` holds the wrapped result and `overflowed` reports whether
the exact result fell outside `Int`.

## Grill Log

- **Q:** Why does the function answer a flag next to the value instead of refusing on overflow?
  **A:** This follows the C23 contract, where the wrapped value is still stored and the flag says
  whether it is exact. A caller that needs to refuse checks the flag.

## Referenced by

[[Std C]]
