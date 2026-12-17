---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/C/Math.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, c, math]
aliases: [Std C Math]
---

# Std C Math

## Purpose and interface

Floating-point functions from the C math library, each a direct call through the native layer.

- Arithmetic: `fma(a, b, c)` (single rounding), `hypot`, `cbrt`, `scalbn`, `copysign`, `nextafter`.
- Special functions: `erf`, `erfc`, `tgamma`, `lgamma`.
- Classification: `isNan`, `isInf`, `isFinite`.

## Grill Log

- **Q:** Why does `fma` round once?
  **A:** The fused form computes the product and sum before a single rounding, which is what
  `fma` specifies, so the result differs from separate multiply and add.
- **Q:** Why are the classification functions compared against zero?
  **A:** The native layer returns an integer truth value, and each function converts it to a Bool
  at this boundary.

## Referenced by

[[Std C]]
