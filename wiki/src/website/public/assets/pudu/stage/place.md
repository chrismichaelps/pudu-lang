---
type: module
path: "@root/website/public/assets/pudu/stage/place.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
tags: [website, stage, placement]
aliases: [Pudu Place]
---

# Pudu Place

## Purpose

Where along the banner edge a pudu may stand, and how a herd is laid out, spotted, and kept on the edge
when the stage narrows.

## Interface

```text
range(pudu)                          { low, high } horizontal limits in pixels
roomAt(pudu, x)                      gap left to the nearest herd member at x, negative on overlap
spot(pudu, avoid?)                   a clear spot, away from avoid when possible
layOut(herd)                         spread a herd along the edge at even steps
spotAt(pudu, share)                  the point at a share (0 to 1) along the edge
farthestFrom(pudu, clientX)          a spot at the far end from a page x coordinate
place(pudu, x)                       move the pudu to x at once
keepInside(pudu)                     pull the pudu back onto the edge
centre(pudu)                         the pudu's centre in page coordinates
```

## Algorithm

`spot` tries `SPOT_TRIES` random positions and keeps the first that has room and lies at least
`SPOT_SPREAD` of the edge from `avoid`. When random sampling finds none, it scans the edge in
`SCAN_STEP` pixel steps, prefers a clear point away from `avoid`, then any clear point. With no clear
point at all it returns `avoid`, or the low edge when there is no `avoid`. `layOut` places the large pudu
at a random slot among the herd and spaces the rest evenly between the edges.

## Negative Logic (Prohibited Paths)

- `place` must be called only while the pudu is hidden; it moves the element without an animation.
- No animation timing. Moves and waits belong to the moves and timing modules.
- No herd members are created or removed here.

## Grill Log

- **Q:** Why scan the edge after random sampling fails? **A:** A narrow clear gap can be missed by random
  tries. The scan finds any gap that exists, so a pudu is placed whenever the edge has room for one.
- **Q:** What keeps two pudus from overlapping on a crowded edge? **A:** A spot is only accepted when
  `roomAt` is non-negative, so the function never returns a point that would overlap another pudu.

## Referenced by

website/_MOC · [[Pudu Herd]] · [[Pudu Visibility]]
