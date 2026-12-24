---
type: module
path: "@root/website/src/Art/Mark.pudu"
fidelity: Active
tags: [website, art, logo]
aliases: [website Art Mark]
---
# Website Art Mark

The logo's short mark: a P in two pieces, the bowl across the top and the stem beneath it, on one ground of
392 by 414 units. The module exports one constant, `MARKUP`, the inline SVG of the mark.

The bowl is drawn in the current text colour. The stem is drawn in the same colour at 72 percent opacity, so
a line of ground shows between the two pieces. The SVG is hidden from assistive technology, since the text
beside it names the site.

The community panel of [[website View Home]] and the hero of [[website View Community]] place `MARKUP`. No other page draws the mark.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `MARKUP` | const | the inline SVG of the mark |

## Invariants

- The two outlines are the logo's geometry; no other module writes path data for the mark.
- The mark has no text and no colour of its own; it takes the colour of the text around it.

## Grill Log

- **Q:** Store the mark as a bitmap? **A:** No. _Rationale:_ an outline scales to every size it is shown
  at and is written into the page once. _Rejected:_ a raster file per size.
- **Q:** Draw the mark in a fixed colour? **A:** No. _Rationale:_ the caller's text colour keeps it legible on
  both the dark and the light ground. _Rejected:_ a fixed fill.

Resolved Grill Log: the mark is two constant outlines, written once as inline SVG in the current text colour.

## Referenced by

[[website View Home]] · [[website Art Motif]] · [[src/website/_MOC|Website source]]
