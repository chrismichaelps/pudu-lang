---
type: module
path: "@root/test-fixtures/integration/UsesRaylib.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, integration, foreign, ffi]
aliases: [Uses Raylib]
grammar: "[[grammar/pudu]]"
---

# Uses Raylib

## Purpose and interface

Integration check that loads a Raylib shared library at version `6` through a `foreign` block and
calls it without a display. The block declares an opaque `Allocation` type, a scalar function
`getRandomValue`, and an owned allocation `memAlloc` released by `memFree`. `main` allocates 64 bytes,
calls `getRandomValue(7, 7)`, frees the allocation, and returns `0` when the value is `7`.

## Grill Log

- **Q:** Why do the random bounds both equal `7`? **A:** The module comment states equal bounds make
  the scalar result deterministic, so the check can assert an exact value.

## Referenced by

[[Testing]]
