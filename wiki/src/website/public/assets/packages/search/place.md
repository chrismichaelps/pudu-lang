---
type: module
path: "@root/website/public/assets/packages/search/place.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, packages, search]
aliases: [Package Search Placement]
---

# Package Search Placement

## Purpose and interface

- `placeBelow(panel, anchor, { width, align })`: pins a fixed panel under an anchor element inside the viewport.
  `width` is the preferred width; without it the panel takes the anchor's width. `align` is `"left"` or `"right"`
  and selects which edge of the anchor the panel lines up with.

## Algorithm

The panel width is capped at the viewport less a fixed margin. The horizontal position is clamped so the panel
stays inside the margin on both sides. The panel sits a fixed gap below the anchor, and its maximum height is the
space left below that point, never less than a minimum height.

## Negative Logic (Prohibited Paths)

- The panel is never positioned relative to its own parent. It is fixed, because page banners clip overflow.

## Grill Log

- **Q:** Why a fixed panel rather than an absolutely positioned one? **A:** The page's banners clip overflow, so
  a panel inside them would be cut off; a fixed panel is not clipped by its ancestors.
- **Q:** Why a minimum height? **A:** A panel squeezed to a few pixels on a short viewport would hide every
  suggestion; the minimum keeps at least a readable part visible.

## Referenced by

website/public/assets/packages/search/box
