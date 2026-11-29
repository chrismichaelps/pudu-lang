---
type: module
path: "@root/test-fixtures/stdlib/UsesWebStyleScript.pudu"
fidelity: Active
tags: [module, test-fixture, stdlib, web]
aliases: [UsesWebStyleScript]
---

# UsesWebStyleScript

## Purpose and interface

End-to-end standard-library fixture exercising every public constructor and renderer in `[[Std Web Style]]` and `[[Std Web Script]]`, verifying deterministic CSS output, deterministic JavaScript output, `</style>` and `</script>` breakout neutralization, and modern Web API emission.

## Algorithm and invariants

1. Constructs a multi-layer stylesheet using `Std.Web.Style` (cascade layers, `:root` `color-scheme` + `light-dark()` + `oklch()`, logical properties, grid/subgrid, `flex-wrap: balance`, container queries, `@scope`, `@supports`, `@media`, `@keyframes`, and `<style>` emission) and asserts exact emitted CSS fragments.
2. Constructs an interactive behavior program using `Std.Web.Script` (delegated click handler, attribute/value updates, `replaceChildren()`, `new CustomEvent()`, `AbortSignal.timeout()`, `structuredClone()`, `URLSearchParams`, clipboard copy, `<script nonce>` and `<script type="module">` emission) and asserts exact emitted JS fragments and XSS breakout escaping.
3. Prints `WEB_STYLE_SCRIPT_OK` and exits `0`.

## Resolved Grill Log

- **Q:** Should the fixture cover every exported symbol in `Std.Web.Style` and `Std.Web.Script`?
  **A:** Yes — `test/api-coverage.mjs` requires every new standard-library export to be both documented with `///` and reached by `test-fixtures/`. _Rejected:_ partial smoke coverage.

## Referenced by

[[Std Web Style]] · [[Std Web Script]]
