---
type: module
path: "@root/test-fixtures/stdlib/UsesMobileBox.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, mobile, native, ui]
aliases: [UsesMobileBox Fixture]
---

# UsesMobileBox Fixture

Exercises [[Std Mobile Stream]] `box` (123) fixed-point binary encoding for card background, squircle corner radius, border width/color, horizontal/vertical padding, and elevation.

## Resolved Grill Log

- **Q:** What does this fixture verify? **A:** That `Stream.box` writes the exact 9-word (36-byte) little-endian instruction header and payload without mutating earlier bytes.

## Referenced by

[[Std Mobile Stream]]
