---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_surface.h"
fidelity: Active
domain: "[[iOS Host Adapter]]"
subsystem: "[[iOS Host Adapter]]"
tags: [module, ios, graphics, map]
aliases: [iOS Surface Header]
---

# iOS Surface Header

## Purpose and interface

Native iOS surfaces: GPU gradients, scroll container configuration, and map viewports.

The header includes the map, animation and UIKit frameworks of the platform, together with the node
and stream headers of the iOS host. It defines `pudu_rgba_color`, which unpacks a 32-bit RGBA value
with red in the high byte into a platform color. The Android counterpart, [[Android Host]], packs
colors the same way.

## Grill Log

- **Q:** Why unpack RGBA with red in the high byte? **A:** The program packs every color this way on both hosts, so one integer means the same color everywhere.

## Referenced by

[[iOS Host Adapter]]
