---
type: module
path: "@root/test-fixtures/stdlib/UsesMobileCanvas.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, mobile, native, graphics]
aliases: [UsesMobileCanvas Fixture]
---

# UsesMobileCanvas Fixture

Exercises [[Std Mobile Canvas]] display-list builders (`clear`, `rect`, `roundedRect`, `circle`, `line`, `arc`) and [[Std Mobile Stream]] `draw` (125) binary encoding for `Stream.CANVAS` (kind 30).

## Resolved Grill Log

- **Q:** What does this fixture verify? **A:** Exact display-list word counts, opcode headers, and `Stream.draw` byte framing.

## Referenced by

[[Std Mobile Canvas]] · [[Std Mobile Stream]]
