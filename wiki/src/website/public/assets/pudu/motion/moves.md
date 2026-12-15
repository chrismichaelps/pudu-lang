---
type: module
path: "@root/website/public/assets/pudu/motion/moves.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
tags: [website, motion, animation]
aliases: [Pudu Moves]
---

# Pudu Moves

## Purpose

The named moves the site's animated pudu performs: lifting, gripping the banner edge, nodding, looking,
blinking, twitching ears, sniffing, hopping, and showing a heart. Each move takes the pudu object and
returns a promise that settles when the move is done.

## Interface

```text
hold(pudu, offset)          set the body at an offset at once
grip / letGo(pudu)          hooves come up over the banner edge, or drop out of sight
rise(pudu, offset?, dur?)   rise above the resting pose, reaching the edge at full height
sink(pudu, offset?, dur?)   release the edge and sink out of sight by default
exclaim / heart / hop       marks, heart and small jump
nod / tilt / blink          head and eye motions
look(pudu, direction)      turn the face and head toward -1 (left) or 1 (right)
follow(pudu, direction)    ease toward a direction without queueing
flick / sniff / droop / perk / relaxEars / widen
```

## Algorithm

Offsets are given in drawing units. The body is one drawing tall, so `lift` converts an offset to a
percentage of the body height. Every move is built from the shared `play` and `to` helpers in the timing
module. `follow` cancels any earlier follow first, keeping the pose it reached, so a stream of pointer
moves stays one motion. `grip` is idempotent while the hooves are already gripping.

## Negative Logic (Prohibited Paths)

- No move reads layout or chooses a position on the stage; placement belongs to the place module.
- No move keeps a fill after it ends. Finished animations are committed and cancelled by `play`.
- No move starts itself; scheduling and visibility gating belong to the caller.

## Grill Log

- **Q:** Why does `follow` replace the previous follow instead of queueing behind it? **A:** Pointer
  moves arrive as a stream. Queued follows would lag behind the pointer, so each new follow cancels
  the last one and keeps the pose it had reached.
- **Q:** Why are offsets converted to percentages? **A:** The body is an element one drawing tall, so
  a percentage of its own height keeps the lift correct at any rendered size.

## Referenced by

website/_MOC · [[Pudu Timing]] · [[Pudu Visibility]]
