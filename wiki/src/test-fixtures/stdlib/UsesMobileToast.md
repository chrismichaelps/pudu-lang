---
type: module
path: "@root/test-fixtures/stdlib/UsesMobileToast.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, mobile, native, ui]
aliases: [UsesMobileToast Fixture]
---

# UsesMobileToast Fixture

Exercises [[Std Mobile Stream]] `toast` (128) binary encoding for tone, duration, and UTF-8 message payload.

## Resolved Grill Log

- **Q:** What does this fixture verify? **A:** Exact little-endian opcode 128 header, tone word, duration word, and length-prefixed UTF-8 payload framing.

## Referenced by

[[Std Mobile Stream]]
