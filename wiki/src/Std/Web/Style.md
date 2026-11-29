---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Style.pudu"
fidelity: Active
tags: [module, stdlib, web, css, style]
aliases: [Std Web Style]
---

# Std.Web.Style

## Purpose and interface

Typed, autocomplete-first stylesheet DSL for Pudu web and hybrid UI authors. Replaces unvalidated raw CSS strings with strongly typed values, logical-first layout properties, cascade layers (`@layer`), container queries (`@container`), proximity scoping (`@scope`), and adaptive theming (`color-scheme`, `light-dark()`, `oklch()`), so Pudu's LSP provides immediate completion and the compiler rejects misspelled properties or invalid units at compile time.

Exports:

- Value types: `Length`, `Color`, `DisplayMode`, `FlexDirection`, `FlexWrap`, `Align`, `Justify`, `Overflow`, `ContainerType`, `ColorScheme`, `CornerShape`, `ScrollbarGutter`, `Overscroll`, `Selector`, `Decl`, `Statement`, `Sheet`.
- Length constructors: `px`, `rem`, `em`, `pct`, `fr`, `cqi`, `cqb`, `dvh`, `dvw`, `dvb`, `dvi`, `zero`, `autoSize`, `minContent`, `maxContent`, `fitContent`, `clampLen`, `minmaxLen`, `rawLen`.
- Color constructors: `hex`, `oklch`, `lightDark`, `tokenRef`, `currentColor`, `transparent`, `namedColor`.
- Selector builders: `root`, `el`, `cls`, `attr`, `attrIs`, `sel`, `descendant`, `child`, `whereSel`, `isSel`, `hasSel`, `notSel`, `hoverNotDisabled`, `focusVisible`, `disabledSel`, `pseudo`.
- Declaration builders: `decl`, `token`, `colorScheme`, `accentColor`, `displayMode`, `flexDirection`, `flexWrap`, `flexWrapBalance`, `flex`, `gridTemplateColumns`, `gridTemplateRows`, `gridTemplateRowsSubgrid`, `gap`, `alignItems`, `justifyContent`, `placeItems`, `placeContent`, `inlineSize`, `blockSize`, `minInlineSize`, `maxBlockSize`, `padding`, `paddingBlock`, `paddingInline`, `marginBlock`, `marginInline`, `marginInlineStartAuto`, `background`, `color`, `border`, `borderBlockEnd`, `borderInlineEnd`, `borderRadius`, `cornerShape`, `fontSize`, `fontWeight`, `fontFamily`, `lineHeight`, `overflow`, `scrollbarGutter`, `overscrollBehavior`, `container`, `aspectRatio`, `transition`, `cursor`.
- Statement & rendering builders: `Props`, `empty`, `create`, `sheet`, `layerOrder`, `inLayer`, `rule`, `nestedRule`, `startingStyle`, `fontFace`, `media`, `containerQuery`, `atScope`, `supports`, `keyframes`, `compactDecls`, `mergeSheets`, `render`, `renderDedup`, `styleElement`.

## Algorithm and invariants

- Single-pass O(n) linear chunk-buffer emitter (`Array[Str]` accumulated once and joined once at the root) avoiding quadratic recursive string concatenation on large multi-thousand-rule stylesheets.
- Table-driven kind factories: `Props` projection iterates a `const PROP_FACTORIES: Array[PropFactory]` table (eliminating long `if let` ladders), and keyword sum-type rendering dispatches via `const` `Map[Str, Str]` lookup tables rather than repetitive `match` arms.
- `mergeSheets` and `renderDedup` use an O(1)-lookup `Set[Str]` to deduplicate identical statements across hundreds of components while preserving first-declaration cascade order; `compactDecls` uses a `Map[Str, Int]` to drop superseded properties in O(k) while preserving progressive-enhancement fallback pairs (`flex-wrap`, `grid-template-rows`, `grid-template-columns`).
- Encourages logical properties (`inline-size`, `block-size`, `padding-block`, `padding-inline`, `margin-inline-start`), cascade layers (`@layer`), forgiving selectors (`:where()`, `:is()`, `:not()`), container queries (`@container`), and `light-dark()` / `oklch()` theming.
- `styleElement(&sheet)` emits a `<style>` `Std.Html.Html` node while neutralizing any `</style` sequence inside rendered text so stylesheet output cannot break out of a `<style>` element.

## Dependencies and consumers

Depends on `Std.Html`. Consumed by Pudu web applications, component libraries, and `[[UsesWebStyleScript]]`.

## Resolved Grill Log

- **Q:** Why model CSS declarations and values as typed Pudu sum types and functions instead of a raw CSS string macro?
  **A:** Typed constructors and sum types immediately unlock full Pudu LSP autocompletion, hover documentation, refactoring, and compile-time type checking on every property, unit, color, and selector without extending the parser grammar or coupling the compiler to CSS syntax evolution. _Rejected:_ raw CSS string interpolation, which provides zero autocompletion and fails silently at runtime.

- **Q:** How should progressive-enhancement CSS rules like `flex-wrap: balance` or `grid-template-rows: subgrid` be represented?
  **A:** Emit same-cascade fallback pairs (`flex-wrap: wrap; flex-wrap: balance` and `grid-template-rows: <fallback>; grid-template-rows: subgrid`) so older browsers cleanly fall back without extra `@supports` boilerplate. _Rejected:_ omitting fallbacks or forcing manual duplicate declarations.

## Referenced by

[[Std/_MOC]] · [[UsesWebStyleScript]] · [[CHANGELOG]]
