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
failure), `PuduWebWindow` (one window and its flipped content view), `PuduWebStage` (the frame one view
occupies, holding its WebView and its docked inspector), and `PuduWebView` (one WebView, its collected
configuration, its stage, its inspector state, and its delegates). No type here crosses into Pudu.

The header also declares the two developer-tools entry points, `pudu_webview_inspect` and
`pudu_webview_watch_inspectors`, implemented by [[Pudu Webview macOS Inspector]].

## Grill Log

- **Q:** Where does a view's inspector state live? **A:** On the view, beside its `devtools` flag, so
  the inspector unit and the view unit read one record. Each look compares it with the platform's
  visibility and records a change only when they differ.
- **Q:** One host per window or per process? **A:** Per process. The platform loop, the menu bar,
  the URL scheme's pending requests and the event queue are process-wide; ids from the program keep
  windows and views apart.

## Dependencies and consumers

Shared by [[Pudu Webview macOS Adapter]] and [[Pudu Webview macOS View]].

## Referenced by

[[src/cbits/_MOC]]

Resolved Grill Log: the window message delegate holds its view weakly; per-action origins are
collected before realization and checked against the message's main-frame URL.

Resolved Grill Log: declare private helpers for interactive view construction and window-action parsing; no public record-channel ABI entry point is added.
