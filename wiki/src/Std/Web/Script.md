---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Script.pudu"
fidelity: Active
tags: [module, stdlib, web, script, dom]
aliases: [Std Web Script]
---

# Std.Web.Script

## Purpose and interface

Typed, autocomplete-first client-side script and DOM behavior AST for Pudu web applications. Eliminates error-prone raw JavaScript string concatenation and manual quote/brace escaping while encoding modern Web APIs (`replaceChildren()`, `new CustomEvent()`, `AbortSignal.timeout()`, `structuredClone()`, `URLSearchParams`, `TextEncoder`/`TextDecoder`, and CSP nonce-protected `<script>` tags) as typed Pudu constructors.

Exports:

- AST types: `Expr`, `Stmt`, `Program`.
- Expression builders: `ident`, `litStr`, `litInt`, `litBool`, `nullExpr`, `arrayExpr`, `prop`, `call`, `method`, `binOp`, `notExpr`, `ternary`, `query`, `queryAll`, `closest`, `getAttr`, `hasAttr`, `getValue`, `createEl`, `structuredCloneExpr`, `abortTimeout`, `urlSearchParams`, `newCustomEvent`.
- Statement builders: `constDecl`, `letDecl`, `assign`, `exprStmt`, `ifStmt`, `ifElse`, `returnStmt`, `forEachAll`, `on`, `onDelegated`, `setAttr`, `removeAttr`, `toggleBoolAttr`, `setText`, `setValue`, `replaceChildren`, `appendChild`, `dispatchCustomEvent`, `copyToClipboard`, `preventDefault`.
- Program & emission builders: `wire`, `onClick`, `onInput`, `onChange`, `toggleFlag`, `setFlag`, `putText`, `syncInputText`, `clearEl`, `emitEvent`, `program`, `iife`, `mergePrograms`, `render`, `renderExprStr`, `renderStmtStr`, `rawExpr`, `rawStmt`, `scriptElement`, `externalModule`.

## Algorithm and invariants

- Single-pass O(n) linear chunk-buffer AST emitter (`Array[Str]` joined once at the root) and single-pass `escapeJs` with a zero-allocation fast path when no character requires escaping.
- `mergePrograms` combines multiple component behavior scripts into one IIFE in O(n) while deduplicating shared top-level statements via an O(1) `Set[Str]`.

- `litStr(text)` escapes backslashes, quotes, control characters, and `</` (`<\/`) so rendered JavaScript literals are syntactically valid and cannot break out of an inline `<script>` tag.
- `replaceChildren(target, nodes)` emits `target.replaceChildren(...)` instead of `innerHTML = ''`, keeping generated scripts compatible with Trusted Types and avoiding HTML parser overhead.
- `dispatchCustomEvent` emits `new CustomEvent(type, { detail, bubbles, cancelable, composed })` with explicit propagation flags.
- `scriptElement(&prog, nonce)` emits a `<script nonce="...">` element via `Std.Html.element` + `Std.Html.trusted`; `externalModule(src)` emits `<script type="module" src="...">` so large standalone scripts can live in real `.js` modules rather than inline strings.

## Dependencies and consumers

Depends on `Std.Html`. Consumed by Pudu web applications, progressive islands, component libraries, and `[[UsesWebStyleScript]]`.

## Resolved Grill Log

- **Q:** Why provide both a typed DOM/behavior AST (`Program` / `Stmt` / `Expr`) and `externalModule(src)`?
  **A:** Small interactive behaviors (event delegation, attribute toggles, clipboard copy, custom events, atomic DOM updates) benefit enormously from typed Pudu autocompletion and automatic escaping with zero build step, while large client runtimes belong in real `.js` modules loaded via `<script type="module">` rather than giant escaped string literals. _Rejected:_ forcing all client JS into raw Pudu strings or building a full JS-in-Pudu compiler for megabyte runtimes.

- **Q:** Why use `replaceChildren()` instead of `innerHTML = ''` in the typed DOM helpers?
  **A:** `replaceChildren()` atomically updates children in a single `MutationObserver` record, avoids invoking the HTML parser, and works cleanly under Trusted Types CSP policies. _Rejected:_ `innerHTML` string mutation.

## Referenced by

[[Std/_MOC]] · [[UsesWebStyleScript]] · [[CHANGELOG]]
