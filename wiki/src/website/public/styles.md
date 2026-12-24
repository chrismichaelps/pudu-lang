---
type: module
path: "@root/website/public/styles"
fidelity: Active
tags: [website, frontend, css]
aliases: [website public styles]
---
# Website Public Styles

The stylesheet sources of the site, one `.css` file per layer or page family. [[website Service Assets]] joins
the layers of each sheet in order, so a later file overrides an earlier one without repeating its selectors. No
file imports another.

The common sheet, `site.css`, joins `tokens`, `base`, `controls`, `frame`, `banner`, `finder`, `code`, `document`,
`docs`, `reference` and `library`. `tokens.css` holds the colours, spacing and the Inter and JetBrains Mono type
scale, and it is the only place a colour is written. `base.css` holds the element defaults and the `page-width`
measure that page sections share. `controls.css` holds `.tiled` and `.panel`: `.tiled` is the dark ground every
dark container stands on, with the panel artwork at its end, and `.panel` is the padded box that holds a section's
heading and actions. `library.css` draws the reference tree, whose rows are indented by 14 and 28 pixels from the
gutter.

The other sheets are one per page family: `home.css` (`home`, `try`), `packages.css` (the package layers),
`playground.css` (`workspace`, `playground`, `editor`), `download.css`, and `multiplatform.css`, which is a new
sheet of one layer for the multiplatform page. The finder layer is in the common sheet, so the dialog is styled on
every page.

## Invariants

- Every colour is a custom property defined in `tokens.css`.
- Motion rules respect `prefers-reduced-motion`, and the reduced rule set stops every animation.
- No file names a page address; selectors address structure and classes.
- The dark containers of every page use the `tiled` class, so one rule sets their ground.

## Grill Log

- **Q:** One stylesheet by hand? **A:** No. _Rationale:_ layers let a page family change without reading the
  whole sheet, and the join keeps one request per sheet. _Rejected:_ a single file of several thousand lines.
- **Q:** Import between layers? **A:** No. _Rationale:_ the join is the only ordering rule; an import would add a
  second one. _Rejected:_ `@import` chains.
- **Q:** Give the multiplatform page its own sheet? **A:** Yes. _Rationale:_ its hero, choices and program blocks
  are used nowhere else, so they load only where they are shown. _Rejected:_ adding them to the common sheet.

Resolved Grill Log: the stylesheet is a fixed ordered set of layers joined once per sheet and addressed by content.

## Referenced by

[[website Service Assets]] · [[website public fonts]] · [[website View Layout]] · [[website View Multiplatform]] · [[website Art Motif]] · [[src/website/_MOC|Website source]]
