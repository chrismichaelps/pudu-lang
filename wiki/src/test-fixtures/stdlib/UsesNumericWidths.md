---
type: module
path: "@root/test-fixtures/stdlib/UsesNumericWidths.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Numeric Widths]
---

# Uses Numeric Widths

## Purpose and interface

A drawn number keeps the type its bound was written in. A caller working in `UInt8` never leaves `UInt8` to ask for one.

Imports:

- `import Std.Random as R`
- `import Std.Text.Parse as P`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A drawn number keeps the type its bound was written in. A caller working in `UInt8` never leaves `UInt8` to ask for one.

## Referenced by

[[Std Random]] · [[Std Text Parse]]
