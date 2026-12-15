---
type: module
path: "@root/test-fixtures/stdlib/UsesUiGestureAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, ui, gesture, clipboard, desktop]
aliases: [Uses Ui Gesture All]
---

# Uses Ui Gesture All

## Purpose and interface

Executable fixture for [[Std Ui Gesture]], [[Std Ui Desktop]] pointer decoding, the slider control, and
[[Std Ui Clipboard]]. Its `main` returns
`gestures() * 1000000 + pointer() * 10000 + slider() * 100 + clipboard()`.

The gesture group feeds pointer phases with timestamps and checks the recognized sequence: a tap for a
down and up in place, a drag that starts after the slop distance and reports each move, a long press
after the hold time with no tap on release, a tick that fires the long press only once the hold time
has passed, and no event for a release far from the press without a drag. Phases without a prior down
are ignored, and a containment test checks a point inside and outside a rectangle.

The pointer group decodes a tab-separated signal text into pointer events and checks the count and two
of the decoded values. The slider group checks the reported name, a tap or drag mapping onto the range
with clamping at both ends, and that a long press leaves the value unchanged. The clipboard group checks
two error explanations, then reads and writes the system clipboard only when `PUDU_DESKTOP_DRIVE` is `1`.

## Grill Log

- **Q:** Why is the system clipboard touched only under an environment flag? **A:** The clipboard
  is shared with the person at the machine. A run writes only when it has been told it may, and it
  writes back the text it read first.
- **Q:** Why does a release without movement far from the press produce no event? **A:** The release
  is neither a tap, since the travel exceeds the slop, nor a drag, since the drag never started. The
  fixture asserts an empty result.

## Referenced by

[[Std Ui]] · [[Std Ui Gesture]] · [[Std Ui Desktop]]
