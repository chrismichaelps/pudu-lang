---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Ui/Text.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, ui, text, glyphs]
aliases: [Std Ui Text]
---

# Std Ui Text

## Purpose and interface

Text for application screens with no font file and no foreign rasterizer. `face` makes a `Face` at a
whole-number scale from 1 to 64; `metrics` gives its advance, ascent, and line height in pixels;
`hasGlyph` says whether a character has its own glyph; the exported constants `GLYPHS` (one
`UInt64` per printable ASCII character from space, seven rows of five columns, top row and leftmost
column in the highest bits) and `MISSING_GLYPH` let other renderers, draw the
same face without a second copy of it; `measure` sizes text with newlines, taking the widest line and the line count from a split at newlines; `wrapped`
breaks text into lines no wider than a width; and `draw` adds the text to a [[Std Ui Canvas]] as fill
commands. `TextError` distinguishes an invalid scale, a negative width, text beyond the character
bound, and a drawing refusal carried from the canvas.

## Governance and algorithm

**An original face in a constant table.** Every printable ASCII glyph from space to tilde was drawn
for Pudu on a five-column, seven-row grid and is packed into one `UInt64` per glyph, top row and left
column in the highest bits, in a module constant indexed by character code. Any other character draws
a hollow box, so missing coverage is visible rather than silent. No glyph shapes, metrics, or data
come from another font.

**Design units scaled by whole numbers.** A glyph is five units wide with one unit of space after it,
and lines are nine units apart: seven for the glyph and two of leading. Scaling by an integer keeps
every edge on a pixel boundary, so text shares the exactness of every other canvas command. Measured
width omits the space after a line's last glyph.

**Wrapping is greedy and always progresses.** Newlines always break. Words separated by spaces are
placed while they fit; the space at a break is dropped; a word wider than the line breaks between
characters; and at least one character is placed per line, so even a zero width terminates.

**Drawing emits the fewest rectangles a bitmap allows.** Lit columns in a row join into a run, and a
run whose exact extent repeats in the rows below extends downward into one taller rectangle, so a
stem is one command rather than seven. The letter "I" is three rectangles. Fewer commands mean fewer
band edges and spans in the canvas rasterizer.

**Glyph rectangles come from a constant table.** `GLYPH_BLOCKS` holds the rectangles of each printable
ASCII glyph, indexed by character code, and `MISSING_BLOCKS` (index 95) is the hollow box. Each entry
packs one rectangle as four hexadecimal digits: column, row, width, and height in glyph units. A draw
reads these entries rather than decoding a bitmap column by column, so the bitmap is never read at run
time.

**A text's rectangles are admitted together.** `draw` collects the rectangles of every glyph in the
text and passes them to `Canvas.fillAll` once, in reading order. The display list is the one that a
`fill` per rectangle would produce; the canvas checks its budget and validity once for the batch.

**Drawing can be cut to a window.** `drawWithin` draws as `draw` does with every glyph rectangle
intersected with a window first; rectangles wholly outside it add no command, so text scrolled out of
view costs nothing to render. A line wholly outside the window is skipped before its glyphs are visited,
and within a visited line each glyph cell wholly outside the window is skipped before its rectangles are
read.

**Bounded input.** Each call admits at most 1,048,576 characters; the canvas command budget bounds
what a draw may add, and exceeding it is reported with the canvas's own error.

## Measured

At -O2 on the development host, 40 repetitions of "Pudu text " (400 characters) at scale 2, wrapped to
780 pixels as seven lines, become 1,072 rectangles. Measuring, wrapping, and drawing take 0.36 s
including process startup; rendering the 800×200 canvas brings the total to 1.40 s median, 99 MB
resident. Rendering many small rectangles is the rasterizer's remaining hot path and the next
performance item; it is not an interactive frame budget yet.

At -O2 on the development host, version 0.1.5, drawing 116 characters took 27 ms because every glyph
bitmap was decoded on each draw and each rectangle was admitted by its own `fill`. With the glyph table
and one `Canvas.fillAll` per text it takes 4 ms, and the display list is unchanged (#1371).

## Referenced archive material

The archived Core Text overview describes lines built from runs of consistently styled glyphs placed
by ascent, leading, and advances. This module keeps that vocabulary as plain values—advance, ascent,
line height—at bitmap scale, and leaves shaping, bidirectional runs, and outline fonts to later slices
that must meet the same exact-pixel fixtures.

## Grill Log

- **Q:** Parse TrueType files first? **A:** Not in this slice. _Rationale:_ an outline rasterizer and
  font parser are large and bring font licensing into the standard library; screens need legible
  labels now. _Rejected:_ bundling a third-party font. Revisit with an outline-coverage renderer.
- **Q:** Emit one rectangle per lit pixel? **A:** No. _Rationale:_ it multiplies commands and band
  edges. _Rejected:_ per-pixel commands; runs extend across rows.
- **Q:** Skip characters without glyphs? **A:** No. _Rationale:_ silently dropped text hides data loss.
  _Rejected:_ blank output; a hollow box is drawn.
- **Q:** Allow fractional scale? **A:** No. _Rationale:_ fractional edges need coverage blending and
  would break exact-pixel equality with the layout grid. _Rejected:_ floating scale in this face.

- **Q (2026-12-25, #1371):** Decode each glyph bitmap on every draw? **A:** No. _Rationale:_ a glyph's
  rectangles never change, so they are fixed data read by index from `GLYPH_BLOCKS`. _Rejected:_ caching
  decoded glyphs at run time, which needs mutable state in a module constant.
- **Q (2026-12-25, #1371):** Admit each glyph rectangle with its own `fill`? **A:** No. _Rationale:_ each
  `fill` checks the whole canvas, so a text of hundreds of rectangles checks it hundreds of times.
  _Rejected:_ a text-only admission path inside this module, which would duplicate the canvas check.
- **Q (2026-12-25, #1371):** Discard text outside the window only after its rectangles are built? **A:**
  No. _Rationale:_ skipping by line and by glyph cell means the bitmap is not read for text that cannot
  show. _Rejected:_ filtering the finished rectangle list.

Resolved Grill Log: an original bitmap face with integer metrics, progressive wrapping, glyph rectangles
from a constant table, a text's rectangles admitted together with one batch, visible missing glyphs, and
bounded input (#1371).

## Referenced by

Depends on [[Std Ui Canvas]] and [[Std Option]].

Consumed by [[Uses Ui Text]] and [[Service Evaluation Spec]].

[[src/Std/_MOC]] · [[Native Application UI]] · [[2026-09-12-release-readiness-ui]]
