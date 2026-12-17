---
type: module
path: "@root/test-fixtures/stdlib/UsesMobileInput.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Mobile Input]
---

# Uses Mobile Input

## Purpose and interface

Executable fixture for the UsesMobileInput surface of the standard library.

Imports:

- `import Std.ByteOrder {readU32LE}`
- `import Std.Mobile.Events as Events`
- `import Std.Mobile.Input as Input`
- `import Std.Mobile.View as View`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** The words at `offset` onward, read as little-endian 32-bit values.

## Referenced by

[[Std ByteOrder]] · [[Std Mobile Events]] · [[Std Mobile Input]] · [[Std Mobile View]]
