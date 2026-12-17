---
type: module
path: "@root/website/public/assets/playground/editor/view.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, editor]
aliases: [Playground Editor View]
---

# Playground Editor View

## Purpose and interface

- `createView({ source, highlight, gutter, code, geometry, status })`: returns `paint`, `schedulePaint`, `follow`,
  `showProblems`, and `redraw`.

The view draws around the text area: a painted, coloured copy of the program beneath it, the line numbers in the gutter,
a highlight on the current line, and a mark under each problem's range. Problem lines are shaded in the gutter, and an
error takes precedence over a warning on the same line.

## Algorithm

Painting is scheduled to the next animation frame and happens only when the text changed; the coloured copy and the line
count are rebuilt then. A line-number rebuild happens only when the count changes. Scrolling is followed by moving the
painted copy, the marks, and the gutter by the text area's offset, so none of them scrolls on its own. Problem marks
measure their columns with the same column rules as the cell geometry, and a mark spanning no text is given a width of
one cell. Each problem is reported to the status line as a count of errors and warnings.

## Negative Logic (Prohibited Paths)

- Layers are moved rather than scrolled, so they cannot stop short of the text area.
- A stale set of problems (from before the last change) is marked as stale rather than removed, so the reader still sees
  where the problems were.

## Grill Log

- **Q:** Why are the layers translated rather than scrolled? **A:** A scrolled layer can lag or stop short of the text
  area; a translated one follows the same offset exactly.
- **Q:** Why is a problem's mark drawn even when the text has since changed? **A:** The `fresh` flag shows the marks as
  stale; removing them until the next analysis would hide the position a reader is still looking at.

## Referenced by

website/public/assets/playground/editor/geometry · website/public/assets/playground/features/status
