---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_android_values.h"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, values, native]
aliases: [Android Value Controls Header]
---

# Android Value Controls Header

## Purpose and interface

Declares the controls that hold a value: slider, stepper, segmented control, wheel, date picker,
page control and color well.

Values cross the stream as exact integers, as on iOS. A slider runs in step indexes, so its value
stays exact whatever its range. A stepper and a wheel are number pickers over step indexes and
option indexes. The listeners attached by the bridge report the stepped value, the index, the
moment or the color the person chose.

The header includes the event and JNI headers of the Android host.

## Grill Log

- **Q:** Why do value controls use step indexes rather than the value itself? **A:** An index is an exact integer for any range, so the reported value is exact whatever the range of the slider.
- **Q:** Why do values cross as integers? **A:** The stream carries integer words, and the same encoding is used on iOS.

## Referenced by

[[Android Host]]
