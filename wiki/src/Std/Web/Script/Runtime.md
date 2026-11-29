---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Web/Script/Runtime.pudu"
fidelity: Active
tags: [module, stdlib, web, script, runtime]
aliases: [Std Web Script Runtime]
---

# Std.Web.Script.Runtime

## Purpose and interface

Extended modern ES2023+ and Web Platform builders complementing `[[Std Web Script]]`: control flow (`while`, `for..of`, `try/catch/finally`, `throw new Error(msg, { cause })`, async functions, `await`, dynamic `import()`), non-mutating array methods (`toSorted`, `toReversed`, `toSpliced`, `with`, `findLast`, `findLastIndex`), `Object.groupBy` / `Map.groupBy` / `Object.hasOwn`, `Promise.withResolvers()`, `AbortSignal.any()`, `TextEncoder` / `TextDecoder`, `scheduler.yield()` main-thread yielding, `fetch`, `matchMedia` dark-mode listeners, safe `localStorage` wrappers, `Trusted Types` policy/tinyfill helpers, `<dialog>`/`popover` native overlay controls, MDN `HTMLElement.style` (`CSSStyleDeclaration`) & `classList` helpers, and open-mode Web Component / Declarative Shadow DOM helpers.

## Algorithm and invariants

- Builds directly on `Std.Web.Script.Expr` and `Std.Web.Script.Stmt` (plus raw statement emission only for structured JS constructs like `try/catch/finally`, `for..of`, `while`, `async` functions, and `class` definitions, always escaping string literals via `litStr`).
- `yieldToMain()` emits the `scheduler.yield()` check with a `setTimeout(..., 0)` Promise fallback for INP responsiveness.
- `defineCustomElement` enforces `super()` before touching `this` and open Shadow DOM (`{ mode: "open" }`).

## Dependencies and consumers

Depends on `Std.Html` and `Std.Web.Script`. Consumed by Pudu web apps, islands, and `[[UsesWebStyleScript]]`.

## Resolved Grill Log

- **Q:** Why keep `Std.Web.Script.Runtime` separate from `Std.Web.Script`?
  **A:** Separates core AST/DOM behavior primitives from higher-level async, storage, Trusted Types, and Custom Elements runtime patterns, keeping every source module compact (< 450 lines) and easy to navigate in LSP completion. _Rejected:_ a single monolithic script module.

## Referenced by

[[Std/_MOC]] · [[Std Web Script]] · [[UsesWebStyleScript]]
