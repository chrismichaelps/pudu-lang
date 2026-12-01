---
type: module
path: "@root/test-fixtures/stdlib/UsesMobileLayout.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, mobile, native, ui]
aliases: [UsesMobileLayout Fixture]
---

# UsesMobileLayout Fixture

Exercises [[Std Mobile Stream]] `layout` (124) fixed-point binary encoding for width, height, stack spacing, alignment, distribution, and visibility.

## Resolved Grill Log

- **Q:** What does this fixture verify? **A:** That `Stream.layout` encodes the exact 8-word (32-byte) little-endian instruction header and payload with alignment/distribution/visibility codes.

## Referenced by

[[Std Mobile Stream]]
