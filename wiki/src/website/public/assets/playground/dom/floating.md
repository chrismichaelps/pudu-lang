---
type: module
path: "@root/website/public/assets/playground/dom/floating.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, dom]
aliases: [Playground Floating Panels]
---

# Playground Floating Panels

## Purpose and interface

- `createFloating(className, signal, role = "tooltip")`: adds a hidden panel to the document body. The panel is
  removed when the editor's abort signal fires.
- `placeFloating(node, x, below, above)`: shows a panel at the given horizontal position, below the anchor when
  it fits, otherwise ending at `above`, and keeps it inside the window with a fixed margin.
- `hideFloating(node)`: hides a panel without removing it.

## Algorithm

Placement first resets the panel to the origin so its size can be read, then computes the clamped position in window
coordinates and converts it to page coordinates by adding the scroll offsets.

## Negative Logic (Prohibited Paths)

- A panel is never removed by hiding it. Hiding keeps the node for the next show; removal happens only when the editor
  ends.

## Grill Log

- **Q:** Why is the panel placed at the origin before measuring? **A:** A panel left at a previous position can be
  larger than the room it would have, and its measured size would be wrong.
- **Q:** Why does a panel move above the anchor only when it fits there? **A:** A tooltip that would be cut off below
  the line moves above it, but only when the space above holds the whole panel.

## Referenced by

website/public/assets/playground/config/messages
