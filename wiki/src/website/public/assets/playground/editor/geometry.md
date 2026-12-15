---
type: module
path: "@root/website/public/assets/playground/editor/geometry.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, editor]
aliases: [Playground Geometry]
---

# Playground Geometry

## Purpose and interface

- `createGeometry(source)`: returns the character-cell geometry of the playground's text area with `cell`, `measure`,
  `pointOf`, `pointAt`, `screenPoint`, `offsetUnder`, and `reveal`.

The cell width is measured once from a probe of one hundred zero characters in the page's own font, and the cell height
and padding come from the computed style. Before the first measurement, fixed defaults are used. `reveal` scrolls the
text area only as far as needed to show an offset, keeping about two cells of margin.

## Algorithm

Positions are arithmetic on the cell: a line times the height plus the top padding, and a column times the width plus
the left padding. A point in the window is converted to a character by dividing by the cell and then by the text's
column layout. Columns are counted by `text/positions`, so a wide character occupies the cells its column count gives.

## Negative Logic (Prohibited Paths)

- No per-character measurement is taken during editing. A per-character read would force layout for every keystroke.

## Grill Log

- **Q:** Why measure one hundred characters rather than one? **A:** A single glyph's width is rounded by the browser; a
  long run divided by its length gives a width the text can be placed with.
- **Q:** Why is the monospaced assumption acceptable? **A:** The editor's font is monospaced by design, so a column is
  always the same width; that is what makes arithmetic positions exact.

## Referenced by

website/public/assets/playground/editor/editing · website/public/assets/playground/editor/view
