---
type: module
path: "@root/cbits/pudu_webview_macos_window.m"
fidelity: Active
tags: [module, runtime, desktop, webview, macos]
aliases: [Pudu Webview macOS Window]
---

# Pudu Webview macOS Window

## Purpose and interface

Window chrome and state beyond opening and sizing: `minimize`, `unminimize`, `maximize`,
`unmaximize`, `toggle-maximize`, `always-on-top`, `decorations`, `closable`, `minimizable`,
`maximizable`, `resizable`, `background`, `titlebar`, `attention`, `badge`, `content-protected` and
`state`; `window-state`, `scale` and `theme` events; native drag regions; file drops onto views;
and `print` and `clear-data` for views. Every `devtools-` verb is passed to [[Pudu Webview macOS Inspector]].

## Semantics

- `window-state <id> <minimized> <maximized> <fullscreen> <visible> <focused>` is recorded whenever
  any of those changes, and on `state`.
- `titlebar visible|transparent|overlay`: `overlay` hides the title and lets content extend under
  the window buttons, for custom title bars.
- Drag regions: the bridge posts `drag` or `toggle-maximize` to the `puduWindow` message handler on
  a mouse-down over `data-pudu-drag-region`; the handler starts a drag only if the current event is a left-button press for that window and
  the button remains held. Delayed messages outside that event are ignored.
- File drops: a view configured with `file-drop` consumes dropped files instead of navigating to
  them and records `drop-enter`, `drop-over` and `drop <view> <x> <y> <paths>` or `drop-leave`.
- `devtools-` verbs (open, close, toggle and state) are answered by [[Pudu Webview macOS Inspector]],
  which records `devtools <view> open|closed` for each answer.
- `print` shows the print panel for the page; `clear-data` removes the view's website data.

## Grill Log

- **Q:** Why a native message handler for dragging when everything else goes through the `pudu`
  scheme? **A:** The native channel avoids the additional program pump, but delivery may still be
  delayed; the handler validates the current native press and ignores messages outside it.
- **Q:** Why key-value coding and not a public API? **A:** The two preferences are the ones WebKit reads
  for hidden-page throttling and suppression, and no public interface sets them. A failure is reported,
  not assumed.
- **Q:** Why does a release take effect only at the next hide? **A:** WebKit reads the preferences when
  a page becomes hidden, so a page already hidden keeps the setting it started with.

## Dependencies and consumers

Uses [[Pudu Webview macOS Host]]; dispatched from [[Pudu Webview macOS Adapter]] and
[[Pudu Webview macOS View]].

## Keeping pages active (#1304)

- `keep-active` is accepted by the flag set with the `0` or `1` shape (`packages/pudu/v0.1/cbits/pudu_webview_macos_window.m`,
  the `keep-active` branch). Asking for `1` is tried first on a fresh `WKPreferences`. A system without
  the settings refuses there: the host's failure text is set and the verb answers Unsupported with
  nothing changed. Only when that probe succeeds, or for `0`, is `keepsActive` set on the window and
  then, for each view of the window that has a WebKit view, `pudu_webview_keep_active` is called.
- `pudu_webview_keep_active` sets `hiddenPageDOMTimerThrottlingEnabled` and
  `pageVisibilityBasedProcessSuppressionEnabled` to the negation of the flag. The keys are set through
  key-value coding inside an exception handler, so a system without them returns NO.
- A view created for a window that keeps its pages active sets the same keys when it is realized; see
  [[pudu-webview-macos-view]].
- A change to the flag takes effect the next time the window is hidden. A view already hidden keeps the
  setting it started with.

## Referenced by

[[src/cbits/_MOC]] · [[architecture/DESKTOP-WEBVIEW]]

Resolved Grill Log: native drag and double-click actions require explicit per-view permissions
and an exact main-frame origin. The native channel grants no authority by default.
Inspector commands refuse views not configured for developer tools. Native extra commands validate
arity and flags before applying any side effect.

Resolved Grill Log: dragging requires the current event to be a left-button press in the same window with the button still held. A script message alone is insufficient. Drop paths use a JSON array field.

Resolved Grill Log: the inspector commands (open, close, toggle and state) moved to [[Pudu Webview macOS Inspector]] (#1342), which owns developer-tools admission, the inspector's state and its events. This unit only passes `devtools-` verbs on.

Resolved Grill Log: this unit also owns window-action parsing and interactive view construction (message delegate, view id and drop configuration). The view unit retains realization and navigation ownership.

Resolved Grill Log: the `vibrancy` window verb dispatches to `pudu_webview_window_vibrancy` in [[Pudu Webview macOS OS]].

Resolved Grill Log: `keep-active 1` probes support on a fresh preferences object before touching the window or its views. A refusal after some views had changed would leave the window marked although the program was told no.
