---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduGestures.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, gestures, touch]
aliases: [Android Gestures]
---

# Android Gestures

## Purpose and interface

Gesture recognition for a Pudu control on Android. A `PuduGestures` object is attached to a view
with `attach(view, tag, mask)`, where the mask selects the gestures to recognize. Each recognized
gesture is reported as the event `GESTURED` (9) with the control's tag, the gesture's bit as the
detail, and its phase and values as words.

Gesture bits: press 1, pan 2, pinch 4, rotation 8, swipe 16, touch 32, double tap 64, hover 128.
Phases: began 1, changed 2, ended 3, cancelled 4.

Units match the iOS host: points for movement, thousandths for scale, and thousandths of a radian
for rotation. A fling's dominant axis gives its direction: 1 left, 2 right, 3 up, 4 down.

`hitSlop` enlarges a control's touch target inside its parent by the given distances in density
pixels.

## Grill Log

- **Q:** Why report scale in thousandths and not as a floating value? **A:** The unit matches the iOS host, and an integer word crosses the bridge without a float conversion.
- **Q:** What happens to gestures a control already had? **A:** `attach` replaces them with the set selected by the mask.

## Referenced by

[[Android Host]]
