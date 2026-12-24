---
type: module
path: "@root/website/src/Art/Puda.pudu"
fidelity: Active
tags: [website, art, puda]
aliases: [website Art Puda]
---
# Website Art Puda

The PUDA mark and the drawing behind the PUDA panel. The module exports two values.

`MARK` is the inline SVG of the PUDA mark: a rounded bowl in green over a stem cut into three bars in pale green,
on a ground of 392 by 414 units. It is hidden from assistive technology, since the text beside it names PUDA. It
is a separate mark from the Pudu logo in [[website Art Mark]].

`beams` returns the drawing as a standalone SVG file, `art/puda.svg`, which [[website Service Assets]] serves. The
drawing is a grid of 72 columns and 24 rows of cells. A cell's light is a cosine of its distance along the grid,
raised to the third power, so the beams crowd towards the right edge, away from the text of the panel. Each row
slants by `SLANT` cells, so the beams lean. Each cell's light maps to one of five shades from navy to green, or to
the ground. Each shade is one path, and cells that are next to each other in a row are merged into one rectangle,
so the file holds one outline for each run of cells rather than a picture.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `MARK` | const | the inline SVG of the PUDA mark |
| `beams` | function | the SVG file of the cell drawing behind the panel |

## Invariants

- The drawing holds only paths and fills; it carries no text, no script and no raster image.
- Each shade is drawn once, as one path, so the file grows with the number of runs.
- The ground is the panel's own colour, so a cell that is not lit leaves no mark.

## Grill Log

- **Q:** Serve a large picture for the banner? **A:** No. The banner is drawn as a small SVG of cells. The file is text, it scales to the panel at any width, and the page needs no image request.
- **Q:** Why merge the cells of a row into one outline? **A:** One outline for each run keeps the file small. One outline per cell would make the file grow with the grid's area.
- **Q:** Why the cubic distance? **A:** It crowds the beams towards the right edge, where the panel has no text, so the lettering stays on a steady ground.

Resolved Grill Log: the mark is inline text, and the banner is computed cells whose file size follows the number of runs, not the number of pixels.

## Referenced by

[[website View Puda]] · [[website Service Assets]] · [[website Art Mark]] · [[website public styles]] · [[src/website/_MOC|Website source]]
