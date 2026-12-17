---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduWell.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, color, control]
aliases: [Android Color Well]
---

# Android Color Well

## Purpose and interface

A color well for a Pudu app on Android. It draws a swatch of the held color. Tapping the swatch
offers a palette, built from the fixed `PALETTE` array. The person's pick reports `COLORED` (22)
with the color packed as RGBA, with red in the high byte, as the iOS well reports it.

## Grill Log

- **Q:** Why pack the color as RGBA with red in the high byte? **A:** The iOS well reports the same layout, so the value is identical on both hosts.

## Referenced by

[[Android Host]]
