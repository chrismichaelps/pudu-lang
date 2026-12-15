---
type: module
path: "@root/test-fixtures/stdlib/UsesFloatMath.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, numeric]
aliases: [Uses Float Math]
---

# Uses Float Math

## Purpose and interface

Checks the floating-point math module: its named constants (pi, tau, e, ln2 and ln10, the square root of two and the machine epsilon) and the basic operators (absolute value, clamp, linear interpolation and sign copy) with their results.

## Grill Log

- **Q:** Which constants are checked? **A:** Pi, tau, e, ln2, ln10, sqrt2 and epsilon, each compared with the value the module returns.

## Referenced by

[[00-INDEX]]
