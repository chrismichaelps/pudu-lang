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
- Declaration builders: `decl`, `token`, `colorScheme`, `accentColor`, `displayMode`, `flexDirection`, `flexWrap`, `flexWrapBalance`, `flex`, `gridTemplateColumns`, `gridTemplateRows`, `gridTemplateRowsSubgrid`, `gap`, `alignItems`, `justifyContent`, `placeItems`, `placeContent`, `inlineSize`, `blockSize`, `minInlineSize`, `maxBlockSize`, `padding`, `paddingBlock`, `paddingInline`, `marginBlock`, `marginInline`, `marginInlineStartAuto`, `background`, `color`, `border`, `borderBlockEnd`, `borderInlineEnd`, `borderRadius`, `cornerShape`, `fontSize`, `fontWeight`, `fontFamily`, `lineHeight`, `overflow`, `scrollbarGutter`, `overscrollBehavior`, `container`, `aspectRatio`, `transition`, `cursor`.
- Statement & rendering builders: `sheet`, `layerOrder`, `inLayer`, `rule`, `nestedRule`, `startingStyle`, `fontFace`, `registerProperty`, `viewTransitionNavigation`, `media`, `containerQuery`, `atScope`, `supports`, `keyframes`, `quoted`, `renderStatement`, `render`, `styleElement`.
- Moved out of this module: selector builders (`Std.Web.Style.Select`), the `Props` record (`Std.Web.Style.Props`), and `compactDecls`, `mergeSheets`, `renderDedup` (`Std.Web.Style.Merge`).

Also exported, named here without a separate entry: `ch`, `lh`, `svw`, `svh`.

## Algorithm and invariants

- Linear chunk-buffer emitter: the `Array[Str]` of output chunks is joined once at the root, so large stylesheets are not built by repeated string concatenation.
- Kind dispatch uses enum-keyed factory tables. Each kind type has a `const` table of prebuilt `Decl` values, for example `DISPLAY_DECLS: Map[DisplayMode, Decl]`, read through `listed(table, kind, what)`. A missing entry panics, and every table covers its whole type, so a new variant cannot render as nothing.
- `Std.Web.Style.Merge` deduplicates by keeping the last copy of a repeated statement or declaration; `compactDecls` keeps both values of a property repeated with different values, so progressive-enhancement fallback pairs (`flex-wrap`, `grid-template-rows`, `grid-template-columns`) survive.
- Encourages logical properties (`inline-size`, `block-size`, `padding-block`, `padding-inline`, `margin-inline-start`), cascade layers (`@layer`), forgiving selectors (`:where()`, `:is()`, `:not()`), container queries (`@container`), and `light-dark()` / `oklch()` theming.
- `styleElement(&sheet)` emits a `<style>` `Std.Html.Html` node and writes every `</` as `<\/`, so no end tag in any letter case can close the element. Earlier versions caught only `</style` and `</STYLE`.
- `fontFace` quotes and escapes the family, URL and format fields; `quoted` escapes CSS strings for every other text value.
- `registerProperty(name, syntax, inherits, initial)` emits `@property`. It was named `property` before that name collided with a parameter of the declaration builder, and `viewTransitionNavigation()` emits `@view-transition { navigation: auto }`.
- Selector builders and the flat `Props` record live in `[[Std Web Style Select]]` and `[[Std Web Style Props]]`. Deduplication lives in `[[Std Web Style Merge]]`. There is no re-export, so call sites import the new modules directly.

## Dependencies and consumers

Depends on `Std.Html`. Consumed by Pudu web applications, component libraries, and `[[UsesWebStyleScript]]`.

## Grill Log

- **Q:** Why model CSS declarations and values as typed Pudu sum types and functions instead of a raw CSS string macro?
  **A:** Typed constructors and sum types immediately unlock full Pudu LSP autocompletion, hover documentation, refactoring, and compile-time type checking on every property, unit, color, and selector without extending the parser grammar or coupling the compiler to CSS syntax evolution. _Rejected:_ raw CSS string interpolation, which provides zero autocompletion and fails silently at runtime.

- **Q:** How should progressive-enhancement CSS rules like `flex-wrap: balance` or `grid-template-rows: subgrid` be represented?
  **A:** Emit same-cascade fallback pairs (`flex-wrap: wrap; flex-wrap: balance` and `grid-template-rows: <fallback>; grid-template-rows: subgrid`) so older browsers cleanly fall back without extra `@supports` boilerplate. _Rejected:_ omitting fallbacks or forcing manual duplicate declarations.

- **Q:** Why dispatch kinds through enum-keyed tables of prebuilt declarations instead of `show()`-string keys?
  **A:** A key built from `show()` is text that a rename or a typo can silently disagree with, and a miss returns nothing. An enum key is checked by the type checker, and `listed` panics on a miss, so a gap fails loudly. _Rejected:_ `Map[Str, Decl]` keyed by `show()` output.

- **Q:** Why keep the last copy of a repeated statement when deduplicating?
  **A:** Later CSS wins the cascade. For a sequence A, B, A, keeping the first A moves it ahead of B and changes which value wins. _Rejected:_ first-occurrence dedupe.

- **Q:** Why does `styleElement` escape every `</` rather than only end tags for `<style>`?
  **A:** The HTML parser matches the end tag without regard to letter case, and any `</` inside the text is a candidate for breakout. Writing `<\/` inside CSS is inert and removes the whole class. _Rejected:_ matching `</style` in the spellings found so far.

- **Q:** Why split selectors, the `Props` record and merge helpers into their own modules?
  **A:** This module passed the 500-line source limit, and each group stands alone. A split keeps each file focused. _Rejected:_ keeping one large module or adding re-exports that hide where builders live.

## Referenced by

Std/_MOC · [[UsesWebStyleScript]] · [[Std Web Style Select]] · [[Std Web Style Merge]] · [[Std Web Style Props]] · [[Std Web Style Property]] · [[CHANGELOG]]
