---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_android_list.h"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, list, native]
aliases: [Android List Header]
---

# Android List Header

## Purpose and interface

Recycling lists and grids of the Android host. The platform owns the cells and the scrolling. Pudu
supplies a keyed window of row views that starts at item `first`. The cell showing item `i` hosts
window row `i - first`.

The host keeps each list's ordered rows, so placement instructions keep the meaning they have for
groups. The adapter asks for a row by position and reports the first visible index when the visible
range nears an edge of the window.

## Grill Log

- **Q:** Why does the window start at `first` rather than at zero? **A:** The program supplies only the rows that are loaded, and the offset tells each cell which of them it shows.

## Referenced by

[[Android Host]]
