---
type: module
path: "@root/test-fixtures/stdlib/UsesMobileFocusScroll.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, mobile, native, ui]
aliases: [UsesMobileFocusScroll Fixture]
---

# UsesMobileFocusScroll Fixture

Exercises [[Std Mobile Stream]] `focus` (126) and `scrollTo` (127) binary encodings.

## Resolved Grill Log

- **Q:** What does this fixture verify? **A:** Exact 12-byte `FOCUS` and 16-byte `SCROLL_TO` little-endian encodings with boolean flag serialization.

## Referenced by

[[Std Mobile Stream]]
