---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Font.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, font, unstable]
aliases: [Std Mobile Font]
---

# Std Mobile Font

## Purpose and interface

Runtime registration of a font file. Marked `@unstable("mobile")`.

- `load(reported, family, path) -> Bytes`: registers a bundled or local `.ttf` or `.otf` file under
  `family`.

The result arrives as `View.FontLoaded(reported, ok, family)`.

## Grill Log

- **Q:** Why is the family name passed in rather than read from the font file?
  **A:** The caller names the family it will select in styles, so the registration uses that name
  directly.

## Referenced by

Std Mobile
