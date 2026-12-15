---
type: module
path: "@root/test-fixtures/stdlib/UsesRingBuffer.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Ring Buffer]
---

# Uses Ring Buffer

## Purpose and interface

Executable fixture for the UsesRingBuffer surface of the standard library.

Imports:

- `import Std.RingBuffer as RingBuffer`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** 1. Power-of-two capacity rounding and initial state

## Referenced by

[[Std RingBuffer]]
