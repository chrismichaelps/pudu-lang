---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C/Limits.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, limits]
aliases: [Std C Limits]
---

# Std C Limits

## Purpose and interface

The integer limits of the C library's `limits.h` as the running target defines them.

- `charBit()`, `scharMin()`, `scharMax()`, `ucharMax()`, `shrtMin()`, `shrtMax()`, `ushrtMax()`.
- `intMin()`, `intMax()`, `uintMax()`, `longMin()`, `longMax()`, `llongMin()`, `llongMax()`.

Each reads one entry of the native limits table, so the values follow the platform rather than
a fixed table.

## Grill Log

- **Q:** Why are the limits read from the native layer rather than written as constants?
  **A:** The limits of `long` and `int` differ between targets. Reading them from the platform keeps
  the answer correct wherever the program is built.

## Referenced by

[[Std C]]
