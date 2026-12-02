---
type: module
path: "@root/test-fixtures/stdlib/UsesMobileSpring.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, mobile, native, animation]
aliases: [UsesMobileSpring Fixture]
---

# UsesMobileSpring Fixture

Exercises [[Std Mobile Spring]] damped harmonic spring convergence, interruptible retargeting, fixed-point `milli`/`permille` clamping, and [[Std Mobile Stream]] `transform` (121) + `opacity` (122) binary encoding.

## Resolved Grill Log

- **Q:** What does this fixture prove? **A:** That `snappy`, `bouncy`, `gentle`, and `stiff` springs converge cleanly under 120 Hz sub-stepping, preserve velocity on mid-flight `retarget`, and produce exact 28-byte `TRANSFORM` and 12-byte `OPACITY` view-stream encodings.

## Referenced by

[[Std Mobile Spring]] · [[Std Mobile Stream]]
