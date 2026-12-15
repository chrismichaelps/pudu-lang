---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduMoment.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, date, picker]
aliases: [Android Date Picker]
---

# Android Date Picker

## Purpose and interface

A date picker control for a Pudu app on Android. It selects a day, a time of day, or both, in the
device's time zone, chosen by `DAY` (0), `TIME` (1) or `DAY_AND_TIME` (2).

The control holds a moment as whole seconds since the epoch. When the person picks a new moment it
reports `DATED` (23) with the seconds split into a high word and a low word.

## Grill Log

- **Q:** Why split the seconds into two words? **A:** The moment is a 64-bit count of seconds, and the bridge carries 32-bit words, so the high and low halves travel separately.

## Referenced by

[[Android Host]]
