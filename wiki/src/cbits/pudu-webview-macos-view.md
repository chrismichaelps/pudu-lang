---
type: module
path: "@root/cbits/pudu_webview_macos_view.m"
fidelity: Active
tags: [module, runtime, desktop, webview, macos]
aliases: [Pudu Webview macOS View]
---

# Pudu Webview macOS View

## Purpose and interface

One WebView on macOS: collects configuration records, realizes the WebView with them, applies
commands, serves the `pudu` URL scheme by turning each request into an event, enforces the
navigation allowlist, compiles content-blocking rules, and reports loads, titles, crashes and script
results.

## Semantics

- Configuration (`url`, `html`, `devtools`, `user-agent`, `zoom`, `data-store`, `ephemeral`,
  `navigation-allow`, `script`, `style`, `rules`, `transparent`) is accepted only before `realize`;
  after it, configuration records are refused with `-3` so a script added late cannot silently miss
  pages already loaded.
- The data store is ephemeral, named by the label (`dataStoreForIdentifier`, where the system
  offers it) or, on systems without named stores, the default store; the fallback is reported as a
  `data-store` event with `shared` so the program knows isolation is weaker.
- Navigation to the `pudu` scheme, `about:` and `data:` is allowed; any other URL must match a
  `navigation-allow` pattern. A refused navigation is cancelled and reported. A request for a new
  window is refused and reported.
- `devtools` sets the WebView inspectable and enables developer extras. The inspector verbs are
  answered by [[Pudu Webview macOS Inspector]].
- The WebView is a subview of a stage frame (`PuduWebStage`) that holds the page and the inspector
  docked beneath it. The stage takes the view's bounds, its `show`, `hide` and detach. Its origin is at
  the bottom, so the inspector docks inside the view. Before this the WebView was added to the window
  directly, the inspector docked at the top of the window, and the view's own area stayed blank.
- `rules` compile asynchronously and the initial page loads only after every list is attached; a list
  that fails to compile reports `rules failed` and leaves the view empty, so no request runs without
  the rules the program asked for.
- `eval` reports the script's value as text: a string as itself, nothing as `null`, any other value
  as JSON.
- Styles are injected as a document-start script that appends a `style` element when the document
  element exists, so they apply before first paint.

## Grill Log

- **Q:** Load the page while rules compile, or wait? **A:** Wait. Loading first lets the page's first
  requests through unfiltered — exactly the requests a blocker exists for — and a list that cannot
  compile must fail closed rather than silently open.

- **Q:** Why must styles go through a script? **A:** The platform's user style sheet API is newer
  than the oldest supported system; a script at document start gives the same timing everywhere.
- **Q:** Why answer `-7` for `devtools-open` when the inspector cannot be shown programmatically?
  **A:** Opening the inspector programmatically uses an interface the system does not promise; the
  inspector itself stays reachable from the context menu, and a silent success would hide the
  difference. See [[Pudu Webview macOS Inspector]].
- **Q:** Why put each WebView in its own frame? **A:** The inspector docks at the bottom of the view that
  holds the page, and that view must be the frame it docks in. In a shared window the inspector docked
  at the window's top and the view's area stayed blank.
- **Q:** Why set it before the view is created? **A:** The configuration is read when the view is made,
  so a setting applied later would reach the next window and not this one.

## Dependencies and consumers

Uses [[Pudu Webview Records]] and [[Pudu Webview macOS Host]]; driven by
[[Pudu Webview macOS Adapter]].

## Keeping pages active (#1304)

- Realizing a view whose window has `keepsActive` set calls `pudu_webview_keep_active` with YES on the
  view's configuration preferences before the WebKit view is created, so the first page loads with the
  setting in place.

## Referenced by

[[src/cbits/_MOC]]

Resolved Grill Log: `window-action <drag|toggle-maximize> <origin>` is pre-realization
configuration, disabled by default; only the application grants it.

Resolved Grill Log: inspector operations are owned by [[Pudu Webview macOS Inspector]], which keeps this view lifecycle/configuration unit below the default size limit. Realizing a view with developer tools starts that unit's watch.

Resolved Grill Log: an unnamed view receives its own non-persistent data store, as an ephemeral
view does, instead of the process default store. Sharing requires an explicit label; two unnamed
views never see each other's storage. A named store on a system without identified stores keeps
reporting `data-store <view> shared` before using the default store.
