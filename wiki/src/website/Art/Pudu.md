---
type: module
path: "@root/website/src/Art/Pudu.pudu"
fidelity: Active
tags: [website, art, mascot]
aliases: [website Art Pudu]
---
# Website Art Pudu

The pudu is an original figure drawn as inline SVG. It stands at the edge of the last story in the news section
of [[website View Home]], looks over that edge, and holds on with its hooves. The module exports one constant,
`MARKUP`, the whole drawing as one `svg` element.

The drawing is built from five constant parts, each a string of SVG markup, joined into `MARKUP`:

- **Body.** Two paths: the outline of the body, cut at y 150 by a clip path, and a lighter stripe down its
  middle. The clip path is named `pudu-edge`.
- **Foreleg.** A group of class `pudu-wave`: a stroke from the shoulder and a paw at its end, drawn raised.
- **Head.** A group of class `pudu-head` holding the antlers, the two ears, the face and the eyes. The ears
  sit in a group of class `pudu-ear`, the eyes in a group of class `pudu-eyes`.
- **Hooves.** Two hooves on the edge. The second carries class `pudu-hoof` and leaves the edge while the
  foreleg waves.

The drawing is 200 by 162 units. Its top-level `svg` has class `pudu` and `aria-hidden="true"`, so assistive
technology skips it and the story text beside it carries the meaning.

The styles in [[src/website/public/styles]] move the parts. In `home.css` the classes `pudu-body`, `pudu-head`,
`pudu-wave`, `pudu-hoof`, `pudu-eyes` and `pudu-ear` each run one keyframe rule on one 11-second clock,
`ease-in-out` and infinite. The body rises into place, the head tilts, the foreleg waves, the second hoof
lifts off the edge, the eyes blink and the ear turns. The figure is positioned over the news section and takes
no pointer.

The animation rules sit inside a `prefers-reduced-motion: no-preference` block. A reader who asks for less
motion sees the drawing as authored, standing still at the edge.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `MARKUP` | const | the whole drawing as one inline `svg` element |

## Invariants

- The parts are constants; no other module writes path data for the figure.
- The `svg` is hidden from assistive technology and takes no pointer.
- Every moving part carries its class name from the table above, and `home.css` addresses only those names.
- All parts share one 11-second duration, so their poses stay in step.

## Grill Log

- **Q:** Store the figure as a bitmap? **A:** No. _Rationale:_ an outline scales to every size it is shown
  at, can be animated part by part, and is written into the page once. _Rejected:_ a raster file per size.
- **Q:** Give each part its own clock? **A:** No. _Rationale:_ one duration keeps the rise, the wave and the
  blink in one sequence, so the figure reads as one motion. _Rejected:_ a duration per part.
- **Q:** Keep the figure still for readers who ask for less motion? **A:** Yes. _Rationale:_ the drawing as
  authored is already a complete picture; the motion only adds to it. _Rejected:_ hiding the figure.

Resolved Grill Log: the pudu is one constant inline drawing with named parts, moved by one 11-second clock
that is switched off for readers who ask for less motion.

## Referenced by

[[website View Home]] · [[website Art Mark]] · [[src/website/_MOC|Website source]]
