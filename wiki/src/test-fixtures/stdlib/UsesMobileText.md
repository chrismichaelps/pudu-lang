---
type: module
path: "@root/test-fixtures/stdlib/UsesMobileText.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, mobile, native, ui]
aliases: [UsesMobileText Fixture]
---

# UsesMobileText Fixture

Exercises the [[Std Mobile Text]] `Flowing` wrapper and the [[Std Mobile View]] `Covered` wrapper through the TEXT_FLOW (211) and SCROLL_COVER (212) encodings of [[Std Mobile Stream]], and the `showBorders` decoding of [[Std Mobile Essentials]].

The program returns 9 when every check holds. Each check adds one to a count:

1. A heading writes TEXT_FLOW with six words: 211, 2 lines, `End` (3), `Strict` (3), `Phrases` (1).
2. Body text writes TEXT_FLOW with 211 and five zeros: no limit, `Clipped`, `Automatic`, `Characters`.
3. Every cut, strictness and break kind maps through its table to its own code: 0 to 3, 0 to 3 and 0 to 1.
4. An unchanged flow writes nothing on update.
5. A changed line limit writes one 24-byte TEXT_FLOW.
6. Dropping the `Flowing` wrapper rebuilds the label as a fresh node, so the old limit is not left behind.
7. An unchanged covered list writes nothing on update.
8. A grown cover writes one 12-byte SCROLL_COVER with the new milli-points.
9. Flag bit 8 decodes to `showBorders` without changing `screenReader`, and a flag word without bit 8 answers false.

## Resolved Grill Log

- **Q:** What does this fixture verify? **A:** The nine encodings and diffs above, through the stream the reconciler writes. It returns 9 when all hold.

## Referenced by

[[Std Mobile Text]] · [[Std Mobile View]] · [[Std Mobile Essentials]]
