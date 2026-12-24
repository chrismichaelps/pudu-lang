---
type: module
path: "@root/website/src/Art/Motif.pudu"
fidelity: Active
tags: [website, art, motif]
aliases: [website Art Motif]
---
# Website Art Motif

The patterns of tiles laid as the ground of a dark opening or a dark cover. A pattern is a name, a palette, rows of tiles,
and a `moves` flag. Each row is a line of codes separated by spaces. A code is one shape letter followed by one shade digit,
such as `s0` or `c3`. The code `--` leaves its place empty.

The shape letters are six outlines on one 100-unit tile: a square `s`, two half-rounded squares `h` and `a`, two quarter discs
`b` and `c`, and a square with its corner rounded `d`. The shade digits index a palette of six gradients, from the darkest at `0`
to the palest at `5`. A palette is one of four colour families: `Blue`, `Violet`, `Teal` and `Green`. A pattern names its palette.

Six patterns exist, in the order their files are written. `Field` is the wide ground of the home page's opening: Blue, and moving.
`Panel` is the narrower ground of a smaller opening: Blue, and still. The other four are the covers of the blog's categories, each
still and each in its own family: `News` (`news.svg`, Blue), `Releases` (`releases.svg`, Violet), `Multiplatform` (`multiplatform.svg`,
Teal) and `Ecosystem` (`ecosystem.svg`, Green). A cover's file name is its category's slug, which the blog's stylesheet names. The rows
and palettes of each pattern are constant tables keyed by `MotifKind`.

`svg` writes a pattern as one SVG file, with a gradient for each shade of its palette and a group for each tile. When `moves` is set,
the file carries a wave: each tile dims and shrinks a little as the wave passes. One wave takes `WAVE_MILLIS`, 9000 ms, and reaches each
next diagonal of tiles `STEP_MILLIS`, 600 ms, later. Each tile starts part way through the wave, so every tile is already moving when the
drawing opens. The animation is written inside a `prefers-reduced-motion: no-preference` rule, so a reader who asks for less motion sees
the drawing still.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `MotifKind` | closed kind | `Field`, `Panel`, `News`, `Releases`, `Multiplatform` or `Ecosystem` |
| `Motif` | record | a pattern's file name, palette, rows and `moves` flag |
| `KINDS` | const | every kind, in the order the files are written |
| `WAVE_MILLIS` | const | the length of one wave, in milliseconds |
| `STEP_MILLIS` | const | the delay between diagonals, in milliseconds |
| `motifOf` | function | the pattern of a kind |
| `svg` | function | the SVG text of a pattern |

## Invariants

- Every code is a shape letter from the shape table and a shade digit from the palette; any other code draws nothing.
- Every row of a pattern has the same number of codes, which sets the width of the drawing.
- Only a pattern with `moves` set carries the wave; `Field` is the only pattern that moves.
- A blog cover's file name equals its category's slug.
- A pattern holds no text and no script.

## Grill Log

- **Q:** Draw the logo's mark repeated along a trail? **A:** No. _Rationale:_ a tile pattern reads as a ground and keeps the mark for the places it names. _Rejected:_ copies of the mark.
- **Q:** Animate every pattern? **A:** Only `Field`. _Rationale:_ the wide opening is where a moving ground holds a reader's eye; the narrow panel and the covers stay still so their text is steady. _Rejected:_ a wave on all of them.
- **Q:** Animate for a reader who asks for less motion? **A:** No. _Rationale:_ the reduced-motion rule keeps the drawing still for that reader. _Rejected:_ a script that stops the wave.
- **Q:** Give each blog category its own pattern? **A:** Yes. _Rationale:_ a reader tells the categories apart from the cover before reading the words, and each family's colour carries over to its category page. _Rejected:_ one cover pattern for every category.

Resolved Grill Log: static tile patterns written at compile time from constant tables, one palette family for each; the wide opening carries a wave timed by two constants and held still under reduced motion.

## Referenced by

[[website Art Mark]] · [[website AssetBuild]] · [[website View Home]] · [[website View Layout]] · [[website View Blog]] · [[website View Posts]] · [[website public styles]] · [[src/website/_MOC|Website source]]
