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

- AST types: `Expr`, `Stmt`, `Program`, `Listen`.
- Expression builders: `undefinedExpr`, `template`, `tagged`, `regex`, `spread`, `objLit`, `obj`, `optProp`, `index`, `optIndex`, `optCall`, `newOf`, `litFloat`, `litBigInt`, `unary`, `notExpr`, `update`, `assignOp`, `sequence`, `arrowOf`, `asyncArrow`, `fnExpr`, `classExpr`, `awaitExpr`, `yieldExpr`, `bind`, `ident`, `litStr`, `litInt`, `litBool`, `nullExpr`, `arrayExpr`, `prop`, `call`, `method`, `binOp`, `notExpr`, `ternary`, `query`, `queryAll`, `closest`, `getAttr`, `hasAttr`, `getValue`, `createEl`, `structuredCloneExpr`, `abortTimeout`, `urlSearchParams`, `newCustomEvent`.
- Statement builders: `declare`, `block`, `forLoop`, `forOfLoop`, `forEach`, `switchOn`, `breakStmt`, `continueStmt`, `labeled`, `tryStmt`, `throwStmt`, `fnDecl`, `asyncFnDecl`, `function`, `classDecl`, `importFrom`, `exportDecl`, `exportDefault`, `listenWith`, `constDecl`, `letDecl`, `assign`, `exprStmt`, `ifStmt`, `ifElse`, `returnStmt`, `forEachAll`, `on`, `onDelegated`, `setAttr`, `removeAttr`, `toggleBoolAttr`, `setText`, `setValue`, `replaceChildren`, `appendChild`, `dispatchCustomEvent`, `copyToClipboard`, `preventDefault`.
- Program & emission builders: `program`, `iife`, `moduleProgram`, `whileLoop`, `doWhile`, `ifElse`, `wire`, `onClick`, `onInput`, `onChange`, `toggleFlag`, `setFlag`, `putText`, `syncInputText`, `clearEl`, `emitEvent`, `program`, `iife`, `mergePrograms`, `render`, `renderExprStr`, `renderStmtStr`, `rawExpr`, `rawStmt`, `scriptElement`, `externalModule`.
- Flat dotted-path builders: `path(dotted)` reads a dotted member path left to right (`"event.target.value"`); `callAt(dotted, args)` calls the method at the end of a path, and a one-part path calls that function; `run(dotted, args)` is the same call as a statement; `setAt(dotted, value)` assigns to a path. Short literals: `str`, `num`, `bool`. Control and functions: `when(cond, body)` for `if`, `func(params, body)` for an anonymous `function`, `varDecl(name, value)` for `var`. One-level operators: `eq`, `ne`, `lt`, `gt`, `and`, `or`.

Also exported, named here without a separate entry: `newExpr`, `arrow`.

## Algorithm and invariants

- Layering: `[[Std Web Script Tree]]` holds the data types, `[[Std Web Script Emit]]` renders them, `[[Std Web Script Text]]` checks names and literals, and `[[Std Web Script Page]]` builds page elements. This module holds the public constructors and the type aliases `Expr`, `Stmt`, `Pattern`, `Listen`, `Program`, which point at the tree types. Each layer depends only on the layers below it.
- Every operator expression is parenthesized by the renderer, and every statement kind has an emission rule in a const kind table, so precedence and coverage do not depend on the caller.
- `moduleProgram` renders as `type="module"` and may hold `import` and `export` at top level. `scriptElement` checks the rendered text with the breakout guard before it is placed in a `<script>`.
- Linear chunk-buffer AST emitter: the `Array[Str]` of output chunks is joined once at the root.
- Names, property keys, operators and string literals pass through `[[Std Web Script Text]]`. Names are checked at render time, property names that are not identifiers render as `["quoted"]` access, and negative integer literals are parenthesized.
- `Std.Web.Script.Text.quote` writes every `<` as `\x3C`, so no literal can spell `</script` or `<!--`. `litStr(text)` uses it, so rendered JavaScript literals are syntactically valid and cannot break out of an inline `<script>` tag.
- Tree additions: `Index`, `Arrow(params, body, async)`, `Await`, `Block`, `WhileLoop`, `ForOfLoop`, `TryStmt` (optional catch binding, optional `finally`), `ThrowStmt`, and `FnDecl(name, params, body, async)`. `[[Std Web Script Runtime]]` builds on these, so its output is typed nodes rather than raw strings.
- `listen()` returns a `Listen` record `{passive, once, capture, signal}` with defaults. `onWith` and `onDelegatedWith` take the record, so a component can pass an `AbortSignal` and remove its listeners on disconnect.
- Delegated listeners check that `ev.target` is an `Element` and that `ev.currentTarget.contains(match)`. A matching ancestor outside the component therefore never fires the handler.
- `mergePrograms` places each program in its own block, and includes an identical program once. Shared top-level declarations no longer collide across programs, and repeated side effects are not dropped.
- `replaceChildren(target, nodes)` emits `target.replaceChildren(...)` instead of `innerHTML = ''`, keeping generated scripts compatible with Trusted Types and avoiding HTML parser overhead.
- `dispatchCustomEvent` emits `new CustomEvent(type, { detail, bubbles, cancelable, composed })` with explicit propagation flags.
- `scriptElement(&prog, nonce)` emits a `<script nonce="...">` element via `Std.Html.element` + `Std.Html.trusted`; `externalModule(src)` emits `<script type="module" src="...">` so large standalone scripts can live in real `.js` modules rather than inline strings.

## Dependencies and consumers

Depends on `Std.Html`, `Std.Set`, and the `Tree`, `Emit`, `Text` and `Page` layers. Consumed by Pudu web applications, progressive islands, component libraries, and `[[UsesWebStyleScript]]`.

## Grill Log

- **Q:** Why split the module into Tree, Emit, Text and Page layers?
  **A:** Tree, the renderer and the constructors together passed the 500-line source limit, and each layer needs only the layers below it. The split also removes a cycle: the renderer cannot import the constructors. _Rejected:_ one module holding the tree, the renderer and the constructors.

- **Q:** Why parenthesize every operator and route every kind through a table?
  **A:** Parenthesizing is correct for any nesting without a precedence table that must match the browser parser. Const kind tables make the renderer exhaustive by construction and keep each kind's keyword as data. _Rejected:_ a precedence-aware emitter and `if` ladders over kinds.

- **Q:** Why does the port test compare DOM effects instead of text?
  **A:** Rendered text differs from the original by design, so equality of text would be the wrong test. The port fixture runs both scripts against the same recording DOM stub and checks identical effects. _Rejected:_ comparing normalized source text. See [[UsesWebScriptPort]].

- **Q:** Why provide both a typed DOM/behavior AST (`Program` / `Stmt` / `Expr`) and `externalModule(src)`?
  **A:** Small interactive behaviors (event delegation, attribute toggles, clipboard copy, custom events, atomic DOM updates) benefit enormously from typed Pudu autocompletion and automatic escaping with zero build step, while large client runtimes belong in real `.js` modules loaded via `<script type="module">` rather than giant escaped string literals. _Rejected:_ forcing all client JS into raw Pudu strings or building a full JS-in-Pudu compiler for megabyte runtimes.

- **Q:** Why place each merged program in its own block instead of deduplicating its statements into one scope?
  **A:** Two programs that declare the same name collided in one scope, and statement-level dedupe removed the second copy of a repeated side effect. A block per program keeps declarations apart, and an identical whole program is still included only once. _Rejected:_ statement-level dedupe across programs.

- **Q:** Why check `ev.target` and `contains()` in delegated listeners?
  **A:** A delegated listener on a shared ancestor receives events from outside the component. Without the containment check, a matching element outside the component fires the handler. _Rejected:_ relying on the selector alone.

- **Q:** Why split the module?
  **A:** The tree, listeners and emission together passed the 500-line source limit. Name checks and literal encoding now live in `[[Std Web Script Text]]`, which has no dependency on the emitter. _Rejected:_ one large module.

- **Q:** Why use `replaceChildren()` instead of `innerHTML = ''` in the typed DOM helpers?
  **A:** `replaceChildren()` atomically updates children in a single `MutationObserver` record, avoids invoking the HTML parser, and works cleanly under Trusted Types CSP policies. _Rejected:_ `innerHTML` string mutation.
- **Q:** Why dotted paths and one-level functions instead of a method chain or nested calls?
  **A:** Member paths read as the developer writes them in JavaScript, so `"event.target.value"` is one argument rather than a chain of property calls. Every argument stays one level deep, and larger behavior is built from small named functions that return flat step lists. The port fixture shows the style. _Rejected:_ a method chain, which nests every step inside the previous one, in favour of plain functions.

## Referenced by

Std/_MOC · [[UsesWebStyleScript]] · [[UsesWebScriptPort]] · [[Std Web Script Text]] · [[Std Web Script Tree]] · [[Std Web Script Emit]] · [[Std Web Script Page]] · [[CHANGELOG]]
