---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Style/Extended.pudu"
fidelity: Active
tags: [module, stdlib, web, css, style]
aliases: [Std Web Style Extended]
---

# Std.Web.Style.Extended

## Purpose and interface

Extended modern CSS declarations and selectors complementing `[[Std Web Style]]`: positioning & CSS anchor positioning, compositor-friendly motion & scroll-driven animations, `@starting-style` & discrete transitions, typography & multi-line clamping, `color-mix()` & perceptual gradients (`in oklab` / `in oklch`), visual effects, CSS containment (`content-visibility: auto`, `contain-intrinsic-size`), grid placement, and Web Component shadow-boundary selectors (`:host`, `::slotted`, `::part`, forgiving `:popover-open`).

## Algorithm and invariants

- Composes cleanly with `Std.Web.Style.Decl`, `Length`, `Color`, `Selector`, and `Statement`.
- `colorMixOklab` defaults to Cartesian `in oklab` to avoid low-chroma `oklch` powerless hue-angle tint shifts on neutrals.
- `lineClamp(lines)` emits the full `-webkit-line-clamp` + `display: -webkit-box` + `-webkit-box-orient: vertical` + unprefixed `line-clamp` + `overflow: clip` triad.
- `popoverOpen` uses `:where(:popover-open, .\:popover-open)` for forgiving fallback parsing.

## Dependencies and consumers

Depends on `Std.Web.Style`. Consumed by Pudu web apps, component systems, and `[[UsesWebStyleScript]]`.

## Resolved Grill Log

- **Q:** Why split extended CSS APIs (anchor positioning, motion, typography, containment, shadow selectors) into `Std.Web.Style.Extended` instead of putting all 150+ functions in one file?
  **A:** Keeps both `Std/Web/Style.pudu` and `Std/Web/Style/Extended.pudu` well under the 500-line module limit while preserving full Pudu LSP autocompletion and clean import granularity. _Rejected:_ a monolithic 1,000-line style module.

## Referenced by

[[Std/_MOC]] · [[Std Web Style]] · [[UsesWebStyleScript]]
