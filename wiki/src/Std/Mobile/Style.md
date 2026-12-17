---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Style.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, style, theme, unstable]
aliases: [Std Mobile Style]
---

# Std Mobile Style

## Purpose and interface

Composable style applied to a mobile view, and a set of ready-made styled views. Marked
`@unstable("mobile")`.

- `type Spec = { textStyle, role, material, animated }`; `plain()` applies nothing.
- `apply(spec, view)` wraps the view in a fixed order: text style, colour role, surface material, then
  animation. Fields that are `None` or `false` add no wrapper.
- Surfaces: `card`, `glass`, `panel`.
- Text: `largeTitle`, `title`, `headline`, `subheadline`, `body`, `callout`, `footnote`, `caption`, `muted`,
  `accent`, `danger`.
- Controls and composites: `primaryButton`, `dangerButton`, `iconLabel`, `badge`, `metric`.
- `brandedTheme(lightAccent, darkAccent, appearance)` keeps platform tones for surface, ink, muted, danger
  and separator, and fixes the accent.

## Grill Log

- **Q:** Why are the wrappers applied in a fixed order?
  **A:** Each wrapper changes how the next one is drawn, so `apply` always wraps the text style first and
  the animation last, giving the same result for the same spec.
- **Q:** Why does a plain spec add no native nodes?
  **A:** An empty field produces no wrapper, so the view tree is not made deeper by styling that does
  nothing.

## Referenced by

Std Mobile
