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
`MARKUP`, the whole drawing as one `svg` element. The drawing is 280 by 168 units, with the edge at its foot.

The drawing is built from constant parts, each a string of SVG markup, joined into `MARKUP`:

- **Neck.** Three paths: the neck and its shadow, and a lighter stripe down its middle. The neck is not moved.
- **Arm.** A group of class `pudu-arm` holding the upper part of the foreleg from the shoulder. Nested inside it
  is a group of class `pudu-forearm`, which holds the forearm, and inside that a group of class `pudu-hoof`,
  which holds the hoof at the end. Each part bends from the one before it, so the forearm follows the upper
  part and the hoof follows the forearm.
- **Ears.** Two ears, each a group of class `pudu-ear` with a modifier `is-left` or `is-right`. Each ear is
  two paths, a darker outer shape and a lighter inner one, joined where it meets the head.
- **Antlers.** Two short strokes at the top of the head.
- **Skull.** The head in two tones, split down the middle as the logo's letters are, so each half takes a
  different shade of blue.
- **Face.** A group of class `pudu-face` holding the muzzle, the mouth, the nose and the eyes. The mouth is a
  group of class `pudu-mouth`, with a dark shape and a red tongue. The nose is a dark shape with a small
  highlight. The eyes are a group of class `pudu-eyes`, two dark ovals each with two white catch-lights.
- **Paws.** Two hooves on the edge, each with class `pudu-paw` and a modifier `is-left` or `is-right`.

The neck and the head sit in a group of class `pudu-head`, and the head and the arm sit in a group of class
`pudu-lean`, inside a group of class `pudu-body`. The top-level `svg` has class `pudu`, a `viewBox` of
`0 0 280 168`, and `aria-hidden="true"`, so assistive technology skips it and the story text beside it carries
the meaning.

The styles in [[src/website/public/styles]] move the parts. The classes `pudu-body`, `pudu-lean`, `pudu-head`,
`pudu-arm`, `pudu-forearm`, `pudu-hoof`, `pudu-ear`, `pudu-face`, `pudu-mouth`, `pudu-eyes` and `pudu-paw` each
run one keyframe rule on one nine-second clock. The figure is positioned over the news section and takes no
pointer.

The animation rules sit inside a `prefers-reduced-motion: no-preference` block. A reader who asks for less
motion sees the drawing as authored, waving at the edge without moving.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `MARKUP` | const | the whole drawing as one inline `svg` element |

## Invariants

- The parts are constants; no other module writes path data for the figure.
- The `svg` is hidden from assistive technology and takes no pointer.
- Every moving part carries its class name from the list above, and the stylesheet addresses only those names.
- Every part of the arm is nested in the part before it, so a move of one part carries the parts below it.
- All parts share one nine-second duration, so their poses stay in step.

## Grill Log

- **Q:** Store the figure as a bitmap? **A:** No. _Rationale:_ an outline scales to every size it is shown
  at, can be animated part by part, and is written into the page once. _Rejected:_ a raster file per size.
- **Q:** Give each part its own clock? **A:** No. _Rationale:_ one duration keeps the rise, the wave and the
  blink in one sequence, so the figure reads as one motion. _Rejected:_ a duration per part.
- **Q:** Keep the figure still for readers who ask for less motion? **A:** Yes. _Rationale:_ the drawing as
  authored is already a complete picture; the motion only adds to it. _Rejected:_ hiding the figure.

Resolved Grill Log: the pudu is one constant inline drawing with named, nested parts, moved by one nine-second
clock that is switched off for readers who ask for less motion.

## Referenced by

[[website View Home]] · [[website Art Mark]] · [[src/website/_MOC|Website source]]
