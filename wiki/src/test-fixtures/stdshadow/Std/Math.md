---
type: module
path: "@root/test-fixtures/stdshadow/Std/Math.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, shadow]
aliases: [Std Math Shadow]
---

# Std Math Shadow

## Purpose and interface

Companion module for the shadowing fixture [[Shadows Std]]. It declares `Std.Math` with one exported
function, `min(left, right)`, which returns `left` regardless of its arguments.

The module is deliberately different from the standard `min` so that a run can show the program's own
tree was used. It is not a replacement for [[Std Math]] and is never intended for general use.

## Grill Log

- **Q:** Why give the shadowing module the same name as the standard one? **A:** Name resolution must be
  shown to prefer the program's own tree. A differently named module would prove nothing about shadowing.
- **Q:** Why return the left argument? **A:** The result differs from the true minimum for inputs where the
  right argument is smaller, so a run that used the standard definition would be visible.

## Referenced by

[[Shadows Std]] · [[Std Math]]
