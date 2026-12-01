---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Script/Page.pudu"
fidelity: Active
tags: [module, stdlib, web, script, page]
aliases: [Std Web Script Page]
---

# Std.Web.Script.Page

## Purpose and interface

Page-level script elements: external scripts with explicit loading mode and Subresource Integrity, import maps, module preloads, and JSON data blocks that carry server state into a script without executing it.

Exports:

- Types: `Loading` (`Deferred`, `Eager`, `Blocking`) and `Source` (`src`, `integrity`, `crossOrigin`, `nonce`, each optional except `src`).
- `source(src)` builds a `Source` with only its address.
- `moduleScript(&Source)` emits `<script type="module">`, which is deferred by the browser, so no loading mode applies.
- `classicScript(&Source, Loading)` emits a classic `<script>` with the attributes of its loading mode.
- `importMap(imports, nonce)` emits `<script type="importmap">` naming where bare specifiers load from.
- `modulePreload(href)` emits `<link rel="modulepreload">`.
- `escapeJson(json)` and `jsonData(id, json)` emit `<script type="application/json" id>` with the JSON escaped.

Tables: `LOADING_ATTRS` maps each `Loading` to its attributes (`defer`, `async`, none). `JSON_ESCAPES` maps `<`, `>` and `&` to `<`, `>` and `&`.

## Algorithm and invariants

- `Deferred` adds `defer`, `Eager` adds `async`, and `Blocking` adds nothing, so the parser waits for the script. `loadingOf` panics if the table lacks a mode.
- `fetchAttrs` writes `integrity`, `crossorigin` and `nonce` only when present. An integrity hash for a cross-origin script needs `crossOrigin` set, usually to `"anonymous"`; the type does not enforce this, and the caller is responsible.
- `escapeJson` writes `<`, `>` and `&` as `\u` escapes. JSON decoding reads them back as the same characters, and the block can never close its element or open a comment, whatever the data holds.
- `importMap` quotes each specifier and address with `Text.quote`, so an import map entry cannot break out of its element.

## Dependencies and consumers

Depends on `Std.Html` (`element`, `trusted`) and `[[Std Web Script Text]]` (`quote`). Consumed by page builders that serve `[[Std Web Script]]` output and by `[[UsesWebStyleScript]]`.

## Resolved Grill Log

- **Q:** Why escape JSON data in a `script` block instead of relying on `type="application/json"`?
  **A:** The browser does not run such a block, but its text is still parsed by the HTML parser, which ends the element at `</script` in any case and may treat `<!--` as a comment start. Writing `<`, `>` and `&` as `\u` escapes keeps the block's text inert and still decodes to the original data with `JSON.parse`. _Rejected:_ escaping only `</script`, which misses the other spellings.

- **Q:** Why does a module script take no loading mode?
  **A:** Module scripts are deferred by specification, so `defer` or `async` would be ignored or misleading. The type prevents passing a mode that has no effect. _Rejected:_ accepting a mode and dropping it silently.

- **Q:** Why is the loading table a `const` map?
  **A:** The three modes are a closed set of attribute lists, and a table names each mode's attributes in one place. _Rejected:_ an `if` ladder across the three modes.

## Referenced by

[[Std/_MOC]] · [[Std Web Script]] · [[Std Web Script Text]] · [[UsesWebScriptPort]]
