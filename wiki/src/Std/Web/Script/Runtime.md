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

Also exported, named here without a separate entry: `whileStmt`, `forOf`, `tryCatch`, `tryCatchFinally`, `throwError`, `fnDecl`, `asyncFnDecl`, `arrowFn`, `asyncArrowFn`, `awaitExpr`, `dynamicImport`, `arrayWith`, `objectGroupBy`, `mapGroupBy`, `objectHasOwn`, `promiseWithResolvers`, `abortSignalAny`, `textEncode`, `textDecode`, `fetchExpr`, `matchMediaDark`, `onColorSchemeChange`, `storageGet`, `storageSet`, `storageRemove`, `setTimer`, `clearTimer`, `trustedTypesTinyfill`, `createTrustedPolicy`, `showModal`, `closeDialog`, `togglePopover`, `declarativeShadowDom`, `jsonParse`, `jsonStringify`, `consoleLog`, `consoleWarn`, `consoleError`, `setStyleProp`, `removeStyleProp`, `getStyleProp`, `getComputedStyleProp`, `classAdd`, `classRemove`, `classToggle`, `classContains`.

## Algorithm and invariants

- Every builder produces typed `Std.Web.Script` nodes rather than raw strings: loops, `try`/`throw`, functions, arrows, `await`, dynamic `import()`, text encode and decode, `yieldToMain`, Trusted Types tinyfill and policy. Names are checked through `[[Std Web Script Text]]`.
- `prefersReducedMotion()` reads the reduced-motion media query. `viewTransition(update)` calls `startViewTransition` when it exists and otherwise runs the update directly.
- `animationsSettled(el)` waits on `Promise.all` of `getAnimations().finished`, and settles at once when motion is reduced. Waiting for `animationend` would never settle in that case.
- `yieldToMain()` uses `scheduler.yield()` with a `setTimeout(..., 0)` fallback.
- `defineCustomElement(tag, class, shadow, connected, disconnected)` panics when the tag has no hyphen. With `shadow`, it keeps a declarative shadow root or attaches an open one. Each connection creates an `AbortController`, and its `signal` is passed to the connected body. Disconnect aborts it, so listeners registered with `onWith` are removed.

## Dependencies and consumers

Depends on `Std.Html`, `[[Std Web Script]]`, and `[[Std Web Script Text]]`. Consumed by Pudu web apps, islands, and `[[UsesWebStyleScript]]`.

## Grill Log

- **Q:** Why keep `Std.Web.Script.Runtime` separate from `Std.Web.Script`?
  **A:** Separates core AST/DOM behavior primitives from higher-level async, storage, Trusted Types, and Custom Elements runtime patterns, keeping every source module compact (about 260 lines here) and easy to navigate in LSP completion. _Rejected:_ a single monolithic script module.

- **Q:** Why build these runtime pieces as typed nodes instead of raw JavaScript strings?
  **A:** Raw strings bypass the name and literal checks in `[[Std Web Script Text]]`, so an invalid binding would reach the browser. Typed nodes get the same checks as the core builders. _Rejected:_ string templates for control flow.

- **Q:** Why does `animationsSettled` use `getAnimations().finished` instead of `animationend`?
  **A:** With reduced motion there are no animations, so no `animationend` event fires and a wait on it never resolves. The `finished` promise of an empty set resolves at once. _Rejected:_ listening for `animationend`.

- **Q:** Why does `defineCustomElement` tie each connection to an `AbortController`?
  **A:** A component that reconnects would otherwise stack listeners on every connection. Aborting on disconnect removes them, and the next connection starts with a fresh signal. _Rejected:_ manual removal in the disconnected body.

## Referenced by

Std/_MOC · [[Std Web Script]] · [[Std Web Script Text]] · [[UsesWebStyleScript]]
