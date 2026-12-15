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

Also exported, named here without a separate entry: `Position`, `TextAlign`, `TextWrap`, `OverflowWrap`, `WhiteSpace`, `ContainMode`, `BlendMode`, `ColorSpace`, `position`, `inset`, `insetBlockStart`, `insetBlockEnd`, `insetInlineStart`, `insetInlineEnd`, `zIndex`, `anchorName`, `positionAnchor`, `positionArea`, `positionTryFallbacks`, `opacity`, `transform`, `translate`, `scale`, `rotateDeg`, `transitionBehaviorAllowDiscrete`, `animation`, `animationTimelineScroll`, `animationTimelineView`, `viewTransitionName`, `willChange`, `optInMotion`, `reducedMotion`, `textAlign`, `textWrap`, `overflowWrap`, `hyphensAuto`, `letterSpacing`, `fontVariantNumericTabular`, `whiteSpace`, `colorMixOklch`, `linearGradient`, `boxShadow`, `filter`, `backdropFilter`, `mixBlendMode`, `isolationIsolate`, `clipPath`, `maskImage`, `outline`, `outlineOffset`, `userSelect`, `pointerEvents`, `contentVisibilityAuto`, `containIntrinsicBlockSize`, `gridArea`, `gridColumn`, `gridRow`, `minBlockSize`, `maxInlineSize`, `boxSizingBorderBox`, `scrollbarColor`, `scrollbarWidthThin`, `hostIs`.

## Algorithm and invariants

- Composes cleanly with `Std.Web.Style.Decl`, `Length`, `Color`, `Selector`, and `Statement`.
- Kind tables are enum-keyed prebuilt `S.Decl` tables read through `S.listed`, the same pattern as `[[Std Web Style]]`. Selector helpers build `S.Selector` records directly, using `[[Std Web Style Select]]` where a builder exists.
- `colorMixOklab` defaults to Cartesian `in oklab` to avoid low-chroma `oklch` powerless hue-angle tint shifts on neutrals.
- `lineClamp(lines)` emits the full `-webkit-line-clamp` + `display: -webkit-box` + `-webkit-box-orient: vertical` + unprefixed `line-clamp` + `overflow: clip` triad.
- `popoverOpen` uses `:where(:popover-open, .\:popover-open)` for forgiving fallback parsing.

## Dependencies and consumers

Depends on `Std.Web.Style`. Consumed by Pudu web apps, component systems, and `[[UsesWebStyleScript]]`.

## Grill Log

- **Q:** Why split extended CSS APIs (anchor positioning, motion, typography, containment, shadow selectors) into `Std.Web.Style.Extended` instead of putting all 150+ functions in one file?
  **A:** Keeps both `Std/Web/Style.pudu` and `Std/Web/Style/Extended.pudu` well under the 500-line module limit while preserving full Pudu LSP autocompletion and clean import granularity. _Rejected:_ a monolithic 1,000-line style module.

- **Q:** Why build kind lookups from enum-keyed tables instead of keyword strings?
  **A:** The same reason as the core module: an enum key is checked by the type checker and a missing entry panics. _Rejected:_ string-keyed lookups built with `show()`.

## Referenced by

Std/_MOC · [[Std Web Style]] · [[Std Web Style Select]] · [[UsesWebStyleScript]]
