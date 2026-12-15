---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduList.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, list, grid]
aliases: [Android List]
---

# Android List

## Purpose and interface

A recycling list or grid for a Pudu app on Android. The platform owns the cells and the scrolling.
`make(node)` creates the grid, and `shape(grid, total, first, rows, columns)` sets the item count,
the first loaded index, and the row and column layout.

Each cell shows its row when the loaded window reaches its position and stays empty otherwise.
When the visible range comes within a quarter window of an edge the window does not already touch,
the first visible index is reported with `REACHED` (8). This matches the iOS host. The margin is
capped at what the window holds beyond the visible span.

## Grill Log

- **Q:** Why report the first visible index rather than the last? **A:** The host answers for a
  window of rows around a position, so the first visible index tells it which window to load next.
- **Q:** Why a quarter of the window as the trigger? **A:** It gives the host time to load rows
  before the person reaches the edge; the same threshold is used on iOS.

## Referenced by

[[Android Host]]
