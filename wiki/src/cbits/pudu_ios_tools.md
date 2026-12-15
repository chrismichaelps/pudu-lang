---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_tools.h"
fidelity: Active
domain: "[[iOS Host Adapter]]"
subsystem: "[[iOS Host Adapter]]"
tags: [module, ios, tools, image, location]
aliases: [iOS Tools Header]
---

# iOS Tools Header

## Purpose and interface

Native iOS tools: image manipulation, video thumbnails, compass heading and geocoding, background
task scheduling, settings intents, and rich clipboard access.

Each tool is a static handler that reads its arguments from the stream. The image edit handler
reads, in order: a reported flag, width, height, rotation in degrees, a flags word, quality and a
path. The flags word is read bit by bit: bit 0 flips horizontally, bit 1 flips vertically, and bit
2 selects PNG output.

The Android counterpart is [[Android Host]], which provides the same tools with the same argument
order where the two platforms share a capability.

## Grill Log

- **Q:** Why pack the image options into one flags word? **A:** Three independent switches fit in
  one integer, so the request keeps a fixed argument count.
- **Q:** Why is the argument order documented in a comment? **A:** The stream is read in order, so
  the comment is the only record of the layout both sides must agree on.

## Referenced by

[[iOS Host Adapter]]
