---
type: module
path: "@root/website/public/assets/playground/features/splitter.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, features]
aliases: [Playground Splitter]
---

# Playground Splitter

## Purpose and interface

- `bindSplitter({ panes, before, onResize })`: makes the handle between the editor and the output a separator. It is dragged
  with the pointer or moved with the left and right arrow keys. The split is remembered in the browser.

The split is a percentage held in the pane container's custom property. It is kept between the minimum and maximum of the
split limits; the fallback is used when nothing is stored. Each change calls `onResize`.

## Algorithm

Dragging captures the pointer and sets the split from the pointer's position in the panes. The value is written to storage
only when the drag ends or a key moves it, so a drag writes once rather than on every movement. The stored value is read at
bind time.

## Negative Logic (Prohibited Paths)

- The split is never set outside the minimum and maximum, whether by drag or key.
- A drag does not write storage until it ends.

## Grill Log

- **Q:** Why write storage only at the end of a drag? **A:** A drag produces many pointer movements; writing each one would
  do work that the final value replaces.
- **Q:** Why are the bounds 25 and 80 percent? **A:** They keep both the editor and the output visible at all times; see the
  split constants.

## Referenced by

website/public/assets/playground/config/constants · website/public/assets/playground/dom/nodes
