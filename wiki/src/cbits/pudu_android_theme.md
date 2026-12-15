---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_android_theme.h"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, theme, native]
aliases: [Android Theme Header]
---

# Android Theme Header

## Purpose and interface

Semantic color roles, the appearance override and text styles of the Android host. The roles are
surface, ink, accent, on-accent, muted, danger and separator, numbered 0 to 6, with a count of 7.

Each role holds a light color and a dark color. The shown color is chosen by the appearance the
program asked for. If the program asked for none, the system's night mode decides. Every painted
node is repainted when that choice changes.

Text sizes are given in scaled pixels, so the system font scale applies to them.

## Grill Log

- **Q:** Why does each role hold two colors? **A:** One role name serves both appearances, so a
  program refers to a role and the host picks the color.
- **Q:** Why are text sizes in scaled pixels? **A:** The user's font scale setting then applies to
  every text the program draws.

## Referenced by

[[Android Host]]
