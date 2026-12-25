---
type: module
path: "@root/cbits/pudu_webview_macos.h"
fidelity: Active
tags: [module, runtime, desktop, webview, macos]
aliases: [Pudu Webview macOS Host]
---

# Pudu Webview macOS Host

## Purpose and interface

The private Objective-C interfaces the macOS adapter's translation units share: `PuduWebHost`
(the process-wide registry of windows, views, pending requests, the event queue and the last
failure), `PuduWebWindow` (one window and its flipped content view), and `PuduWebView` (one WebView,
its collected configuration, and its delegates). No type here crosses into Pudu.

## Grill Log

- **Q:** One host per window or per process? **A:** Per process. The platform loop, the menu bar,
  the URL scheme's pending requests and the event queue are process-wide; ids from the program keep
  windows and views apart.
- **Q:** Why a header declaration for one function? **A:** The window and view units both set the
  same preferences, and one definition keeps the two keys in one place.

## Dependencies and consumers

Shared by [[Pudu Webview macOS Adapter]] and [[Pudu Webview macOS View]].

## Keeping pages active (#1304)

- `PuduWebWindow` has `keepsActive`, set by the `keep-active` window verb.
- `pudu_webview_keep_active(WKPreferences *, BOOL)` is declared here. It returns YES when the two
  preference keys could be set and NO when the system refused them.

## Referenced by

[[src/cbits/_MOC]]

Resolved Grill Log: the window message delegate holds its view weakly; per-action origins are
collected before realization and checked against the message's main-frame URL.

Resolved Grill Log: declare private helpers for interactive view construction and window-action parsing; no public record-channel ABI entry point is added.
