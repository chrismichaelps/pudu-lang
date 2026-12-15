---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduSurface.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, graphics, map]
aliases: [Android Surface]
---

# Android Surface

## Purpose and interface

Native surfaces for a Pudu app on Android. Three entry points configure a view directly:

- `gradient(view, sx, sy, ex, ey, startRgba, endRgba)` draws a linear gradient on the GPU from a
  start point to an end point, with colors in packed RGBA form.
- `scrollConfig(view, flags)` configures a scroll container from a bit set.
- `mapRegion(view, latMicro, lonMicro, latDeltaMicro, lonDeltaMicro, flags)` sets the visible region
  of a map view. Coordinates and spans are in millionths of a degree.

The map view is tagged with a fixed constant so that its region can be found again.

## Grill Log

- **Q:** Why are coordinates integers in millionths of a degree? **A:** The bridge passes integer words, so a position is carried as whole micro-degrees.
- **Q:** Why a fixed tag on the map view? **A:** A later region change must find the same view that the first call created.

## Referenced by

[[Android Host]]
