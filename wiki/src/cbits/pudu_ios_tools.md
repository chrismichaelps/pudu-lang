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

## Background task refusals

When the system does not accept a background task request, the handler answers with
`pudu_refuse`, using the task's tag and its identifier as the subject. The reason follows the
scheduler's error code: unavailable answers `unsupported`, not permitted answers `not allowed`,
and any other error answers `declined`. The task is not kept, so the program learns of the
refusal from the event rather than from a later run.

## Grill Log

- **Q:** Why pack the image options into one flags word? **A:** Three independent switches fit in
  one integer, so the request keeps a fixed argument count.
- **Q:** Why is the argument order documented in a comment? **A:** The stream is read in order, so
  the comment is the only record of the layout both sides must agree on.
- **Q:** Why answer a refused background task instead of dropping it? **A:** Resolved 2026-12-24. The program schedules work and waits for it; a schedule the system refuses would otherwise look like one that is still pending.

## Referenced by

[[iOS Host Adapter]]
