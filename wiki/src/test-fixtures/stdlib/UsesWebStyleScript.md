---
type: module
path: "@root/test-fixtures/stdlib/UsesWebStyleScript.pudu"
fidelity: Active
tags: [module, test-fixture, stdlib, web]
aliases: [UsesWebStyleScript]
---

# UsesWebStyleScript

## Purpose and interface

End-to-end standard-library fixture for `[[Std Web Style]]`, `[[Std Web Style Select]]`, `[[Std Web Style Merge]]`, `[[Std Web Style Props]]`, `[[Std Web Script]]`, and `[[Std Web Script Text]]`. It checks deterministic CSS and JavaScript output, breakout neutralization, and the regression cases fixed in this stage.

The fixture imports the modules by their own names (`M`, `P`, `Sel`, `Text`). The previous version referenced modules that do not exist and redeclared bindings, so it could not compile.

## Algorithm and invariants

1. Builds a multi-layer stylesheet with `Std.Web.Style` (cascade layers, `:root` `color-scheme`, `light-dark()`, `oklch()`, logical properties, grid and subgrid, `flex-wrap: balance`, container queries, `@scope`, `@supports`, `@media`, `@keyframes`, `@property`) and asserts exact CSS fragments.
2. Selector checks through `Sel`: attribute values are quoted and escaped, and `:has()` and `:not()` compose as written.
3. Merge checks through `M`: a sequence A, B, A keeps the last A, and `100vh` followed by `100dvh` keeps both declarations.
4. Props checks through `P`: `empty()` plus one field renders only that field, in table order.
5. Escaping checks: `styleElement` turns every `</` into `<\/`, including mixed-case end tags. `Text.quote` writes `<` as `\x3C`, and `Text.guarded` panics on `</script` or `<!--` in any letter case.
6. Script checks through `Std.Web.Script`: a delegated click handler with the containment check, `mergePrograms` with two programs that declare the same name, `replaceChildren()`, `new CustomEvent()`, `AbortSignal.timeout()`, `structuredClone()`, `URLSearchParams`, clipboard copy, and `<script nonce>` and `<script type="module">` emission. It asserts exact JavaScript fragments.
7. Section 6 renders every node kind of `[[Std Web Script Tree]]`, module imports and exports, and the `Page` helpers (`moduleScript`, `classicScript`, `importMap`, `jsonData`). Every emitted classic and module program must parse.
8. Section 7 builds declarations with `[[Std Web Style Property]]`, so each property name in the enum is checked against its CSS spelling.
9. Prints `WEB_STYLE_SCRIPT_OK` and exits `0`.

## Resolved Grill Log

- **Q:** Should the fixture cover every exported symbol in `Std.Web.Style` and `Std.Web.Script`?
  **A:** Yes — `test/api-coverage.mjs` requires every new standard-library export to be both documented with `///` and reached by `test-fixtures/`. The moved builders in `Select`, `Merge` and `Props` are covered through their own module imports. _Rejected:_ partial smoke coverage.

- **Q:** Why add regression checks for each fix instead of relying on the snapshot?
  **A:** Each fix changes an output that a snapshot would accept once it is regenerated, such as the last-copy dedupe order or the mixed-case `</` escape. An explicit assertion fails if the fix is reverted. _Rejected:_ updating the snapshot without inspecting the semantic delta.

## Referenced by

[[Std Web Style]] · [[Std Web Style Select]] · [[Std Web Style Merge]] · [[Std Web Style Props]] · [[Std Web Style Property]] · [[Std Web Script]] · [[Std Web Script Text]] · [[Std Web Script Tree]] · [[Std Web Script Emit]] · [[Std Web Script Page]] · [[UsesWebScriptPort]]
