---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Style/Select.pudu"
fidelity: Active
tags: [module, stdlib, web, css, selector]
aliases: [Std Web Style Select]
---

# Std.Web.Style.Select

## Purpose and interface

Selector builders for `[[Std Web Style]]`, kept in their own module so the core style module stays under the source-size limit. Each builder returns an `S.Selector` record holding the selector text.

Exports:

- Base selectors: `root`, `el`, `cls`, `attr`, `attrIs`, `sel` (raw text as written).
- Combinators: `descendant`, `child`.
- Forgiving lists: `whereSel` (zero specificity), `isSel` (most specific item).
- Conditions: `hasSel`, `notSel`, `hoverNotDisabled`, `focusVisible`, `disabledSel`, `pseudo`, `nthChildOf`.

## Algorithm and invariants

- `attrIs(name, value)` quotes and escapes the value with `S.quoted`, so a value containing a quote or a backslash cannot end the selector early.
- `whereSel` and `isSel` join their items with `, ` in order.
- `hasSel` and `notSel` attach their argument to the base selector without reordering. Nested `:has()` and pseudo-elements inside `:has()` are not checked and are documented as unsupported.

## Dependencies and consumers

Depends on `[[Std Web Style]]`. Consumed by `[[Std Web Style Extended]]`, `[[Std Web Style Props]]`, and `[[UsesWebStyleScript]]`.

## Resolved Grill Log

- **Q:** Why build selectors as records with a `raw` text field instead of plain strings?
  **A:** A record type lets the editor complete the builder names and keeps every selector distinct from a bare `Str` argument, so a property value cannot be passed where a selector is expected. _Rejected:_ `Str` selectors, which accept any text.

- **Q:** Why move the selector builders out of `Std.Web.Style`?
  **A:** The core module had passed the source-size limit, and selectors are a self-contained group. There is no re-export, so call sites name `Std.Web.Style.Select` directly. _Rejected:_ a re-export, which would hide where a builder lives.

- **Q:** Why quote and escape `attrIs` values?
  **A:** An unescaped attribute value in a stylesheet is a breakout route into the surrounding `<style>` text. Quoting with the same escape rules as the rest of the stylesheet closes it. _Rejected:_ passing values through unchanged.

## Referenced by

[[Std/_MOC]] · [[Std Web Style]] · [[Std Web Style Extended]] · [[UsesWebStyleScript]]
