---
type: module
path: "@root/website/public/assets/pudu/config/constants.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, pudu, constants]
aliases: [Pudu Mascot Constants]
---

# Pudu Mascot Constants

## Purpose and interface

Holds the tuning of the animated pudu mascot in one place: the drawing's view box and rest line, the pose offsets, the head and ear
angles, the edge clearance, the spot spacing, every move's duration, the grip point of a rise, and the timing ranges for the three
roaming behaviours (the home banner, its companions, and the missing-page pudu), the donation pudu, and the blink.

- Units: the view box is 200 by 150 drawing units; the banner's top edge crosses it at the rest line.
- `TIMING`, `ROAM`, `SHY`, `FAWNS`, `ASK`, `BLINK`: durations and ranges in milliseconds.
- `EASE`: the timing curves named for the moves that use them.
- `SELECTOR` and `REDUCED_MOTION`: the page hooks and the media query that turns motion down.

## Algorithm

Ranges are given as minimum and maximum pairs, and the moves draw one value from each. Shares (such as the spot spread and the
grip point) are fractions of the edge or of a rise.

## Negative Logic (Prohibited Paths)

- Motion values are not written inline in the moves; a changed timing is made here.

## Grill Log

- **Q:** Why are the blink and idle timings ranges rather than fixed values? **A:** A fixed interval reads as mechanical; a range keeps the
  pudu from blinking in a rhythm the reader can count.
- **Q:** Why are the companions' spots kept a gap apart? **A:** A herd gap keeps two pudus from drawing over each other on the edge.

## Referenced by

website/public/assets/pudu/modes/roam · website/public/assets/pudu/modes/shy
