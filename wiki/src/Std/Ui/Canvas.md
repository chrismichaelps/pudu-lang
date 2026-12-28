---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Ui/Canvas.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, ui, canvas, software-rendering]
aliases: [Std Ui Canvas]
---

# Std Ui Canvas

## Purpose and interface

A bounded, deterministic 2D software canvas written in Pudu. `Canvas` stores dimensions, an opaque
background, pixel and command budgets, and ordered rectangle commands. `render` produces an RGBA
`Surface`; `fillAll` admits a batch of rectangles of one color; `repaint` brings only damaged regions of an earlier surface up to date; `surfaceSize`,
`pixelAt`, and `rgbaBytes` validate its byte shape and inspect it without a device or window.

Public geometry is `Point`, `Size`, and `Rect`. `Color` uses four `UInt8` channels. `CanvasError`
distinguishes invalid dimensions, negative pixel or command budgets, a frame or display list
exceeding its budget, RGBA storage overflow, a non-opaque background, a rectangle or region with
negative extent, a malformed caller-constructed surface, or a surface whose size differs from the
canvas being repainted. Zero-area rectangles are accepted as no-ops.

## Governance and algorithm

Commands stay flat and execute in insertion order, matching a painter's model and allowing a future
backend to batch without walking a widget tree. Rectangle edges are half-open: the left/top pixel is
included and right/bottom is excluded. Clipping widens coordinates to `BigInt` before addition, then
clamps to the surface, so even `x + width` near the machine integer limit cannot overflow.

A surface produced by `render` is always opaque. An opaque fill replaces pixels. A translucent fill
uses integer source-over blending with round-to-nearest channel division; alpha zero changes nothing
and alpha 255 is identical to replacement. The byte order is RGBA, one pixel after another by rows.

Allocation is refused before machine-width narrowing when the BigInt `width * height` exceeds the
caller's pixel budget.
The defaults are 16,777,216 pixels (64 MiB of RGBA payload) and 65,536 commands. `canvasWithin`
changes the pixel bound; `canvasWithinLimits` makes both bounds explicit. Rendering revalidates the
exported record and every command, so direct record construction cannot bypass these refusals.

Rasterization works on bands and spans, never on individual pixels. Every command top and bottom is
a band edge, and rows between two consecutive edges are identical. Commands are swept by top edge;
the active list holds the commands covering the current band in display-list order, so painter
order is exact while commands above or below the band are not visited. Within a band a scanline is a
list of spans; a command finds the first span it reaches by halving, splits only the spans it
overlaps, blends into each once, and carries the spans before and after as slices of the persistent
array; adjacent spans of one color merge. Encoding a span's pixel reuses the last two colors, since
neighbouring spans differ and text alternates between ink and ground. The scanline's bytes are produced by doubling a four-byte pixel and the band
by doubling the scanline, so the pixel payload is made by whole-run copies.

**Covered commands are never composed.** When an opaque command covers the whole region being
rasterized, every command before it is dropped and its color becomes the ground every band starts
from. The rule holds for full renders and for each repaint region, so a damaged region inside an opaque
control composes only that control and what lies over it. Three hundred stacked fills followed by a
full-frame cover and one small fill render at 512×512 in 0.14 s instead of 4.38 s at -O2.

**Batched admission.** `fillAll(target, areas, color)` (since 0.1.6) gives the same canvas as one `fill`
per rectangle in array order. The canvas is validated once for the batch instead of once per rectangle,
so a paragraph of hundreds of rectangles is admitted without repeated whole-canvas checks. Zero-area
rectangles and alpha zero add nothing, and a negative extent in any rectangle refuses the whole batch
with the error `fill` gives for it. The budget is checked per command, so a batch that exceeds the
command budget is refused with `CommandBudgetExceeded`.

`repaint` is the damage path: each region is clipped and rasterized alone, and each of its rows
becomes a run holding the fresh bytes and the offset where they begin. The runs are ordered by that
offset and the earlier surface is copied once, however many regions changed. Regions that overlap
were rasterized from one display list, so the bytes they share are equal; a later run contributes
only the bytes that reach past what is already written. When the regions cover every changed pixel,
the result equals `render` byte for byte, which the fixture checks directly.

Four small regions on a 1280×800 surface repaint in 2.2 ms per call, against 8.4 ms when each region
was spliced into the surface in turn.

Measured at -O2 on the development host, a program rendering a 512×512 frame with a full-frame
fill and a translucent 128×128 fill runs in 0.10 s, indistinguishable from one that renders
nothing, and holds 96 MB resident. Writing each pixel into an immutable buffer took 4.35 s and
267 MB for the same frame, because every write rebuilt the whole buffer.

Many small commands are the harder case. A 400-character paragraph of 1,072 glyph rectangles at
800×200 drew and rendered in 3.22 s while each command rebuilt every span, 1.46 s with the span search,
and 1.40 s median (99 MB) with the pixel reuse. About a second of that is rendering, which remains
the rasterizer's next performance target.

## Referenced archive material

Apple's archived view-drawing guidance coalesces invalidated rectangles and draws only what
intersects them; `repaint` is that contract as a value: damage is data handed to the renderer, not a
flag set on a live object.

## Grill Log

- **Q:** Permit a transparent canvas background? **A:** Not in this slice. _Rationale:_ an opaque
  target gives source-over a fixed output representation and matches a presented desktop framebuffer.
  _Rejected:_ silently switching between straight and premultiplied alpha surfaces.
- **Q:** Panic on a negative rectangle? **A:** No. _Rationale:_ layout can derive rectangles from
  external dimensions; invalid extent is input, not an internal impossibility. _Rejected:_ partial
  drawing functions.
- **Q:** Clip with machine-width addition? **A:** No. _Rationale:_ clipping is where hostile extreme
  coordinates arrive, and overflow before the clamp defeats the clamp. _Rejected:_ `x + width` in
  `Int`.
- **Q:** Keep per-pixel blending as the translucent path? **A:** No. _Rationale:_ over an immutable
  buffer each write rebuilt the frame, and a span is one color, so blending once per span is exact.
  _Rejected:_ pixel-at-a-time writes, and a hidden runtime primitive to make them cheap.
- **Q:** Track damage inside the canvas? **A:** No. _Rationale:_ the layout layer knows which frames
  changed; the canvas takes regions explicitly so a caller can test the equality with `render`.
  _Rejected:_ implicit dirty flags on a canvas value.
- **Q:** Add a window API now? **A:** No. _Rationale:_ this module owns pixels, not a platform device,
  and the user prohibited foreign UI integration. _Rejected:_ a no-op or hidden foreign presenter.
- **Q (2026-12-25, #1370):** Splice each damaged region into the surface in turn? **A:** No. _Rationale:_
  every splice copies the whole surface, so four regions copy it four times. Collecting the rows of all
  regions as runs ordered by start offset copies it once, and overlapping regions stay exact because
  they share one display list and a later run gives only the bytes not yet written. _Rejected:_
  per-region splicing, and dropping overlapping regions before the copy.

- **Q (2026-12-25, #1371):** Admit a batch of rectangles through `fill` one at a time? **A:** No, add
  `fillAll`. _Rationale:_ each `fill` validates the whole canvas, so a text of hundreds of rectangles
  validates it hundreds of times. A batch validates once and keeps the display list identical to the
  sequence of fills. _Rejected:_ changing `fill` to defer validation, which would alter its contract.

Resolved Grill Log: the surface is bounded and opaque, geometry cannot overflow while clipping,
every fallible constructor/draw operation returns a typed error, and rendering is fully headless.
Repaint gathers every region's runs and copies the surface once, with overlapping regions resolved by
the bytes already written (#1370). Batches are admitted with `fillAll` (#1371).

## Referenced by

Depends on [[Std Buffer]], [[Std Bytes]], [[Std List]], `Std.Num.Integer`, and [[Std Option]].

Consumed by [[Uses Ui Canvas]] and [[Service Evaluation Spec]].

[[src/Std/_MOC]] · [[Native Application UI]] · [[2026-09-12-release-readiness-ui]]
